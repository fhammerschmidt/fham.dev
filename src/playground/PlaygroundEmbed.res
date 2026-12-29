type document
@val external document: document = "document"
@send @return(nullable)
external getElementById: (document, string) => option<Dom.element> = "getElementById"
@send @return(nullable)
external getAttribute: (Dom.element, string) => option<string> = "getAttribute"
@val external search: string = "window.location.search"
@val external pathname: string = "window.location.pathname"
@val @scope(("window", "location")) external navigate: string => unit = "assign"
@val external setTimeout: (unit => unit, int) => int = "setTimeout"
@val external clearTimeout: int => unit = "clearTimeout"
type target = {value: string}
@get external eventTarget: Dom.event => target = "target"
@get external selectionStart: Dom.element => int = "selectionStart"
@get external selectionEnd: Dom.element => int = "selectionEnd"
@send external focus: Dom.element => unit = "focus"
@send external setSelectionRange: (Dom.element, int, int) => unit = "setSelectionRange"
@get external scrollTop: Dom.element => float = "scrollTop"
@get external scrollLeft: Dom.element => float = "scrollLeft"
@set external setScrollTop: (Dom.element, float) => unit = "scrollTop"
@set external setScrollLeft: (Dom.element, float) => unit = "scrollLeft"
@send
external addEventListener: (Dom.element, string, Dom.event => unit) => unit = "addEventListener"
@send
external removeEventListener: (Dom.element, string, Dom.event => unit) => unit =
  "removeEventListener"
@val external requestAnimationFrame: (unit => unit) => int = "requestAnimationFrame"

let syncScroll = (editor, overlay) => {
  overlay->setScrollTop(editor->scrollTop)
  overlay->setScrollLeft(editor->scrollLeft)
}

@send external splitTokens: (string, RegExp.t) => array<string> = "split"

// Only token colours are added. All generated code remains escaped text nodes.
let highlight = code =>
  code
  ->splitTokens(
    /(\/\/[^\n]*|\/\*[\s\S]*?\*\/|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\b(?:function|if|else|return|let|const|export|import|from|typeof|new|true|false|null|undefined)\b)/g,
  )
  ->Array.mapWithIndex((token, index) => {
    if mod(index, 2) === 0 {
      s(token)
    } else {
      let className = if token->String.startsWith("/") {
        "comment"
      } else if token->String.startsWith("\"") || token->String.startsWith("'") {
        "string"
      } else {
        "keyword"
      }
      <span class=className> {s(token)} </span>
    }
  })
  ->View.fragment

type state =
  Loading | Unavailable(string) | Compiling | Compiled(string, array<string>) | Failed(string)

module App = {
  @jsx.component
  let make = () => {
    let (initial, selectedVersion) = PlaygroundLink.read(search)
    let preview = pathname->String.includes("/preview/")
    let version = preview ? PlaygroundConfig.Preview : selectedVersion
    let source = Signal.make(initial)
    let state = Signal.make(Loading)
    let editor = View.Ref.make()
    let overlay = View.Ref.make()
    let highlighted = Computed.make(() => {
      let text = Signal.get(source)
      // A zero-width final character preserves the last empty textarea line.
      [...SourceHighlight.render(text), s("\u200b")]
    })
    let syncEditor = () =>
      switch (View.Ref.peek(editor), View.Ref.peek(overlay)) {
      | (Some(editor), Some(overlay)) => syncScroll(editor, overlay)
      | _ => ()
      }
    View.onMount(() => {
      switch View.Ref.peek(editor) {
      | Some(element) =>
        let listener = _ => syncEditor()
        element->addEventListener("scroll", listener)
        View.onCleanup(() => element->removeEventListener("scroll", listener))
      | None => ()
      }
    })
    let compiler = Signal.make(None)
    let embedded = pathname->String.includes("/embed")

    Effect.run(() => {
      let load = async () => {
        try {
          Signal.set(compiler, Some(await PlaygroundCompiler.load(version)))
        } catch {
        | JsExn(error) =>
          Signal.set(state, Unavailable(error->JsExn.message->Option.getOr("Compiler unavailable")))
        | _ => Signal.set(state, Unavailable("Compiler unavailable. Try again."))
        }
      }
      load()->Promise.ignore
      None
    })

    Effect.run(() => {
      let text = Signal.get(source)
      switch Signal.get(compiler) {
      | None => None
      | Some(compiler) =>
        Signal.set(state, Compiling)
        let timer = setTimeout(() => {
          try {
            switch PlaygroundCompiler.compile(compiler, text) {
            | Ok((code, warnings)) => Signal.set(state, Compiled(code, warnings))
            | Error(message) =>
              Signal.set(state, Failed(message === "" ? "Compilation failed" : message))
            }
          } catch {
          | JsExn(error) =>
            Signal.set(state, Failed(error->JsExn.message->Option.getOr("Compilation failed")))
          | _ => Signal.set(state, Failed("Compilation failed"))
          }
        }, 180)
        Some(() => clearTimeout(timer))
      }
    })

    let format = () => {
      switch Signal.peek(compiler) {
      | None => ()
      | Some(compiler) =>
        let sourceText = Signal.peek(source)
        try {
          switch PlaygroundCompiler.format(compiler, sourceText) {
          | Ok(formatted) if formatted->String.length > PlaygroundLink.limit =>
            Signal.set(state, Failed("Formatted source exceeds the share link limit."))
          | Ok(formatted) =>
            let selection =
              View.Ref.peek(editor)->Option.map(element => (
                element,
                element->selectionStart,
                element->selectionEnd,
              ))
            Signal.set(source, formatted)
            requestAnimationFrame(() => {
              switch selection {
              | Some((element, start, end)) =>
                let length = formatted->String.length
                element->focus
                element->setSelectionRange(min(start, length), min(end, length))
                syncEditor()
              | None => ()
              }
            })->ignore
          | Error(message) =>
            Signal.set(state, Failed(message === "" ? "Formatting failed" : message))
          }
        } catch {
        | JsExn(error) =>
          Signal.set(state, Failed(error->JsExn.message->Option.getOr("Formatting failed")))
        | _ => Signal.set(state, Failed("Formatting failed"))
        }
      }
    }

    let completion = if preview {
      let workerPath =
        document
        ->getElementById("app")
        ->Option.flatMap(element => element->getAttribute("data-analysis-worker"))
      Some(Completion.make(~editor, ~source, ~workerPath, ~syncEditor))
    } else {
      None
    }

    <main class={preview ? "playground preview" : "playground"}>
      <header class="topbar">
        <div class="brand">
          <span class="mark"> {s("f→")} </span>
          {s(preview ? "ReScript Preview" : "ReScript Playground")}
        </div>
        <a
          class="open-link"
          target="_blank"
          attrs=[("rel", "noopener noreferrer")]
          href={() =>
            PlaygroundLink.href(
              ~path=preview || embedded ? "/playground/" : "/playground/embed/",
              ~source=Signal.get(source),
              ~version=preview ? PlaygroundConfig.Alpha : version,
            )}
        >
          {s(preview ? "Released playground" : embedded ? "Open full" : "Embed link")}
        </a>
      </header>
      <section class="panel source-panel">
        <div class="panel-heading">
          <label for_="source"> {s("ReScript")} </label>
          <div class="source-actions">
            {switch completion {
            | Some(completion) =>
              <button
                class="format"
                title="Code completion (Ctrl+Space)"
                onClick={_ => completion.request()}
              >
                {s("Complete")}
              </button>
            | None => View.empty()
            }}
            <button
              class="format"
              disabled={() => Signal.get(compiler)->Option.isNone}
              onClick={_ => format()}
            >
              {s("Format")}
            </button>
            <select
              class="version"
              ariaLabel="Compiler version"
              onChange={event => {
                let id = (event->eventTarget).value
                let next = PlaygroundConfig.parseVersion(Some(id))
                if id !== PlaygroundConfig.versionId(version) {
                  PlaygroundLink.href(
                    ~path=embedded ? "/playground/embed/" : "/playground/",
                    ~source=Signal.peek(source),
                    ~version=next,
                  )->navigate
                }
              }}
            >
              {View.fragment(
                (
                  preview
                    ? [PlaygroundConfig.Preview, ...PlaygroundConfig.versions]
                    : PlaygroundConfig.versions
                )->Array.map(candidate => {
                  let id = PlaygroundConfig.versionId(candidate)
                  <option value=id attrs={candidate === version ? [("selected", "")] : []}>
                    {s(
                      id->String.slice(~start=1) ++ (
                          candidate === PlaygroundConfig.Preview ? " preview" : ""
                        ),
                    )}
                  </option>
                }),
              )}
            </select>
          </div>
        </div>
        <div class="source-editor">
          <pre class="source-highlight" ref=overlay ariaHidden=true>
            {View.signalFragment(highlighted)}
          </pre>
          <textarea
            id="source"
            ref=editor
            value={MaybeSignal.reactive(source)}
            attrs={[
              ...preview
                ? [
                    ("aria-autocomplete", "list"),
                    ("aria-controls", "completion-list"),
                    ("aria-expanded", "false"),
                  ]
                : [],
              ("spellcheck", "false"),
              ("autocapitalize", "off"),
              ("autocomplete", "off"),
              ("maxlength", Int.toString(PlaygroundLink.limit)),
            ]}
            onInput={event => {
              Signal.set(source, (event->eventTarget).value)
              requestAnimationFrame(syncEditor)->ignore
              completion->Option.forEach(completion => completion.onInput())
            }}
            onKeyDown={event =>
              completion->Option.forEach(completion => completion.onKeyDown(event))}
            onBlur={_ => completion->Option.forEach(completion => completion.close())}
            onPointerDown={_ => completion->Option.forEach(completion => completion.close())}
          />
          {completion->Option.mapOr(View.empty(), completion => completion.view)}
        </div>
      </section>
      <section class="panel output-panel">
        <div class="panel-heading">
          <h2> {s("JavaScript")} </h2>
          <span class="status" attrs=[("role", "status")]>
            {View.signalText(() =>
              switch Signal.get(state) {
              | Loading => "Loading compiler…"
              | Compiling => "Compiling…"
              | Compiled(_, []) => "Compiled ✓"
              | Compiled(_, _) => "Warnings"
              | Failed(_) => "Error"
              | Unavailable(_) => "Unavailable"
              }
            )}
          </span>
        </div>
        <pre
          class={() =>
            switch Signal.get(state) {
            | Failed(_) | Unavailable(_) => "result error"
            | _ => "result"
            }}
        >
          {View.tracked(() =>
            switch Signal.get(state) {
            | Compiled(code, []) => highlight(code)
            | Compiled(code, warnings) =>
              View.fragment([
                <span class="warning"> {s(warnings->Array.join("\n\n") ++ "\n\n")} </span>,
                highlight(code),
              ])
            | Failed(message) | Unavailable(message) => s(message)
            | Loading | Compiling => s("Waiting for compilation…")
            }
          )}
        </pre>
      </section>
      <footer>
        {s(
          preview
            ? "Experimental PR compiler · Complete or Ctrl+Space, ↑/↓ then Tab · Standard library only · No JS execution"
            : "Compiled locally in your browser. Generated JavaScript is never executed.",
        )}
      </footer>
    </main>
  }
}

View.mountById(<App />, "app")

type document
@val external document: document = "document"
@send @return(nullable)
external getElementById: (document, string) => option<Dom.element> = "getElementById"
@send @return(nullable)
external getAttribute: (Dom.element, string) => option<string> = "getAttribute"
@val external root: Dom.element = "document.documentElement"
@send external setAttribute: (Dom.element, string, string) => unit = "setAttribute"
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

type compiler = Released(PlaygroundCompiler.compiler) | Preview(PreviewClient.t)

let load = async (~version, ~workerPath, ~react) =>
  switch version {
  | PlaygroundConfig.Preview =>
    let path = workerPath->Option.getOrThrow(~message="Preview worker unavailable")
    let client = PreviewClient.make(path)
    try {
      switch await client.request(Initialize(react)) {
      | Initialized => Preview(client)
      | _ => panic("Unexpected preview response")
      }
    } catch {
    | error =>
      client.dispose()
      throw(error)
    }
  | version => Released(await PlaygroundCompiler.load(~react, version))
  }

let compile = async (compiler, source) =>
  switch compiler {
  | Released(compiler) => PlaygroundCompiler.compile(compiler, source)
  | Preview(client) =>
    switch await client.request(Compile(source)) {
    | PreviewClient.Compiled(result) => result
    | _ => panic("Unexpected preview response")
    }
  }

let format = async (compiler, source) =>
  switch compiler {
  | Released(compiler) => PlaygroundCompiler.format(compiler, source)
  | Preview(client) =>
    switch await client.request(Format(source)) {
    | Formatted(result) => result
    | _ => panic("Unexpected preview response")
    }
  }

module App = {
  @jsx.component
  let make = () => {
    let (initial, selectedVersion) = PlaygroundLink.read(search)
    let react = PlaygroundLink.reactEnabled(search)
    let theme = PlaygroundLink.theme(search)
    root->setAttribute("data-theme", PlaygroundLink.themeId(theme))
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
    let workerPath = if preview {
      document
      ->getElementById("app")
      ->Option.flatMap(element => element->getAttribute("data-analysis-worker"))
    } else {
      None
    }

    Effect.run(() => {
      let active = ref(true)
      let run = async () => {
        try {
          let instance = await load(~version, ~workerPath, ~react)
          if active.contents {
            Signal.set(compiler, Some(instance))
          } else {
            switch instance {
            | Preview(client) => client.dispose()
            | _ => ()
            }
          }
        } catch {
        | JsExn(error) =>
          if active.contents {
            Signal.set(
              state,
              Unavailable(error->JsExn.message->Option.getOr("Compiler unavailable")),
            )
          }
        | _ =>
          if active.contents {
            Signal.set(state, Unavailable("Compiler unavailable. Try again."))
          }
        }
      }
      run()->Promise.ignore
      Some(
        () => {
          active := false
          switch Signal.peek(compiler) {
          | Some(Preview(client)) => client.dispose()
          | _ => ()
          }
        },
      )
    })

    Effect.run(() => {
      let text = Signal.get(source)
      switch Signal.get(compiler) {
      | None => None
      | Some(compiler) =>
        Signal.set(state, Compiling)
        let active = ref(true)
        let timer = setTimeout(() => {
          let run = async () => {
            try {
              let result = await compile(compiler, text)
              if active.contents {
                switch result {
                | Ok((code, warnings)) => Signal.set(state, Compiled(code, warnings))
                | Error(message) =>
                  Signal.set(state, Failed(message === "" ? "Compilation failed" : message))
                }
              }
            } catch {
            | JsExn(error) =>
              if active.contents {
                Signal.set(state, Failed(error->JsExn.message->Option.getOr("Compilation failed")))
              }
            | _ =>
              if active.contents {
                Signal.set(state, Failed("Compilation failed"))
              }
            }
          }
          run()->Promise.ignore
        }, 180)
        Some(
          () => {
            active := false
            clearTimeout(timer)
          },
        )
      }
    })

    let formatSource = () => {
      switch Signal.peek(compiler) {
      | None => ()
      | Some(compiler) =>
        let sourceText = Signal.peek(source)
        let run = async () => {
          try {
            let result = await format(compiler, sourceText)

            // Do not overwrite text the user entered while the preview worker was busy.
            if Signal.peek(source) === sourceText {
              switch result {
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
            }
          } catch {
          | JsExn(error) =>
            if Signal.peek(source) === sourceText {
              Signal.set(state, Failed(error->JsExn.message->Option.getOr("Formatting failed")))
            }
          | _ =>
            if Signal.peek(source) === sourceText {
              Signal.set(state, Failed("Formatting failed"))
            }
          }
        }
        run()->Promise.ignore
      }
    }

    let completion = if preview {
      let complete = async (source, position) =>
        switch Signal.peek(compiler) {
        | Some(Preview(client)) =>
          switch await client.request(Complete(source, position)) {
          | Completions(result) => result
          | _ => panic("Unexpected preview response")
          }
        | _ => panic("Preview compiler unavailable. Try the released playground.")
        }
      Some(Completion.make(~editor, ~source, ~complete, ~syncEditor))
    } else {
      None
    }

    let openLink =
      <a
        class="open-link"
        target="_blank"
        attrs=[("rel", "noopener noreferrer")]
        href={() =>
          PlaygroundLink.href(
            ~path=preview || embedded ? "/playground/" : "/playground/embed/",
            ~source=Signal.get(source),
            ~react,
            ~theme,
            ~version=preview ? PlaygroundConfig.Alpha : version,
          )}
      >
        {s(preview ? "Released playground" : embedded ? "Open full" : "Embed link")}
      </a>

    <main class={preview ? "playground preview" : embedded ? "playground embedded" : "playground"}>
      {if !embedded {
        <header class="topbar">
          <div class="brand">
            <PipeMark class="mark" />
            {s(preview ? "ReScript Preview" : "ReScript Playground")}
          </div>
          {openLink}
        </header>
      } else {
        View.empty()
      }}
      <section class="panel source-panel">
        <div class="panel-heading">
          <label for_="source"> {s("ReScript")} </label>
          <div class="source-actions">
            {switch completion {
            | Some(completion) =>
              <button
                class="format"
                title="Code completion (Ctrl+Space)"
                disabled={() => Signal.get(compiler)->Option.isNone}
                onClick={_ => completion.request()}
              >
                {s("Complete")}
              </button>
            | None => View.empty()
            }}
            <button
              class="format"
              disabled={() => Signal.get(compiler)->Option.isNone}
              onClick={_ => formatSource()}
            >
              {s("Format")}
            </button>
            <button
              class="react-toggle"
              ariaLabel="React bindings"
              attrs=[
                ("aria-pressed", Bool.toString(react)),
                ("title", "Load optional React and ReactDOM bindings (no JavaScript execution)"),
              ]
              onClick={_ =>
                PlaygroundLink.href(
                  ~path=preview
                    ? "/playground/preview/"
                    : embedded
                    ? "/playground/embed/"
                    : "/playground/",
                  ~source=Signal.peek(source),
                  ~react=!react,
                  ~theme,
                  ~version,
                )->navigate}
            >
              {s(react ? "React ✓" : "React +")}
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
                    ~react,
                    ~theme,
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
          <h2 title="Compiled locally in your browser. Generated JavaScript is never executed.">
            {s("JavaScript")}
          </h2>
          <div class="output-actions">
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
            {embedded ? openLink : View.empty()}
          </div>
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
            | Failed(message) if !react && message->String.includes("React") =>
              s(message ++ "\n\nReact bindings are optional. Press React + to enable them.")
            | Failed(message) | Unavailable(message) => s(message)
            | Loading | Compiling => s("Waiting for compilation…")
            }
          )}
        </pre>
      </section>
      {if !embedded {
        <footer>
          {s(
            preview
              ? "Experimental PR compiler · Complete or Ctrl+Space, ↑/↓ then Tab · No JS execution"
              : "Compiled locally in your browser. Generated JavaScript is never executed.",
          )}
        </footer>
      } else {
        View.empty()
      }}
    </main>
  }
}

View.mountById(<App />, "app")

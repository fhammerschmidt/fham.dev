type document
@val external document: document = "document"
@send @return(nullable)
external getElementById: (document, string) => option<Dom.element> = "getElementById"
@send @return(nullable)
external getAttribute: (Dom.element, string) => option<string> = "getAttribute"
@get external activeElement: document => Dom.element = "activeElement"
@get external body: document => Dom.element = "body"
@val external root: Dom.element = "document.documentElement"
@send external setAttribute: (Dom.element, string, string) => unit = "setAttribute"
@val external search: string = "window.location.search"
@val external pathname: string = "window.location.pathname"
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
  | Loading
  | AwaitingCompletion
  | Unavailable(string)
  | Compiling
  | Compiled(string, array<string>)
  | Failed(string)

let unavailableMessage =
  "The experimental compiler (PR #" ++
  PlaygroundConfig.compilerPr ++ ") may be unavailable or expired. Your source is still editable and shareable."

let load = async workerSource => {
  let encoded = workerSource->Option.getOrThrow(~message="Compiler worker unavailable")
  if !(encoded->String.startsWith("b:")) {
    panic("Invalid compiler worker payload")
  }
  let client = CompilerClient.make(PlaygroundLink.decode(encoded))
  try {
    switch await client.request(Initialize) {
    | Initialized => client
    | _ => panic("Unexpected compiler response")
    }
  } catch {
  | error =>
    client.dispose()
    throw(error)
  }
}

let compile = async (client: CompilerClient.t, source) =>
  switch await client.request(Compile(source)) {
  | CompilerClient.Compiled(result) => result
  | _ => panic("Unexpected compiler response")
  }

let format = async (client: CompilerClient.t, source) =>
  switch await client.request(Format(source)) {
  | Formatted(result) => result
  | _ => panic("Unexpected compiler response")
  }

module App = {
  @jsx.component
  let make = () => {
    let demoRoute =
      pathname === PlaygroundLink.autocompletePath || pathname === "/playground/autocomplete"
    let initial = if (
      demoRoute && PlaygroundLink.params(search)->PlaygroundLink.get("code")->Option.isNone
    ) {
      PlaygroundConfig.autocompleteSource
    } else {
      PlaygroundLink.read(search)
    }
    let demo =
      initial === PlaygroundConfig.autocompleteSource &&
        (demoRoute || PlaygroundLink.isAutocompletePlayer(search))
    let demoPending = ref(demo)
    let theme = PlaygroundLink.theme(search)
    root->setAttribute("data-theme", PlaygroundLink.themeId(theme))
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
        if demo {
          let end = initial->String.length
          element->setSelectionRange(end, end)
        }
        let listener = _ => syncEditor()
        element->addEventListener("scroll", listener)
        View.onCleanup(() => element->removeEventListener("scroll", listener))
      | None => ()
      }
    })
    let compiler = Signal.make(None)
    let embedded = pathname->String.includes("/embed")
    let workerSource =
      document
      ->getElementById("app")
      ->Option.flatMap(element => element->getAttribute("data-analysis-worker"))

    Effect.run(() => {
      let active = ref(true)
      let run = async () => {
        try {
          let instance = await load(workerSource)
          if active.contents {
            Signal.set(compiler, Some(instance))
          } else {
            instance.dispose()
          }
        } catch {
        | JsExn(error) =>
          if active.contents {
            Signal.set(
              state,
              Unavailable(unavailableMessage ++ "\n\n" ++ error->JsExn.message->Option.getOr("")),
            )
          }
        | _ =>
          if active.contents {
            Signal.set(state, Unavailable(unavailableMessage))
          }
        }
      }
      run()->Promise.ignore
      Some(
        () => {
          active := false
          switch Signal.peek(compiler) {
          | Some(client) => client.dispose()
          | _ => ()
          }
        },
      )
    })

    Effect.run(() => {
      let text = Signal.get(source)
      switch Signal.get(compiler) {
      | None => None
      | Some(_) if demo && text === initial =>
        Signal.set(state, AwaitingCompletion)
        None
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

            // Do not overwrite text the user entered while the compiler worker was busy.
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

    let complete = async (source, position) =>
      switch Signal.peek(compiler) {
      | Some(client) =>
        switch await client.request(Complete(source, position)) {
        | Completions(result) => result
        | _ => panic("Unexpected compiler response")
        }
      | None => panic(unavailableMessage)
      }
    let completion = Completion.make(~editor, ~source, ~complete, ~syncEditor)
    if demo {
      Effect.run(() => {
        if Signal.get(compiler)->Option.isSome && demoPending.contents {
          demoPending := false
          View.Ref.peek(editor)->Option.forEach(element => {
            let active = document->activeElement
            if (
              Signal.peek(source) === initial && (active === document->body || active === element)
            ) {
              completion.request()
            }
          })
        }
        None
      })
    }

    let shareLink = (~path, ~label) =>
      <a
        class="open-link"
        target="_blank"
        attrs=[("rel", "noopener noreferrer")]
        href={() => PlaygroundLink.href(~path, ~source=Signal.get(source), ~theme)}
      >
        {s(label)}
      </a>

    let class = (embedded ? "playground embedded" : "playground") ++ (demo ? " autocomplete" : "")
    <main class>
      {if !embedded {
        <header class="topbar">
          <div class="brand">
            <PipeMark class="mark" />
            {s("ReScript Playground")}
          </div>
          <div class="share-links">
            {shareLink(~path="/playground/", ~label="Share link")}
            {shareLink(~path="/playground/embed/", ~label="Embed link")}
          </div>
        </header>
      } else {
        View.empty()
      }}
      <section class="panel source-panel">
        <div class="panel-heading">
          <label for_="source"> {s("ReScript")} </label>
          <div class="source-actions">
            <button
              class="format"
              title="Code completion (Ctrl+Space)"
              disabled={() => Signal.get(compiler)->Option.isNone}
              onClick={_ => completion.request()}
            >
              {s("Complete")}
            </button>
            <button
              class="format"
              disabled={() => Signal.get(compiler)->Option.isNone}
              onClick={_ => formatSource()}
            >
              {s("Format")}
            </button>
            <span class="compiler-version" title="Experimental compiler PR #9686">
              {s(PlaygroundConfig.compilerVersion ++ " · PR")}
            </span>
          </div>
          {if demo {
            <span class="demo-hint" id="demo-instructions">
              {s("Type after ->, or choose with ↑/↓ + Tab (or tap).")}
            </span>
          } else {
            View.empty()
          }}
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
              ("aria-autocomplete", "list"),
              ("aria-controls", "completion-list"),
              ("aria-expanded", "false"),
              ("spellcheck", "false"),
              ("autocapitalize", "off"),
              ("autocomplete", "off"),
              ("maxlength", Int.toString(PlaygroundLink.limit)),
              ...demo ? [("aria-describedby", "demo-instructions")] : [],
            ]}
            onInput={event => {
              demoPending := false
              Signal.set(source, (event->eventTarget).value)
              requestAnimationFrame(syncEditor)->ignore
              completion.onInput()
            }}
            onKeyDown={event => {
              demoPending := false
              completion.onKeyDown(event)
            }}
            onBlur={_ => completion.close()}
            onPointerDown={_ => {
              demoPending := false
              completion.close()
            }}
          />
          {completion.view}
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
                | AwaitingCompletion => "Complete the pipe"
                | Compiling => "Compiling…"
                | Compiled(_, []) => "Compiled ✓"
                | Compiled(_, _) => "Warnings"
                | Failed(_) => "Error"
                | Unavailable(_) => "Unavailable"
                }
              )}
            </span>
            {embedded ? shareLink(~path="/playground/", ~label="Open full") : View.empty()}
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
            | Failed(message) | Unavailable(message) => s(message)
            | AwaitingCompletion => s("Complete the expression to see generated JavaScript here.")
            | Loading | Compiling => s("Waiting for compilation…")
            }
          )}
        </pre>
      </section>
      {if !embedded {
        <footer>
          {s(
            "Experimental PR #9686 · Complete or Ctrl+Space, ↑/↓ then Tab · No JS execution",
          )}
        </footer>
      } else {
        View.empty()
      }}
    </main>
  }
}

View.mountById(<App />, "app")

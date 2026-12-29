open PlaygroundAnalysis

type worker
type messageEvent = {data: response}
type snapshot = {source: string, cursor: int}
type suggestions = {
  snapshot: snapshot,
  range: range,
  candidates: array<candidate>,
  selected: option<int>,
}
type menu = Closed | Loading | Suggestions(suggestions) | Failed(string)

@new external makeWorker: string => worker = "Worker"
@set external setMessageHandler: (worker, messageEvent => unit) => unit = "onmessage"
@set external setErrorHandler: (worker, Dom.event => unit) => unit = "onerror"
@send external postMessage: (worker, request) => unit = "postMessage"
@send external terminate: worker => unit = "terminate"
@get external selectionStart: Dom.element => int = "selectionStart"
@get external selectionEnd: Dom.element => int = "selectionEnd"
@send external focus: Dom.element => unit = "focus"
@send external setSelectionRange: (Dom.element, int, int) => unit = "setSelectionRange"
@send external setAttribute: (Dom.element, string, string) => unit = "setAttribute"
@send external removeAttribute: (Dom.element, string) => unit = "removeAttribute"
@get external key: Dom.event => string = "key"
@get external shiftKey: Dom.event => bool = "shiftKey"
@get external ctrlKey: Dom.event => bool = "ctrlKey"
@get external metaKey: Dom.event => bool = "metaKey"
@send external preventDefault: Dom.event => unit = "preventDefault"
type document
@val external document: document = "document"
@send @return(nullable)
external getElementById: (document, string) => option<Dom.element> = "getElementById"
type scrollOptions = {block: string}
@send external scrollIntoView: (Dom.element, scrollOptions) => unit = "scrollIntoView"
@val external requestAnimationFrame: (unit => unit) => int = "requestAnimationFrame"
@val external setTimeout: (unit => unit, int) => int = "setTimeout"
@val external clearTimeout: int => unit = "clearTimeout"

type controller = {
  request: unit => unit,
  onInput: unit => unit,
  onKeyDown: Dom.event => unit,
  close: unit => unit,
  view: View.node,
}

let sameSnapshot = (a: snapshot, b: snapshot) => a.source === b.source && a.cursor === b.cursor

let make = (~editor, ~source, ~workerPath, ~syncEditor) => {
  let menu = Signal.make(Closed)
  let worker = ref(None)
  let requestId = ref(0)
  let timer = ref(None)
  let responseTimer = ref(None)
  let clearResponseTimer = () => {
    responseTimer.contents->Option.forEach(clearTimeout)
    responseTimer := None
  }
  let setMenu = next => {
    Signal.set(menu, next)
    View.Ref.peek(editor)->Option.forEach(element => {
      switch next {
      | Suggestions({selected}) =>
        element->setAttribute("aria-expanded", "true")
        switch selected {
        | Some(index) =>
          let id = "suggestion-" ++ Int.toString(index)
          element->setAttribute("aria-activedescendant", id)
          requestAnimationFrame(() => {
            document
            ->getElementById(id)
            ->Option.forEach(option => option->scrollIntoView({block: "nearest"}))
          })->ignore
        | None => element->removeAttribute("aria-activedescendant")
        }
      | _ =>
        element->setAttribute("aria-expanded", "false")
        element->removeAttribute("aria-activedescendant")
      }
    })
  }
  let close = () => {
    requestId := requestId.contents + 1
    timer.contents->Option.forEach(clearTimeout)
    timer := None
    clearResponseTimer()
    setMenu(Closed)
  }
  let current = () =>
    View.Ref.peek(editor)->Option.flatMap(element => {
      let cursor = element->selectionStart
      if cursor === element->selectionEnd {
        Some({source: Signal.peek(source), cursor})
      } else {
        None
      }
    })
  let request = () => {
    close()
    View.Ref.peek(editor)->Option.forEach(focus)
    switch (current(), workerPath) {
    | (Some(snapshot), Some(path)) =>
      let id = requestId.contents
      setMenu(Loading)
      try {
        let instance = switch worker.contents {
        | Some(instance) => instance
        | None =>
          let instance = makeWorker(path)
          worker := Some(instance)
          instance->setErrorHandler(_ => {
            clearResponseTimer()
            instance->terminate
            worker := None
            switch Signal.peek(menu) {
            | Closed => ()
            | _ =>
              setMenu(
                Failed("Preview analysis unavailable. Try again or use the released playground."),
              )
            }
          })
          instance
        }
        instance->setMessageHandler(event => {
          let response = event.data
          if (
            response.id === id &&
            requestId.contents === id &&
            current()->Option.mapOr(false, current => sameSnapshot(current, snapshot))
          ) {
            clearResponseTimer()
            switch (response.error, response.result) {
            | (Some(message), _) =>
              instance->terminate
              worker := None
              setMenu(Failed(message ++ " — try again or use the released playground."))
            | (_, Some(result)) =>
              let candidates = result.items->Array.filterMap(candidate)
              if candidates->Array.length === 0 {
                setMenu(Failed("No completions here."))
              } else {
                setMenu(Suggestions({snapshot, range: result.range, candidates, selected: None}))
              }
            | _ => setMenu(Failed("No completions here."))
            }
          }
        })
        responseTimer := Some(setTimeout(() => {
              if requestId.contents === id {
                instance->terminate
                worker := None
                setMenu(Failed("Analysis timed out. Try again or use the released playground."))
              }
            }, 30000))
        instance->postMessage({
          id,
          source: snapshot.source,
          position: positionAt(snapshot.source, snapshot.cursor),
        })
      } catch {
      | _ => setMenu(Failed("Preview analysis unavailable. Try the released playground."))
      }
    | _ => ()
    }
  }
  let apply = (suggestions, index) => {
    switch (current(), suggestions.candidates[index]) {
    | (Some(snapshot), Some(candidate)) if sameSnapshot(snapshot, suggestions.snapshot) =>
      switch replace(
        ~source=snapshot.source,
        ~cursor=snapshot.cursor,
        ~range=suggestions.range,
        ~text=candidate.text,
      ) {
      | Some((updated, cursor)) if updated->String.length <= PlaygroundLink.limit =>
        close()
        Signal.set(source, updated)
        requestAnimationFrame(() => {
          View.Ref.peek(editor)->Option.forEach(element => {
            element->focus
            element->setSelectionRange(cursor, cursor)
            syncEditor()
          })
        })->ignore
        true
      | _ => false
      }
    | _ =>
      close()
      false
    }
  }
  let onKeyDown = event => {
    let key = event->key
    if key === " " && (event->ctrlKey || event->metaKey) {
      event->preventDefault
      request()
    } else {
      switch Signal.peek(menu) {
      | Suggestions(suggestions) if key === "ArrowDown" || key === "ArrowUp" =>
        if current()->Option.mapOr(false, current => sameSnapshot(current, suggestions.snapshot)) {
          let length = suggestions.candidates->Array.length
          let index = switch (suggestions.selected, key) {
          | (None, "ArrowUp") => length - 1
          | (None, _) => 0
          | (Some(index), "ArrowUp") => mod(index - 1 + length, length)
          | (Some(index), _) => mod(index + 1, length)
          }
          event->preventDefault
          setMenu(Suggestions({...suggestions, selected: Some(index)}))
        } else {
          close()
        }
      | Suggestions({selected: Some(index)} as suggestions)
        if (key === "Tab" && !(event->shiftKey)) || key === "Enter" =>
        if apply(suggestions, index) {
          event->preventDefault
        }
      | Closed => ()
      | _ if key === "Escape" =>
        event->preventDefault
        close()
      | _
        if key === "Tab" ||
        key === "Enter" ||
        key === "ArrowLeft" ||
        key === "ArrowRight" ||
        key === "Home" ||
        key === "End" =>
        close()
      | _ => ()
      }
    }
  }
  let onInput = () => {
    let active = switch Signal.peek(menu) {
    | Suggestions(_) | Loading => true
    | _ => timer.contents->Option.isSome
    }
    close()
    switch current() {
    | Some({source, cursor})
      if active || (cursor > 0 && source->String.slice(~start=cursor - 1, ~end=cursor) === ".") =>
      timer := Some(setTimeout(request, 150))
    | _ => ()
    }
  }
  View.onCleanup(() => {
    close()
    worker.contents->Option.forEach(terminate)
  })
  let view =
    <div class="completion-popup">
      {View.tracked(() =>
        switch Signal.get(menu) {
        | Closed => View.empty()
        | Loading =>
          <div class="completion-hint" attrs=[("role", "status")]>
            {s("Loading suggestions…")}
          </div>
        | Failed(message) =>
          <div class="completion-hint" attrs=[("role", "status")]> {s(message)} </div>
        | Suggestions(suggestions) =>
          <div id="completion-list" role="listbox" ariaLabel="Code completions">
            {View.fragment(
              suggestions.candidates->Array.mapWithIndex((candidate, index) =>
                <div
                  id={"suggestion-" ++ Int.toString(index)}
                  role="option"
                  attrs=[("aria-selected", suggestions.selected === Some(index) ? "true" : "false")]
                  class={suggestions.selected === Some(index)
                    ? "suggestion selected"
                    : "suggestion"}
                  onPointerDown={preventDefault}
                  onClick={_ => apply(suggestions, index)->ignore}
                >
                  <strong> {s(candidate.label)} </strong>
                  <span> {s(candidate.detail)} </span>
                </div>
              ),
            )}
          </div>
        }
      )}
    </div>
  {request, onInput, onKeyDown, close, view}
}

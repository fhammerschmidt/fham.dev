type operation =
  | Initialize
  | Compile(string)
  | Format(string)
  | Complete(string, PlaygroundAnalysis.position)

type answer =
  | Initialized
  | Compiled(result<(string, array<string>), string>)
  | Formatted(result<string, string>)
  | Completions(option<PlaygroundAnalysis.result>)

type request = {id: int, operation: operation}
type response = {id: int, answer: result<answer, string>}

type worker
type messageEvent = {data: response}
@new external makeWorker: string => worker = "Worker"
type blob
type blobOptions = {@as("type") mime: string}
@new external makeBlob: (array<string>, blobOptions) => blob = "Blob"
@val @scope("URL") external createObjectURL: blob => string = "createObjectURL"
@val @scope("URL") external revokeObjectURL: string => unit = "revokeObjectURL"

let createWorker = source => {
  // A URL-based Worker is rejected inside opaque-origin sandboxed iframes.
  // This source is the trusted, encoded build artifact in the static page.
  let url = createObjectURL(makeBlob([source], {mime: "application/javascript"}))
  try {
    let worker = makeWorker(url)
    revokeObjectURL(url)
    worker
  } catch {
  | error =>
    revokeObjectURL(url)
    throw(error)
  }
}
@set external setMessageHandler: (worker, messageEvent => unit) => unit = "onmessage"
@set external setErrorHandler: (worker, Dom.event => unit) => unit = "onerror"
@send external postMessage: (worker, request) => unit = "postMessage"
@send external terminate: worker => unit = "terminate"
@val external setTimeout: (unit => unit, int) => int = "setTimeout"
@val external clearTimeout: int => unit = "clearTimeout"

type pending = {finish: result<answer, string> => unit, timeout: int}
type t = {request: operation => promise<answer>, dispose: unit => unit}

// A single worker owns both compiler and analysis APIs, including their CMI filesystem.
let make = source => {
  let worker = createWorker(source)
  let pending = Map.make()
  let nextId = ref(0)
  let closed = ref(false)
  let fail = message => {
    if !closed.contents {
      closed := true
      worker->terminate
      pending->Map.forEach(({finish, timeout}) => {
        clearTimeout(timeout)
        finish(Error(message))
      })
      pending->Map.clear
    }
  }
  worker->setErrorHandler(_ =>
    fail("Experimental compiler unavailable. Your source is still editable.")
  )
  worker->setMessageHandler(event => {
    let {id, answer} = event.data
    pending
    ->Map.get(id)
    ->Option.forEach(({finish, timeout}) => {
      pending->Map.delete(id)->ignore
      clearTimeout(timeout)
      finish(answer)
    })
  })
  let request = operation =>
    Promise.make((resolve, reject) => {
      if closed.contents {
        reject(JsError.make("Experimental compiler unavailable. Your source is still editable."))
      } else {
        let id = nextId.contents
        nextId := id + 1
        let finish = result =>
          switch result {
          | Ok(answer) => resolve(answer)
          | Error(message) => reject(JsError.make(message))
          }
        let timeout = setTimeout(
          () => fail("Experimental compiler timed out. Your source is still editable."),
          30000,
        )
        pending->Map.set(id, {finish, timeout})
        worker->postMessage({id, operation})
      }
    })
  {request, dispose: () => fail("Compiler closed")}
}

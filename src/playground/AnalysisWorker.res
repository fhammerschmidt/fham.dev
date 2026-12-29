module Analysis = PlaygroundAnalysis

type api
type scope
type messageEvent = {data: Analysis.request}
@val external self: scope = "self"
@val external global: option<api> = "self.rescript_analysis"
@val external importScripts: string => unit = "importScripts"
@get external version: api => string = "version"
@get external apiVersion: api => string = "api_version"
@send @return(nullable)
external complete: (
  api,
  string,
  int,
  int,
  array<string>,
  array<string>,
  bool,
) => option<Analysis.result> = "complete"
@set external setMessageHandler: (scope, messageEvent => unit) => unit = "onmessage"
@send external postMessage: (scope, Analysis.response) => unit = "postMessage"

let initialized = ref(None)
let load = () =>
  switch initialized.contents {
  | Some(api) => api
  | None =>
    let root = PlaygroundConfig.previewRoot
    importScripts(root ++ "/analysis-engine.js")
    importScripts(root ++ "/compiler-builtins/cmij.js")
    importScripts(root ++ "/compiler-builtins/analysis.js")
    let api = global->Option.getOrThrow(~message="Analysis API unavailable")
    if api->apiVersion !== "1" || api->version !== PlaygroundConfig.previewVersion {
      panic("Analysis preview version mismatch")
    }
    initialized := Some(api)
    api
  }

self->setMessageHandler(event => {
  let {id, source, position} = event.data
  let response: Analysis.response = try {
    let api = load()
    let result = api->complete(source, position.line, position.character, [], [], false)
    {id, ?result}
  } catch {
  | JsExn(error) => {id, error: error->JsExn.message->Option.getOr("Analysis unavailable")}
  | _ => {id, error: "Analysis unavailable"}
  }
  self->postMessage(response)
})

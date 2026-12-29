open PreviewClient

type api
type scope
type messageEvent = {data: request}
@val external self: scope = "self"
@val external global: option<api> = "self.rescript_analysis"
@val external importScripts: string => unit = "importScripts"
@get external version: api => string = "version"
@get external apiVersion: api => string = "api_version"
@get external compilerApiVersion: api => string = "compiler_api_version"
@send @return(nullable)
external complete: (
  api,
  string,
  int,
  int,
  array<string>,
  array<string>,
  bool,
) => option<PlaygroundAnalysis.result> = "complete"
@set external setMessageHandler: (scope, messageEvent => unit) => unit = "onmessage"
@send external postMessage: (scope, response) => unit = "postMessage"

let initialized = ref(None)
let load = (~react) =>
  switch initialized.contents {
  | Some(loaded) => loaded
  | None =>
    let root = PlaygroundConfig.previewRoot
    importScripts(root ++ "/compiler-with-analysis.js")
    PlaygroundConfig.libraries(~react, Preview)->Array.forEach(path =>
      importScripts(root ++ "/" ++ path)
    )
    let compiler = PlaygroundCompiler.makeInstance(Preview)
    let api = global->Option.getOrThrow(~message="Analysis API unavailable")
    if (
      api->apiVersion !== "1" ||
      api->compilerApiVersion !== "8" ||
      api->version !== PlaygroundConfig.previewVersion
    ) {
      panic("Analysis preview version mismatch")
    }
    let loaded = (compiler, api)
    initialized := Some(loaded)
    loaded
  }

self->setMessageHandler(event => {
  let {id, operation} = event.data
  let answer = try {
    switch (operation, initialized.contents) {
    | (Initialize(react), _) =>
      load(~react)->ignore
      Ok(Initialized)
    | (_, None) => Error("Preview compiler has not initialized")
    | (operation, Some((compiler, api))) =>
      switch operation {
      | Initialize(_) => Ok(Initialized)
      | Compile(source) => Ok(Compiled(PlaygroundCompiler.compile(compiler, source)))
      | Format(source) => Ok(Formatted(PlaygroundCompiler.format(compiler, source)))
      | Complete(source, position) =>
        Ok(Completions(api->complete(source, position.line, position.character, [], [], false)))
      }
    }
  } catch {
  | JsExn(error) => Error(error->JsExn.message->Option.getOr("Preview compiler unavailable"))
  | _ => Error("Preview compiler unavailable")
  }
  self->postMessage({id, answer})
})

type api
type compiler
type language
type diagnostic = {row: int, column: int, shortMsg: string}

type output = {
  @as("type") kind: string,
  @as("js_code") jsCode?: string,
  errors?: array<diagnostic>,
  warnings?: array<diagnostic>,
}

type formatOutput = {
  @as("type") kind: string,
  code?: string,
  errors?: array<diagnostic>,
}

type script
type document
@val external document: document = "document"
@send external makeScript: (document, @as("script") _) => script = "createElement"
@get external head: document => Dom.element = "head"
@send external append: (Dom.element, script) => unit = "appendChild"
@set external setSrc: (script, string) => unit = "src"
@set external setOnLoad: (script, unit => unit) => unit = "onload"
@set external setOnError: (script, unit => unit) => unit = "onerror"
@val external global: option<api> = "globalThis.rescript_compiler"
@get external apiVersion: api => string = "api_version"
@send external make: api => compiler = "make"
@get external compilerVersion: compiler => string = "version"
@send external setModuleSystem: (compiler, string) => unit = "setModuleSystem"
@get external rescript: compiler => language = "rescript"
@send external compileSource: (language, string) => output = "compile"
@send external formatSource: (language, string) => formatOutput = "format"

let loadScript = src =>
  Promise.make((resolve, reject) => {
    let script = document->makeScript
    script->setOnLoad(() => resolve())
    script->setOnError(() =>
      reject(JsError.make("Could not load the ReScript compiler. Try again."))
    )
    script->setSrc(src)
    document->head->append(script)
  })

let makeInstance = version => {
  let api = global->Option.getOrThrow(~message="Compiler API unavailable")
  let instance = api->make
  if (
    version === PlaygroundConfig.Preview &&
      (instance->compilerVersion !== PlaygroundConfig.previewVersion || api->apiVersion !== "8")
  ) {
    panic("Compiler preview version mismatch")
  }
  instance->setModuleSystem("esmodule")
  instance
}

let load = async (~react, version) => {
  let root = PlaygroundConfig.compilerRoot(version)
  await loadScript(root ++ "/compiler.js")
  let libraries = PlaygroundConfig.libraries(~react, version)
  for i in 0 to libraries->Array.length - 1 {
    await loadScript(root ++ "/" ++ libraries->Array.getUnsafe(i))
  }
  makeInstance(version)
}

let message = (diagnostic: diagnostic) =>
  `Line ${Int.toString(diagnostic.row)}: ${diagnostic.shortMsg->String.replaceAllRegExp(
      /\x1b\[[0-9;]*m/g,
      "",
    )}`

let compile = (compiler, source) => {
  let result = compiler->rescript->compileSource(source)
  switch result.kind {
  | "success" =>
    Ok((result.jsCode->Option.getOr(""), result.warnings->Option.getOr([])->Array.map(message)))
  | _ => Error(result.errors->Option.getOr([])->Array.map(message)->Array.join("\n\n"))
  }
}

let format = (compiler, source) => {
  let result = compiler->rescript->formatSource(source)
  switch (result.kind, result.code) {
  | ("success", Some(code)) => Ok(code)
  | _ => Error(result.errors->Option.getOr([])->Array.map(message)->Array.join("\n\n"))
  }
}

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

@val external global: option<api> = "globalThis.rescript_compiler"
@get external apiVersion: api => string = "api_version"
@send external make: api => compiler = "make"
@get external compilerVersion: compiler => string = "version"
@send external setModuleSystem: (compiler, string) => unit = "setModuleSystem"
@get external rescript: compiler => language = "rescript"
@send external compileSource: (language, string) => output = "compile"
@send external formatSource: (language, string) => formatOutput = "format"

let makeInstance = () => {
  let api = global->Option.getOrThrow(~message="Compiler API unavailable")
  let instance = api->make
  if instance->compilerVersion !== PlaygroundConfig.compilerVersion || api->apiVersion !== "8" {
    panic("Experimental compiler version mismatch")
  }
  instance->setModuleSystem("esmodule")
  instance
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

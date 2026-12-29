type version = Alpha | Stable

let versions = [Alpha, Stable]

let versionId = version =>
  switch version {
  | Alpha => "v13.0.0-alpha.8"
  | Stable => "v12.3.1"
  }

let parseVersion = value =>
  switch value {
  | Some("v12.3.1") => Stable
  | _ => Alpha
  }

let source = `type status = Loading | Ready(string)

let label = state =>
  switch state {
  | Loading => "Loading…"
  | Ready(name) => "Hello " ++ name
  }`

let compilerRoot = version =>
  "https://rescript-lang.pages.dev/playground-bundles/" ++ versionId(version)

let libraries = (~react, version) =>
  if react {
    switch version {
    | Alpha => [
        "compiler-builtins/cmij.js",
        "@rescript/react/cmij.js",
        "@rescript/react-dom/cmij.js",
      ]
    | Stable => ["compiler-builtins/cmij.js", "@rescript/react/cmij.js"]
    }
  } else {
    ["compiler-builtins/cmij.js"]
  }

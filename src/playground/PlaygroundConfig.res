type version = Alpha | Stable | Preview

// An explicitly selected, temporary PR build. Ordinary playground URLs never use it.
let previewVersion = "13.0.0-alpha.9"
let previewRoot = "https://cdn.rescript-lang.org/dev-playground-bundles/pr-9686/bundle"

let versions = [Alpha, Stable]

let versionId = version =>
  switch version {
  | Alpha => "v13.0.0-alpha.8"
  | Stable => "v12.3.1"
  | Preview => "v" ++ previewVersion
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
  switch version {
  | Preview => previewRoot
  | _ => "https://rescript-lang.pages.dev/playground-bundles/" ++ versionId(version)
  }

let libraries = (~react, version) =>
  if react {
    switch version {
    | Alpha | Preview => [
        "compiler-builtins/cmij.js",
        "@rescript/react/cmij.js",
        "@rescript/react-dom/cmij.js",
      ]
    | Stable => ["compiler-builtins/cmij.js", "@rescript/react/cmij.js"]
    }
  } else {
    ["compiler-builtins/cmij.js"]
  }

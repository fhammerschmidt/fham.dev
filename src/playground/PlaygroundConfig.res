// The playground intentionally tracks this temporary compiler PR build.
let compilerVersion = "13.0.0-alpha.9"
let compilerRoot = "https://cdn.rescript-lang.org/dev-playground-bundles/pr-9686/bundle"
let compilerPr = "9686"

let source = `type status = Loading | Ready(string)

let label = state =>
  switch state {
  | Loading => "Loading…"
  | Ready(name) => "Hello " ++ name
  }`

let stdlib = "compiler-builtins/cmij.js"

let autocompleteSource = `let arr = [1, 2, 3]

arr->`

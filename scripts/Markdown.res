// The author-controlled front matter is passed through intact in the public JSON.
type dateInput
type metadata = {
  slug?: JSON.t,
  title?: JSON.t,
  date?: dateInput,
  draft?: JSON.t,
  aiDisclosure?: JSON.t,
  aiTranslation?: JSON.t,
  sourceRevision?: JSON.t,
  description?: JSON.t,
  playground?: JSON.t,
}
type frontMatter = {attributes: metadata, body: string}
@module("front-matter") external parse: string => frontMatter = "default"
@new external dateFromInput: dateInput => Date.t = "Date"

module Highlight = {
  type engine
  type grammar
  type language
  type result = {value: string}
  type options = {language: string}
  @module("highlight.js") external engine: engine = "default"
  @module("highlightjs-rescript") external grammar: grammar = "default"
  @send external registerLanguage: (engine, string, grammar) => unit = "registerLanguage"
  @send external getLanguage: (engine, string) => option<language> = "getLanguage"
  @send external highlight: (engine, string, options) => result = "highlight"
  @send external highlightAuto: (engine, string) => result = "highlightAuto"

  engine->registerLanguage("rescript", grammar)

  let render = (code, language) =>
    switch language {
    | None | Some("") => ""
    | Some(language) =>
      switch engine->getLanguage(language) {
      | Some(_) => highlight(engine, code, {language: language}).value
      | None => highlightAuto(engine, code).value
      }
    }
}

type renderer
type plugin
type options = {
  html: bool,
  xhtmlOut: bool,
  langPrefix: string,
  highlight: (string, option<string>) => string,
}
@new @module("remarkable") external make: (string, options) => renderer = "Remarkable"
@module("remarkable/dist/cjs/linkify.js") external linkify: plugin = "linkify"
@send external use: (renderer, plugin) => unit = "use"
@send external renderWith: (renderer, string) => string = "render"

let renderer = make(
  "full",
  {
    html: true,
    xhtmlOut: true,
    langPrefix: "hljs language-",
    highlight: Highlight.render,
  },
)
renderer->use(linkify)
let render = text => renderer->renderWith(text)

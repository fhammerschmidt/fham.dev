type playgroundCard = {player: string, image: string, description: string}

type post = {
  slug: string,
  title: string,
  date: option<string>,
  body: string,
  aiDisclosure?: bool,
  aiTranslation?: bool,
  description?: string,
  playground?: playgroundCard,
}

// parse5 decodes entities and parses the build-time Markdown renderer's HTML.
// Render that tree through Xote, rather than injecting an opaque HTML string.
type attr = {name: string, value: string}
type rec htmlNode = {
  nodeName: string,
  tagName?: string,
  value?: string,
  attrs?: array<attr>,
  childNodes?: array<htmlNode>,
}
type fragment = {childNodes: array<htmlNode>}
@module("parse5") external parseFragment: string => fragment = "parseFragment"

let rec nodeToView = node =>
  switch node.nodeName {
  | "#text" => s(node.value->Option.getOr(""))
  | "#comment" => View.fragment([])
  | _ =>
    switch node.tagName {
    | None => View.fragment([])
    | Some(tag) =>
      let attrs = node.attrs->Option.getOr([])->Array.map(attr => View.attr(attr.name, attr.value))
      let children = node.childNodes->Option.getOr([])->Array.map(nodeToView)
      View.element(tag, ~attrs, ~children, ())
    }
  }

let render = html => parseFragment(html).childNodes->Array.map(nodeToView)->View.fragment

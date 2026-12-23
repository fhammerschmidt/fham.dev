open BuildFs

type assertion<'a>
@module("bun:test") external describe: (string, unit => unit) => unit = "describe"
@module("bun:test") external test: (string, unit => unit) => unit = "test"
@module("bun:test") external expect: 'a => assertion<'a> = "expect"
@send external toBe: (assertion<'a>, 'a) => unit = "toBe"
@send external toContain: (assertion<string>, string) => unit = "toContain"
@send external toHaveLength: (assertion<array<'a>>, int) => unit = "toHaveLength"

@module("parse5") external parse: string => Content.htmlNode = "parse"

let firstSlug = "2024-11-29-bun-run-init-res-mjs"
let pagePaths = [
  "index.html",
  "about/index.html",
  "blog/index.html",
  "blog/" ++ firstSlug ++ "/index.html",
  "404.html",
]

let rec nodes = (node: Content.htmlNode): array<Content.htmlNode> =>
  [node, ...node.childNodes->Option.getOr([])->Array.flatMap(nodes)]
let attribute = (node: Content.htmlNode, name) =>
  node.attrs
  ->Option.flatMap(attrs => attrs->Array.find(attr => attr.name == name))
  ->Option.map(attr => attr.value)
let rec text = (node: Content.htmlNode) =>
  if node.nodeName == "#text" {
    node.value->Option.getOr("")
  } else {
    node.childNodes->Option.getOr([])->Array.map(text)->Array.join("")
  }
let html = path => Path.join("dist", path)->readFile
let allNodes = path => html(path)->parse->nodes
let tag = (node: Content.htmlNode, tag) => node.tagName == Some(tag)
let findTag = (all, name) => all->Array.find(node => tag(node, name))->Option.getOrThrow
let jsonField = (value, name) =>
  value->JSON.Decode.object->Option.flatMap(dict => dict->Dict.get(name))
let jsonString = (value, name) => jsonField(value, name)->Option.flatMap(JSON.Decode.string)

describe("static Xote output", () => {
  pagePaths->Array.forEach(path =>
    test(
      path ++ " has server-rendered layout, metadata and valid local references",
      () => {
        let all = allNodes(path)
        expect(
          all->Array.some(node => tag(node, "html") && attribute(node, "lang") == Some("en")),
        )->toBe(true)
        expect(all->Array.some(node => tag(node, "header")))->toBe(true)
        expect(
          nodes(findTag(all, "header"))->Array.some(
            node => attribute(node, "data-pipe-arrow") == Some(""),
          ),
        )->toBe(true)
        expect(
          all->Array.some(
            node =>
              tag(node, "link") &&
              attribute(node, "rel") == Some("icon") &&
              attribute(node, "href") == Some("/favicon.svg") &&
              attribute(node, "type") == Some("image/svg+xml"),
          ),
        )->toBe(true)
        expect(all->Array.some(node => tag(node, "footer")))->toBe(true)
        let scripts = all->Array.filter(node => tag(node, "script"))
        expect(scripts)->toHaveLength(1)
        let rules = scripts[0]->Option.getOrThrow
        expect(attribute(rules, "type"))->toBe(Some("speculationrules"))
        expect(attribute(rules, "src"))->toBe(None)
        let prefetch =
          text(rules)
          ->JSON.parseOrThrow
          ->jsonField("prefetch")
          ->Option.flatMap(JSON.Decode.array)
          ->Option.getOrThrow
        expect(prefetch[0]->Option.flatMap(rule => jsonString(rule, "eagerness")))->toBe(
          Some("moderate"),
        )
        expect(
          all->Array.filter(
            node => tag(node, "link") && attribute(node, "rel") == Some("canonical"),
          ),
        )->toHaveLength(1)
        expect(
          all->Array.some(
            node =>
              tag(node, "link") &&
              attribute(node, "rel") == Some("stylesheet") &&
              attribute(node, "href") == Some("/styles.css"),
          ),
        )->toBe(true)
        all->Array.forEach(
          node =>
            ["href", "src"]->Array.forEach(
              name =>
                switch attribute(node, name) {
                | Some(value)
                  if value->String.startsWith("/") && !(value->String.startsWith("//")) =>
                  let path = Path.join("dist", value)
                  let info = stat(path)
                  if info->isDirectory {
                    expect(Path.join(path, "index.html")->stat->statIsFile)->toBe(true)
                  }
                | _ => ()
                },
            ),
        )
      },
    )
  )

  test("the about page avatar is served from the site", () => {
    let avatar = allNodes("about/index.html")->findTag("img")
    expect(attribute(avatar, "src"))->toBe(Some("/images/avatar.webp"))
    expect(stat("dist/images/avatar.webp")->statIsFile)->toBe(true)
  })

  test("blog entries share one list container and interaction styles", () => {
    let section = allNodes("blog/index.html")->findTag("section")
    let group = section.childNodes->Option.getOr([])->findTag("div")
    let entries = nodes(section)->Array.filter(node => tag(node, "a"))
    expect(nodes(group)->Array.filter(node => tag(node, "a")))->toHaveLength(entries->Array.length)
    let class = entries[0]->Option.flatMap(node => attribute(node, "class"))->Option.getOrThrow
    expect(html("styles.css"))->toContain(
      `.${class}:hover h3 span,.${class}:focus-visible h3 span{color:var(--primary-color);`,
    )
  })

  test("home lists recent posts in chronological order", () => {
    let homepage = allNodes("index.html")
    let main = findTag(homepage, "main")
    expect(text(findTag(nodes(main), "h2")))->toBe("Florian Hammerschmidt")
    expect(homepage->Array.some(node => tag(node, "article")))->toBe(false)
    let listing = html("api/blog/pages/desc/0.json")->JSON.parseOrThrow
    let latest = listing->jsonField("items")->Option.flatMap(JSON.Decode.array)->Option.getOrThrow
    let expected =
      latest->Array.slice(~start=0, ~end=2)->Array.filterMap(post => jsonString(post, "slug"))
    let entries =
      nodes(main)->Array.filter(
        node =>
          tag(node, "a") &&
          attribute(node, "href")->Option.mapOr(
            false,
            href => href->String.startsWith("/blog/") && href != "/blog/",
          ),
      )
    expect(entries->Array.filterMap(node => attribute(node, "href"))->Array.join(","))->toBe(
      expected->Array.map(slug => `/blog/${slug}/`)->Array.join(","),
    )
    entries->Array.forEach(
      entry => {
        expect(nodes(entry)->Array.some(node => tag(node, "h3")))->toBe(true)
      },
    )
  })

  test("articles preserve Markdown content and code highlighting", () => {
    let post = allNodes("blog/" ++ firstSlug ++ "/index.html")
    let article = findTag(post, "article")
    expect(text(article))->toContain("Hello dear reader!")
    let articleClass = attribute(article, "class")->Option.getOrThrow
    let css = html("styles.css")
    expect(css)->toContain(`.${articleClass}>pre{`)
    expect(css)->toContain(
      "width:max-content;min-width:100%;max-width:min(1100px, calc(50vw + 50% - 20px));",
    )
    let block = findTag(nodes(article), "code")
    expect(attribute(block, "class")->Option.getOr(""))->toContain("language-res")
    expect(text(block))->toContain("switch await myResultPromise")
    expect(
      nodes(block)->Array.some(
        node =>
          attribute(node, "class")->Option.mapOr(
            false,
            value => value->String.includes("hljs-keyword"),
          ),
      ),
    )->toBe(true)
  })

  test("AI disclosure is opt-in and appears exactly once", () => {
    let listing = html("api/blog/pages/desc/0.json")->JSON.parseOrThrow
    let items = listing->jsonField("items")->Option.flatMap(JSON.Decode.array)->Option.getOrThrow
    items->Array.forEach(
      post => {
        let slug = jsonString(post, "slug")->Option.getOrThrow
        let optedIn =
          post
          ->jsonField("meta")
          ->Option.flatMap(meta => jsonField(meta, "aiDisclosure"))
          ->Option.flatMap(JSON.Decode.bool)
          ->Option.getOr(false)
        let all = allNodes("blog/" ++ slug ++ "/index.html")
        let disclosures =
          all->Array.filter(
            node => tag(node, "aside") && attribute(node, "aria-label") == Some("AI disclosure"),
          )
        expect(disclosures)->toHaveLength(optedIn ? 1 : 0)
        disclosures->Array.forEach(
          node =>
            expect(text(node))->toBe(
              "AI disclosure: this post was drafted by an agent, and reviewed by me.",
            ),
        )
      },
    )
  })

  test("public data and feed paths remain available", () => {
    let item = html("api/blog/items/" ++ firstSlug ++ ".json")->JSON.parseOrThrow
    expect(jsonString(item, "title"))->toBe(Some("bun run Init.res.mjs"))
    expect(jsonString(item, "date"))->toBe(Some("Fri, 29 Nov 2024 00:00:00 GMT"))
    ["asc", "desc"]->Array.forEach(
      direction => {
        let listing = html("api/blog/pages/" ++ direction ++ "/0.json")->JSON.parseOrThrow
        let items = jsonField(listing, "items")->Option.flatMap(JSON.Decode.array)->Option.getOr([])
        expect(items->Array.some(item => jsonString(item, "slug") == Some(firstSlug)))->toBe(true)
        expect(html("api/blog/feeds/" ++ direction ++ "/feed.xml"))->toContain(
          "<guid isPermaLink=\"false\">" ++ firstSlug ++ "</guid>",
        )
      },
    )
    expect(html("sitemap.xml"))->toContain("https://fham.dev/blog/" ++ firstSlug ++ "/")
    expect(html("CNAME")->String.trim)->toBe("fham.dev")
    expect(html("styles.css"))->toContain("--primary-color:#e6484f")
    expect(readdir("dist")->Array.filter(file => file->String.endsWith(".js")))->toHaveLength(0)
  })

  test("new article text and HTML entities render safely", () => {
    let all =
      App.render({
        path: ["blog", "example"],
        title: "A & B <title>",
        canonical: "https://fham.dev/blog/example/",
        posts: [
          {
            title: "A & B <title>",
            slug: "example",
            date: None,
            body: "<p>Escaped &lt;script&gt; &amp; text</p>",
          },
        ],
      })
      ->parse
      ->nodes
    expect(findTag(all, "title")->text)->toBe("A & B <title>")
    expect(findTag(all, "article")->text)->toBe("Escaped <script> & text")
    expect(nodes(findTag(all, "article"))->Array.some(node => tag(node, "script")))->toBe(false)
  })
})

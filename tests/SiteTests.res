open BuildFs

type assertion<'a>
@module("bun:test") external describe: (string, unit => unit) => unit = "describe"
@module("bun:test") external test: (string, unit => unit) => unit = "test"
@module("bun:test") external expect: 'a => assertion<'a> = "expect"
@send external toBe: (assertion<'a>, 'a) => unit = "toBe"
@send external toEqual: (assertion<'a>, 'a) => unit = "toEqual"
@send external toContain: (assertion<string>, string) => unit = "toContain"
@send external toHaveLength: (assertion<array<'a>>, int) => unit = "toHaveLength"

@module("parse5") external parse: string => Content.htmlNode = "parse"

let firstSlug = "2024-11-29-bun-run-init-res-mjs"
let pagePaths = [
  "index.html",
  "about/index.html",
  "blog/index.html",
  "blog/" ++ firstSlug ++ "/index.html",
  "blog/i-rescripted-my-blog-instead-of-writing-on-it/index.html",
  "blog/this-code-block-is-alive/index.html",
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
  test("the versioned stylesheet matches the generated CSS bytes", () => {
    let css = html("styles.css")
    let filename = Stylesheet.filename(css)
    expect(html(filename))->toBe(css)
    expect(Stylesheet.filename("abc"))->toBe(
      "styles-ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad.css",
    )
  })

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
              attribute(node, "href") == Some("/" ++ Stylesheet.filename(html("styles.css"))),
          ),
        )->toBe(true)
        all->Array.forEach(
          node =>
            ["href", "src"]->Array.forEach(
              name =>
                switch attribute(node, name) {
                | Some(value)
                  if value->String.startsWith("/") && !(value->String.startsWith("//")) =>
                  let path = Path.join("dist", value->String.split("?")->Array.getUnsafe(0))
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

  test("home and article preserve Markdown content and code highlighting", () => {
    let homepage = allNodes("index.html")
    let post = allNodes("blog/" ++ firstSlug ++ "/index.html")
    let article = findTag(post, "article")
    expect(text(article))->toContain("Hello dear reader!")
    let listing = html("api/blog/pages/desc/0.json")->JSON.parseOrThrow
    let latest = listing->jsonField("items")->Option.flatMap(JSON.Decode.array)->Option.getOrThrow
    let dates =
      latest->Array.filterMap(
        item => jsonString(item, "date")->Option.map(date => Date.fromString(date)->Date.getTime),
      )
    expect(dates->Array.map(date => Float.toString(date))->Array.join(","))->toBe(
      dates
      ->Array.toSorted((a, b) => Float.compare(b, a))
      ->Array.map(date => Float.toString(date))
      ->Array.join(","),
    )
    let latestSlug = latest[0]->Option.flatMap(post => jsonString(post, "slug"))->Option.getOrThrow
    let latestArticle = allNodes("blog/" ++ latestSlug ++ "/index.html")->findTag("article")
    expect(text(findTag(homepage, "article")))->toBe(text(latestArticle))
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
        language: En,
        alternates: [],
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
      })("/styles.css")
      ->parse
      ->nodes
    expect(findTag(all, "title")->text)->toBe("A & B <title>")
    expect(findTag(all, "article")->text)->toBe("Escaped <script> & text")
    expect(nodes(findTag(all, "article"))->Array.some(node => tag(node, "script")))->toBe(false)
  })
})

describe("compiler-only playground", () => {
  let landing = "playground/index.html"
  let embed = "playground/embed/index.html"
  let meta = (path, name) =>
    allNodes(path)
    ->Array.find(node => tag(node, "meta") && attribute(node, "name") == Some(name))
    ->Option.flatMap(node => attribute(node, "content"))

  test("static player card and social fallback have absolute matching URLs", () => {
    expect(meta(landing, "twitter:card"))->toBe(Some("player"))
    expect(meta(landing, "twitter:player"))->toBe(Some("https://fham.dev/playground/embed/"))
    expect(meta(landing, "twitter:player:width"))->toBe(Some("480"))
    expect(meta(landing, "twitter:player:height"))->toBe(Some("480"))
    expect(meta(landing, "twitter:image"))->toBe(Some("https://fham.dev/playground/card.png"))
    expect(meta(embed, "twitter:card"))->toBe(Some("summary_large_image"))
    expect(meta(embed, "twitter:player"))->toBe(None)
    expect(stat("dist/playground/card.png")->statIsFile)->toBe(true)
  })

  test("the autocomplete demo links to its exact source and its own static card", () => {
    let demo = "playground/autocomplete/index.html"
    let player = meta(demo, "twitter:player")->Option.getOrThrow
    expect(meta(demo, "twitter:card"))->toBe(Some("player"))
    expect(player)->toBe("https://fham.dev" ++ PlaygroundLink.autocompletePlayer)
    let query = player->String.slice(~start=player->String.indexOf("?"))
    expect(PlaygroundLink.read(query))->toBe(PlaygroundConfig.autocompleteSource)
    expect(PlaygroundLink.isAutocompletePlayer(query))->toBe(true)
    expect(PlaygroundLink.isAutocompletePlayer(""))->toBe(false)
    expect(meta(demo, "twitter:image"))->toBe(
      Some("https://fham.dev/playground/autocomplete/card.png"),
    )
    expect(stat("dist/playground/autocomplete/card.png")->statIsFile)->toBe(true)
    expect(
      allNodes(demo)->Array.findMap(
        node => attribute(node, "rel") == Some("canonical") ? attribute(node, "href") : None,
      ),
    )->toBe(Some("https://fham.dev" ++ PlaygroundLink.autocompletePath))
    expect(allNodes(demo)->findTag("script")->attribute("src"))->toBe(
      allNodes(landing)->findTag("script")->attribute("src"),
    )
    expect(allNodes(demo)->Array.findMap(node => attribute(node, "data-analysis-worker")))->toBe(
      allNodes(landing)->Array.findMap(node => attribute(node, "data-analysis-worker")),
    )
    expect(html(demo))->toContain("frame-src 'none'")
    expect(html(demo)->String.includes("unsafe-eval"))->toBe(false)
  })

  test("both entrypoints load the same isolated, content-hashed browser bundle", () => {
    let source = path => allNodes(path)->findTag("script")->attribute("src")->Option.getOrThrow
    let bundle = source(landing)
    expect(source(embed))->toBe(bundle)
    expect(bundle)->toContain("/playground/PlaygroundEmbed.res-")
    expect(stat(Path.join("dist", bundle))->statIsFile)->toBe(true)
    expect(html(bundle)->String.includes("@rescript/react/"))->toBe(false)
    expect(html(bundle)->String.includes("React bindings"))->toBe(false)
    [landing, embed]->Array.forEach(
      path => {
        let all = allNodes(path)
        expect(all->Array.filter(node => tag(node, "script")))->toHaveLength(1)
        expect(html(path))->toContain(
          "script-src 'self' https://cdn.rescript-lang.org; worker-src blob:;",
        )
        expect(html(path))->toContain("frame-src 'none'")
        expect(html(path)->String.includes("unsafe-eval"))->toBe(false)
        expect(html(path)->String.includes("'unsafe-inline'"))->toBe(false)
      },
    )
  })

  test("only the compact embed starts with a transparent canvas", () => {
    expect(allNodes(landing)->findTag("body")->attribute("class"))->toBe(None)
    expect(allNodes(embed)->findTag("body")->attribute("class"))->toBe(Some("embedded"))
  })
  test("embedded palettes and editor remain usable without modern color functions", () => {
    let path =
      allNodes(embed)
      ->Array.find(node => tag(node, "link") && attribute(node, "rel") == Some("stylesheet"))
      ->Option.flatMap(node => attribute(node, "href"))
      ->Option.getOrThrow
    let css = html(path)
    expect(css->String.includes("light-dark("))->toBe(false)
    expect(css)->toContain("--panel: #f7f7f7;")
    expect(css)->toContain("--panel: #1d1d1d;")
    expect(css)->toContain("@media (prefers-color-scheme: dark)")
    expect(css)->toContain(":root[data-theme=\"dark\"]")
    expect(css)->toContain("@supports (display: grid)")
    expect(css)->toContain(".completion-popup.closed { display: none; }")
  })
  test("explicit themes roundtrip without changing code", () => {
    expect(PlaygroundLink.theme(""))->toBe(PlaygroundLink.Auto)
    expect(PlaygroundLink.theme("?theme=auto"))->toBe(Auto)
    expect(PlaygroundLink.theme("?theme=unexpected"))->toBe(Auto)
    [PlaygroundLink.Light, Dark]->Array.forEach(
      theme => {
        let source = "let x = 1"
        let href = PlaygroundLink.href(~path="/playground/embed/", ~source, ~theme)
        let query = href->String.slice(~start=href->String.indexOf("?"))
        expect(PlaygroundLink.theme(query))->toBe(theme)
        expect(PlaygroundLink.read(query))->toBe(source)
      },
    )
  })

  test("share links preserve Unicode and legacy source without compiler selection", () => {
    let source = `let message = "Grüße, ReScript ♥"`
    let href = PlaygroundLink.href(~path="/playground/embed/", ~source)
    let query = href->String.slice(~start=href->String.indexOf("?"))
    expect(PlaygroundLink.read(query))->toBe(source)
    [
      "v12.3.1",
      "v13.0.0-alpha.8",
      "v13.0.0-alpha.9",
      "https://other.example/bundle",
    ]->Array.forEach(
      version => {
        let legacyQuery = query ++ "&version=" ++ version ++ "&react=1&theme=dark"
        expect(PlaygroundLink.read(legacyQuery))->toBe(source)
        expect(PlaygroundLink.theme(legacyQuery))->toBe(Dark)
        let share = PlaygroundLink.href(
          ~path="/playground/",
          ~source=PlaygroundLink.read(legacyQuery),
          ~theme=PlaygroundLink.theme(legacyQuery),
        )
        expect(share->String.includes("react="))->toBe(false)
        expect(share->String.includes("version="))->toBe(false)
        expect(share)->toContain("theme=dark")
      },
    )
    expect(PlaygroundLink.read("?code=b:%25"))->toBe(PlaygroundConfig.source)
    let htmlLike = `let message = "</script><img src=x onerror=alert(1)>😀"`
    let encoded = PlaygroundLink.encode(htmlLike)
    expect(encoded->String.includes("<"))->toBe(false)
    expect(PlaygroundLink.decode(encoded))->toBe(htmlLike)
  })
})

describe("interactive article", () => {
  let path = "blog/this-code-block-is-alive/index.html"
  let getMeta = (all, attr, name) =>
    all
    ->Array.find(node => tag(node, "meta") && attribute(node, attr) == Some(name))
    ->Option.flatMap(node => attribute(node, "content"))

  test("the article card and sandboxed iframe use exactly the same encoded snippet", () => {
    let all = allNodes(path)
    let article = all->findTag("article")
    let iframe = article->nodes->findTag("iframe")
    let src = attribute(iframe, "src")->Option.getOrThrow
    expect(attribute(iframe, "sandbox"))->toBe(Some("allow-scripts allow-popups"))
    expect(attribute(iframe, "loading"))->toBe(Some("lazy"))
    expect(getMeta(all, "name", "twitter:card"))->toBe(Some("player"))
    expect(getMeta(all, "name", "twitter:player"))->toBe(Some("https://fham.dev" ++ src))
    expect(getMeta(all, "name", "twitter:player:width"))->toBe(Some("480"))
    expect(getMeta(all, "name", "twitter:player:height"))->toBe(Some("480"))
    expect(getMeta(all, "name", "twitter:image"))->toBe(
      Some("https://fham.dev/images/playground-pacman.png"),
    )
    expect(getMeta(all, "property", "og:image"))->toBe(
      Some("https://fham.dev/images/playground-pacman.png"),
    )
    expect(stat("dist/images/playground-pacman.png")->statIsFile)->toBe(true)
    let source = PlaygroundLink.read(src->String.slice(~start=src->String.indexOf("?")))
    expect(source)->toContain("type tile = Wall | Dot(int) | Ghost")
    expect(source)->toContain("let score = eat(Dot(10))")
    expect(src->String.includes("version="))->toBe(false)
    expect(src->String.includes("react="))->toBe(false)
    expect(
      article->nodes->Array.some(node => tag(node, "a") && attribute(node, "href") == Some(src)),
    )->toBe(true)
    expect(
      article
      ->nodes
      ->Array.filter(
        node => tag(node, "aside") && attribute(node, "aria-label") == Some("AI disclosure"),
      ),
    )->toHaveLength(1)
    expect(all->Array.filter(node => tag(node, "script")))->toHaveLength(1)
  })

  test("the old article and homepage retain ordinary social metadata", () => {
    [
      "index.html",
      "blog/i-rescripted-my-blog-instead-of-writing-on-it/index.html",
      "blog/2024-11-29-bun-run-init-res-mjs/index.html",
    ]->Array.forEach(
      path => {
        let all = allNodes(path)
        expect(getMeta(all, "name", "twitter:card"))->toBe(Some("summary_large_image"))
        expect(getMeta(all, "name", "twitter:player"))->toBe(None)
      },
    )
  })
})

describe("ReScript editor syntax", () => {
  test("the lightweight lexer preserves source exactly and colours common language tokens", () => {
    let source = `/* outer /* nested */ comment */
@inline
let tile: int = 42
let result = Some("<img src=x> ♥")
// last comment
let compare = tile < 50`
    let tokens = SourceHighlight.tokenize(source)
    expect(tokens->Array.map(token => token.SourceHighlight.text)->Array.join(""))->toBe(source)
    let has = (kind, text) => tokens->Array.some(token => token.kind == kind && token.text == text)
    expect(has(Comment, "/* outer /* nested */ comment */"))->toBe(true)
    expect(has(Comment, "// last comment"))->toBe(true)
    expect(has(Attribute, "@inline"))->toBe(true)
    expect(has(Keyword, "let"))->toBe(true)
    expect(has(Builtin, "int"))->toBe(true)
    expect(has(Number, "42"))->toBe(true)
    expect(has(Constructor, "Some"))->toBe(true)
    expect(has(StringLiteral, `"<img src=x> ♥"`))->toBe(true)
    expect(has(Operator, "<"))->toBe(true)
  })

  test("incomplete edits and Unicode are not lost or treated as HTML", () => {
    [
      `let x = "unterminated <script>`,
      `/* incomplete`,
      `let x = "a\\\"b"`,
      `let emoji = "🍺"\n`,
    ]->Array.forEach(
      source =>
        expect(
          SourceHighlight.tokenize(source)
          ->Array.map(token => token.SourceHighlight.text)
          ->Array.join(""),
        )->toBe(source),
    )
  })
})

describe("multilingual static blog", () => {
  let suffixes = [
    "",
    "about/",
    "blog/",
    "blog/2024-11-29-bun-run-init-res-mjs/",
    "blog/i-rescripted-my-blog-instead-of-writing-on-it/",
    "blog/this-code-block-is-alive/",
  ]
  let canonical = all =>
    all
    ->Array.find(node => tag(node, "link") && attribute(node, "rel") == Some("canonical"))
    ->Option.flatMap(node => attribute(node, "href"))
  let alternate = (all, lang) =>
    all
    ->Array.find(node =>
      tag(node, "link") &&
      attribute(node, "rel") == Some("alternate") &&
      attribute(node, "hreflang") == Some(lang)
    )
    ->Option.flatMap(node => attribute(node, "href"))
  let meta = (all, name) =>
    all
    ->Array.find(node => tag(node, "meta") && attribute(node, "name") == Some(name))
    ->Option.flatMap(node => attribute(node, "content"))

  suffixes->Array.forEach(suffix =>
    test(
      "all six reciprocal static language links: " ++ suffix,
      () => {
        Language.all->Array.forEach(
          language => {
            let all = allNodes(Language.filePrefix(language) ++ suffix ++ "index.html")
            let path = Language.href(language, "/" ++ suffix)
            expect(all->findTag("html")->attribute("lang"))->toBe(Some(Language.tag(language)))
            expect(canonical(all))->toBe(Some(Language.siteUrl ++ path))
            expect(alternate(all, "x-default"))->toBe(Some(Language.siteUrl ++ "/" ++ suffix))
            let scripts = all->Array.filter(node => tag(node, "script"))
            expect(scripts)->toHaveLength(1)
            expect(scripts[0]->Option.flatMap(node => attribute(node, "type")))->toBe(
              Some("speculationrules"),
            )
            let menu = all->findTag("header")->nodes->findTag("details")
            let summary = menu->nodes->findTag("summary")
            expect(attribute(menu, "open"))->toBe(None)
            expect(summary->text)->toContain(Language.flag(language))
            expect(summary->text)->toContain(Language.nativeName(language))
            expect(attribute(summary, "aria-label")->Option.getOrThrow)->toContain(
              Language.nativeName(language),
            )
            expect(menu->nodes->Array.filter(node => tag(node, "li")))->toHaveLength(6)
            Language.all->Array.forEach(
              other => {
                let otherPath = Language.href(other, "/" ++ suffix)
                expect(alternate(all, Language.tag(other)))->toBe(
                  Some(Language.siteUrl ++ otherPath),
                )
                expect(
                  all->Array.some(
                    node =>
                      attribute(node, "lang") == Some(Language.tag(other)) &&
                      text(node)->String.includes(Language.flag(other)) &&
                      text(node)->String.includes(Language.nativeName(other)) &&
                      attribute(node, "aria-label") == Some(Language.nativeName(other)) &&
                      attribute(node, "title") == Some(Language.nativeName(other)) && if (
                        other == language
                      ) {
                        tag(node, "span") && attribute(node, "aria-current") == Some("page")
                      } else {
                        tag(node, "a") &&
                        attribute(node, "hreflang") == Some(Language.tag(other)) &&
                        attribute(node, "href") == Some(otherPath)
                      },
                  ),
                )->toBe(true)
              },
            )
          },
        )
      },
    )
  )

  test("the language disclosure only offers available counterpart pages", () => {
    let rendered = (~alternates) =>
      SSR.renderToString(() => <Header path=["blog", "partial"] language=Language.En alternates />)
      ->parse
      ->nodes
    let english: Language.alternate = {language: En, path: "/blog/partial/"}
    let german: Language.alternate = {language: De, path: "/de/blog/partial/"}
    let partial = rendered(~alternates=[english, german])->findTag("details")->nodes
    expect(partial->Array.filter(node => tag(node, "li")))->toHaveLength(2)
    let links = partial->Array.filter(node => tag(node, "a"))
    expect(links)->toHaveLength(1)
    expect(links[0]->Option.flatMap(node => attribute(node, "href")))->toBe(Some(german.path))
    expect(rendered(~alternates=[english])->Array.some(node => tag(node, "details")))->toBe(false)
    expect(allNodes("404.html")->Array.some(node => tag(node, "details")))->toBe(false)
  })

  test("translations keep exact article code and the authoritative compiler embed", () => {
    let enFirst = allNodes("blog/" ++ firstSlug ++ "/index.html")->findTag("article")
    let deFirst = allNodes("de/blog/" ++ firstSlug ++ "/index.html")->findTag("article")
    expect(deFirst->nodes->findTag("code")->text)->toBe(enFirst->nodes->findTag("code")->text)
    expect(deFirst->text)->toContain("Hallo, liebe Leserinnen und Leser!")
    expect(deFirst->nodes->findTag("aside")->text)->toContain(
      "Die deutsche Übersetzung dieses Beitrags wurde mit KI-Unterstützung erstellt",
    )
    expect(enFirst->nodes->Array.filter(node => tag(node, "aside")))->toHaveLength(0)
    let en = allNodes("blog/this-code-block-is-alive/index.html")
    let de = allNodes("de/blog/this-code-block-is-alive/index.html")
    expect(de->findTag("title")->text)->toBe("Dieser Codeblock lebt - fham.dev")
    expect(de->findTag("article")->text)->toContain("Punkte Pac-Man")
    expect(de->findTag("article")->nodes->findTag("aside")->text)->toContain(
      "von einem KI-Agenten entworfen, mit KI-Unterstützung ins Deutsche übersetzt",
    )
    expect(de->findTag("iframe")->attribute("src"))->toBe(en->findTag("iframe")->attribute("src"))
    expect(meta(de, "twitter:player"))->toBe(meta(en, "twitter:player"))
    expect(meta(de, "twitter:image"))->toBe(meta(en, "twitter:image"))
    expect(meta(de, "twitter:description")->Option.getOrThrow)->toContain("Punktesammeln")
    expect(de->findTag("iframe")->attribute("title"))->toBe(Some("Interaktives ReScript-Beispiel"))
    expect(de->findTag("iframe")->attribute("sandbox"))->toBe(Some("allow-scripts allow-popups"))
  })

  test("German home, lists, date and feeds are localized without replacing English", () => {
    let home = allNodes("de/index.html")
    let latest = allNodes("de/blog/this-code-block-is-alive/index.html")
    expect(home->findTag("article")->text)->toBe(latest->findTag("article")->text)
    expect(home->findTag("header")->text)->toContain("Über mich")
    expect(home->Array.some(node => tag(node, "div") && text(node) == "29.12.2026"))->toBe(true)
    expect(
      allNodes("index.html")->Array.some(node => tag(node, "div") && text(node) == "2026/12/29"),
    )->toBe(true)
    expect(
      allNodes("de/blog/index.html")->Array.some(
        node =>
          tag(node, "a") && attribute(node, "href") == Some("/de/blog/this-code-block-is-alive/"),
      ),
    )->toBe(true)
    // The historical filename AND slug aliases must stay in their own locale.
    let enItem = html("api/blog/items/this-code-block-is-alive.json")->JSON.parseOrThrow
    let deItem = html("de/api/blog/items/this-code-block-is-alive.json")->JSON.parseOrThrow
    expect(jsonString(enItem, "title"))->toBe(Some("This code block is alive"))
    expect(jsonString(deItem, "title"))->toBe(Some("Dieser Codeblock lebt"))
    expect(html("api/blog/items/2026-12-29-this-code-block-is-alive.json"))->toBe(
      html("api/blog/items/this-code-block-is-alive.json"),
    )
    expect(html("de/api/blog/items/2026-12-29-this-code-block-is-alive.json"))->toBe(
      html("de/api/blog/items/this-code-block-is-alive.json"),
    )
    let deFeed = html("de/api/blog/feeds/desc/feed.xml")
    let enFeed = html("api/blog/feeds/desc/feed.xml")
    expect(deFeed)->toContain("<language>de</language>")
    expect(deFeed)->toContain("https://fham.dev/de/blog/this-code-block-is-alive/")
    expect(deFeed)->toContain("Dieser Codeblock lebt")
    expect(enFeed)->toContain("https://fham.dev/blog/this-code-block-is-alive/")
    expect(enFeed->String.includes("/de/blog/"))->toBe(false)
    expect(html("sitemap.xml"))->toContain("https://fham.dev/de/blog/this-code-block-is-alive/")
    Language.all->Array.forEach(
      language => expect(alternate(allNodes("404.html"), Language.tag(language)))->toBe(None),
    )
  })

  test(
    "new translations preserve source code and provide local feeds without claiming human review",
    () => {
      let enFirst = allNodes("blog/" ++ firstSlug ++ "/index.html")->findTag("article")
      let enLatest = allNodes("blog/this-code-block-is-alive/index.html")
      let cases = [
        (
          Language.Fr,
          "Ce bloc de code est vivant",
          "29/12/2026",
          "Cette traduction a été réalisée à l’aide de l’IA",
          "Le texte original a été rédigé par un agent d’IA",
        ),
        (
          Language.Ko,
          "이 코드 블록은 살아 있습니다",
          "2026년 12월 29일",
          "이 번역은 AI의 도움으로 작성되었으며",
          "원문은 AI 에이전트가 초안을 작성했고",
        ),
        (
          Language.Ja,
          "このコードブロックは生きている",
          "2026年12月29日",
          "この翻訳は AI の支援で作成されており",
          "原文は AI エージェントが下書きを作成し",
        ),
        (
          Language.PtBr,
          "Este bloco de código está vivo",
          "29/12/2026",
          "Esta tradução foi produzida com auxílio de IA",
          "O texto original foi redigido por um agente de IA",
        ),
      ]
      cases->Array.forEach(
        ((language, title, date, translationDisclosure, draftDisclosure)) => {
          let prefix = Language.filePrefix(language)
          let first = allNodes(prefix ++ "blog/" ++ firstSlug ++ "/index.html")->findTag("article")
          let latest = allNodes(prefix ++ "blog/this-code-block-is-alive/index.html")
          let latestArticle = latest->findTag("article")
          expect(first->nodes->findTag("code")->text)->toBe(enFirst->nodes->findTag("code")->text)
          let firstDisclosure = first->nodes->findTag("aside")->text
          expect(firstDisclosure)->toContain(translationDisclosure)
          expect(firstDisclosure->String.includes(draftDisclosure))->toBe(false)
          let latestDisclosure = latestArticle->nodes->findTag("aside")->text
          expect(latestDisclosure)->toContain(translationDisclosure)
          expect(latestDisclosure)->toContain(draftDisclosure)
          expect(latest->findTag("title")->text)->toBe(title ++ " - fham.dev")
          expect(latest->Array.some(node => tag(node, "div") && text(node) == date))->toBe(true)
          expect(latest->findTag("iframe")->attribute("src"))->toBe(
            enLatest->findTag("iframe")->attribute("src"),
          )
          expect(meta(latest, "twitter:player"))->toBe(meta(enLatest, "twitter:player"))
          expect(meta(latest, "twitter:image"))->toBe(meta(enLatest, "twitter:image"))
          expect(latest->findTag("iframe")->attribute("sandbox"))->toBe(
            Some("allow-scripts allow-popups"),
          )
          let feed = html(prefix ++ "api/blog/feeds/desc/feed.xml")
          expect(feed)->toContain("<language>" ++ Language.tag(language) ++ "</language>")
          expect(feed)->toContain(
            Language.siteUrl ++ Language.href(language, "/blog/this-code-block-is-alive/"),
          )
          expect(feed)->toContain(title)
          let itemPath = prefix ++ "api/blog/items/this-code-block-is-alive.json"
          expect(html(itemPath))->toBe(
            html(prefix ++ "api/blog/items/2026-12-29-this-code-block-is-alive.json"),
          )
          let item = html(itemPath)->JSON.parseOrThrow
          expect(jsonString(item, "title"))->toBe(Some(title))
          let revision =
            item
            ->jsonField("meta")
            ->Option.flatMap(meta => jsonString(meta, "sourceRevision"))
            ->Option.getOrThrow
          expect(revision->String.startsWith("sha256-"))->toBe(true)
          expect(revision->String.length)->toBe(71)
        },
      )
    },
  )
})

describe("experimental semantic completion", () => {
  test("all modes share one trusted, safely encoded compiler worker", () => {
    let paths = [
      "playground/index.html",
      "playground/embed/index.html",
      "playground/preview/index.html",
    ]
    let payload = path =>
      allNodes(path)
      ->Array.findMap(node => attribute(node, "data-analysis-worker"))
      ->Option.getOrThrow
    let bundle = path => allNodes(path)->findTag("script")->attribute("src")
    let worker = payload(paths[0]->Option.getOrThrow)
    expect(worker->String.startsWith("b:"))->toBe(true)
    expect(worker->String.includes("<"))->toBe(false)
    expect(worker->String.includes("\""))->toBe(false)
    let workerCode = PlaygroundLink.decode(worker)
    expect(workerCode)->toContain(PlaygroundConfig.compilerRoot)
    expect(workerCode)->toContain("compiler-with-analysis.js")
    expect(workerCode)->toContain("compiler-builtins/cmij.js")
    expect(workerCode->String.includes("@rescript/react/"))->toBe(false)
    expect(workerCode->String.includes("https://rescript-lang.pages.dev"))->toBe(false)
    expect(PlaygroundConfig.compilerVersion)->toBe("13.0.0-alpha.9")
    paths->Array.forEach(
      path => {
        expect(payload(path))->toBe(worker)
        expect(bundle(path))->toBe(bundle("playground/index.html"))
        expect(html(path))->toContain("worker-src blob:")
        expect(html(path))->toContain("script-src 'self' https://cdn.rescript-lang.org;")
        expect(html(path)->String.includes("unsafe-eval"))->toBe(false)
        expect(html(path)->String.includes("allow-same-origin"))->toBe(false)
        expect(
          allNodes(path)->Array.findMap(
            node => attribute(node, "rel") == Some("canonical") ? attribute(node, "href") : None,
          ),
        )->toBe(Some("https://fham.dev/playground/"))
      },
    )
    expect(html("playground/preview/index.html"))->toContain("noindex, nofollow")
    expect(html("playground/index.html")->String.includes("noindex"))->toBe(false)
    expect(
      BuildFs.readdir("dist/playground")->Array.some(
        name => name->String.startsWith("AnalysisWorker"),
      ),
    )->toBe(false)
  })
  test("automatic completion recognizes dot and pipe at the caret", () => {
    let cases = [
      ("Array.", 6, true),
      ("arr->", 5, true),
      ("arr-", 4, false),
      ("x >", 3, false),
      ("->suffix", 2, true),
      ("arr->ma", 7, false),
      ("arr->ma", 5, true),
      ("😀arr->", 7, true),
      ("", 0, false),
      ("->", 1, false),
      ("->", 3, false),
    ]
    cases->Array.forEach(
      ((source, cursor, expected)) =>
        expect(PlaygroundAnalysis.shouldTrigger(~source, ~cursor))->toBe(expected),
    )
  })
  test("replacement uses UTF-16 offsets and rejects mismatched ranges", () => {
    let source = "let x = \"😀\"; let a = Array.mazz"
    let cursor = source->String.length - 2
    let position = PlaygroundAnalysis.positionAt(source, cursor)
    expect(PlaygroundAnalysis.offsetAt(source, position))->toBe(Some(cursor))
    let range: PlaygroundAnalysis.range = {
      start: PlaygroundAnalysis.positionAt(source, cursor - 2),
      end: PlaygroundAnalysis.positionAt(source, cursor + 2),
    }
    expect(PlaygroundAnalysis.replace(~source, ~cursor, ~range, ~text="map"))->toEqual(
      Some(("let x = \"😀\"; let a = Array.map", cursor + 1)),
    )
    expect(PlaygroundAnalysis.replace(~source, ~cursor=0, ~range, ~text="map"))->toBe(None)
    expect(PlaygroundAnalysis.offsetAt(source, {line: 99, character: 0}))->toBe(None)
  })
  test("unsupported snippet and multi-edit actions cannot silently change source", () => {
    expect(PlaygroundAnalysis.candidate({label: "map", detail: "typed"}))->toEqual(
      Some({label: "map", detail: "typed", text: "map"}),
    )
    expect(PlaygroundAnalysis.candidate({label: "map", insertTextFormat: 2}))->toBe(None)
    expect(
      PlaygroundAnalysis.candidate({label: "map", additionalTextEdits: [{newText: "other"}]}),
    )->toBe(None)
  })
})

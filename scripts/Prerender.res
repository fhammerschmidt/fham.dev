open BuildFs

let baseUrl = Language.siteUrl
let siteTitle = "fham.dev"
let dist = "dist"
let pageSize = 20

type postFields = {
  slug: string,
  filename: string,
  title: string,
  date?: string,
  draft: bool,
  meta: Markdown.metadata,
}
type post = {...postFields, body: string, summary: string, playground?: Content.playgroundCard}
type item = {...postFields, body: string}
type listItem = {...postFields, summary: string}
type listing = {
  hasPreviousPage: bool,
  hasNextPage: bool,
  totalCount: int,
  items: array<listItem>,
}
type route = {
  path: array<string>,
  language: Language.t,
  file: string,
  title: string,
  canonical: string,
  alternate: option<string>,
}

let validSlug = RegExp.fromString("^[a-zA-Z0-9][a-zA-Z0-9._-]*$")
let validateSlug = slug =>
  if validSlug->RegExp.test(slug) {
    slug
  } else {
    panic("Invalid post slug: " ++ slug)
  }

let playgroundCard = (meta: Markdown.metadata, inherited: option<Content.playgroundCard>) =>
  switch meta.playground {
  | None => None
  | Some(JSON.Object(fields)) => {
      let field = name =>
        fields
        ->Dict.get(name)
        ->Option.flatMap(JSON.Decode.string)
        ->Option.getOrThrow(~message="Missing playground field: " ++ name)
      switch inherited {
      | Some(card) =>
        if fields->Dict.has("source") || fields->Dict.has("image") {
          panic("Translations must reuse the English playground source and image")
        }
        Some({...card, description: field("description")})
      | None =>
        let source = field("source")
        let image = field("image")
        if source->String.length > PlaygroundLink.limit {
          panic("Playground source is too long")
        }

        // Only local, existing PNGs can be used as a social-card fallback.
        if (
          !(image->String.startsWith("/images/")) ||
          image->String.includes("..") ||
          !(image->String.endsWith(".png")) ||
          !(Path.join("static", image)->stat->statIsFile)
        ) {
          panic("Invalid playground image: " ++ image)
        }
        let player = PlaygroundLink.href(~path="/playground/embed/", ~source, ~version=Alpha)
        Some({
          Content.player: baseUrl ++ player,
          image: baseUrl ++ image,
          description: field("description"),
        })
      }
    }
  | Some(_) => panic("Invalid playground front matter")
  }

let embed = (language, card: Content.playgroundCard) => {
  let title = Language.text(
    language,
    ~en="Interactive ReScript example",
    ~de="Interaktives ReScript-Beispiel",
  )
  let label = Language.text(
    language,
    ~en="Open the example in its own tab",
    ~de="Beispiel in einem eigenen Tab öffnen",
  )
  let path =
    card.player->String.slice(~start=baseUrl->String.length)->String.replaceAll("&", "&amp;")
  `<figure class="playground-example"><iframe title="${title}" src="${path}" width="480" height="480" loading="lazy" sandbox="allow-scripts allow-popups"></iframe><figcaption><a href="${path}" target="_blank" rel="noopener noreferrer">${label}</a></figcaption></figure>`
}

let loadPost = (~language: Language.t, ~originals: array<post>, directory, entry): post => {
  let name = entry->BuildFs.name
  let filename = Path.basename(name, ".md")->validateSlug
  let {attributes: meta, body} = Path.join(directory, name)->readFile->Markdown.parse
  let slug = switch meta.slug {
  | None | Some(JSON.Null) => filename
  | Some(String(slug)) => validateSlug(slug)
  | Some(value) => panic("Invalid post slug: " ++ JSON.stringify(value))
  }
  let original = switch language {
  | En => None
  | De =>
    Some(
      originals
      ->Array.find(post => post.slug == slug)
      ->Option.getOrThrow(~message="Missing English original for " ++ slug),
    )
  }
  let playground = playgroundCard(meta, original->Option.flatMap(post => post.playground))
  let markup = Markdown.render(body)
  let renderedBody = switch playground {
  | Some(card) =>
    if markup->String.includes("<!--playground-->") {
      markup->String.replace("<!--playground-->", embed(language, card))
    } else {
      panic("Playground post needs a <!--playground--> marker: " ++ filename)
    }
  | None => markup
  }
  let truncation = body->String.indexOf("<!--truncate-->")
  let date = meta.date->Option.map(value => {
    let date = Markdown.dateFromInput(value)
    if date->Date.getTime->Float.isNaN {
      panic("Invalid post date: " ++ filename)
    }
    date->Date.toUTCString
  })

  {
    slug,
    filename,
    title: meta.title->Option.flatMap(JSON.Decode.string)->Option.getOr("Untitled"),
    date: ?switch original {
    | Some(post) => post.date
    | None => date
    },
    draft: meta.draft->Option.flatMap(JSON.Decode.bool)->Option.getOr(false),
    meta,
    ?playground,
    body: renderedBody,
    summary: body
    ->String.slice(~start=0, ~end=truncation == -1 ? 250 : truncation)
    ->Markdown.render,
  }
}

let dateTime = (post: post) =>
  post.date->Option.map(date => Date.fromString(date)->Date.getTime)->Option.getOr(0.)

let loadPosts = (~language, ~originals=[]) => {
  let directory = Language.text(language, ~en="content/blog", ~de="content/blog/de")
  let published =
    directory
    ->entries
    ->Array.filter(entry => entry->isFile && entry->name->String.endsWith(".md"))
    ->Array.map(entry => loadPost(~language, ~originals, directory, entry))
    ->Array.filter(post => !post.draft)

  let slugs = Set.make()
  published->Array.forEach(post => {
    if slugs->Set.has(post.slug) {
      panic("Duplicate post slug: " ++ post.slug)
    }
    slugs->Set.add(post.slug)
  })

  published->Array.sort((a, b) => {
    let byDate = Float.compare(dateTime(b), dateTime(a))
    if byDate == Ordering.equal {
      Float.compare(b.slug->String.localeCompare(a.slug), 0.)
    } else {
      byDate
    }
  })
  published
}

let write = (path, contents) => {
  let dest = Path.join(dist, path)
  Path.dirname(dest)->mkdir({recursive: true})
  writeFile(dest, contents)
}

let writeJson = (path, value) =>
  write(path, value->JSON.stringifyAny->Option.getOrThrow(~message="Cannot encode " ++ path))

let xml = value =>
  value
  ->String.replaceAll("&", "&amp;")
  ->String.replaceAll("<", "&lt;")
  ->String.replaceAll(">", "&gt;")
  ->String.replaceAll("\"", "&quot;")
  ->String.replaceAll("'", "&apos;")

let urlFor = (language, post: post) =>
  baseUrl ++ Language.href(language, "/blog/" ++ post.slug ++ "/")

let feed = (language, posts: array<post>, direction) => {
  let self = baseUrl ++ Language.href(language, "/api/blog/feeds/" ++ direction ++ "/feed.xml")
  let lang = Language.text(language, ~en="", ~de="<language>de</language>")
  let home = Language.text(language, ~en=baseUrl, ~de=baseUrl ++ "/de/")
  let latest =
    posts
    ->Array.filterMap(post => post.date->Option.map(date => Date.fromString(date)->Date.getTime))
    ->Array.filter(Float.isFinite)
  let lastBuildDate = switch latest[0] {
  | None => Date.make()->Date.toUTCString
  | Some(first) =>
    latest
    ->Array.reduce(first, (latest, date) => date > latest ? date : latest)
    ->Date.fromTime
    ->Date.toUTCString
  }
  let items =
    posts
    ->Array.map(post => {
      let pubDate = post.date->Option.mapOr("", date => "<pubDate>" ++ xml(date) ++ "</pubDate>")
      `<item><title>${xml(post.title)}</title><link>${xml(
          urlFor(language, post),
        )}</link><guid isPermaLink="false">${xml(
          Language.filePrefix(language) ++ post.slug,
        )}</guid>${pubDate}</item>`
    })
    ->Array.join("")
  "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" ++
  `<rss xmlns:atom="http://www.w3.org/2005/Atom" version="2.0"><channel><title>${xml(
      siteTitle,
    )}</title><description>${xml(
      Language.siteDescription(language),
    )}</description><link>${home}</link>${lang}<lastBuildDate>${lastBuildDate}</lastBuildDate><atom:link href="${self}" rel="self" type="application/rss+xml"/>${items}</channel></rss>` ++ "\n"
}

let makeRoutes = (language, posts: array<post>, otherPosts: array<post>): array<route> => {
  let route = (~path, ~file, ~title, ~suffix, ~paired=true) => {
    path,
    language,
    file: Language.filePrefix(language) ++ file,
    title,
    canonical: baseUrl ++ Language.href(language, suffix),
    alternate: paired ? Some(Language.href(Language.other(language), suffix)) : None,
  }
  let pages = [
    route(
      ~path=[],
      ~file="index.html",
      ~title=posts[0]->Option.mapOr(siteTitle, post => post.title ++ " - " ++ siteTitle),
      ~suffix="/",
    ),
    route(~path=["about"], ~file="about/index.html", ~title=siteTitle, ~suffix="/about/"),
    route(~path=["blog"], ~file="blog/index.html", ~title="Blog - " ++ siteTitle, ~suffix="/blog/"),
    ...posts->Array.map(post =>
      route(
        ~path=["blog", post.slug],
        ~file="blog/" ++ post.slug ++ "/index.html",
        ~title=post.title ++ " - " ++ siteTitle,
        ~suffix="/blog/" ++ post.slug ++ "/",
        ~paired=otherPosts->Array.some(other => other.slug == post.slug),
      )
    ),
  ]
  switch language {
  | En =>
    [
      ...pages,
      route(
        ~path=["404.html"],
        ~file="404.html",
        ~title=siteTitle,
        ~suffix="/404.html",
        ~paired=false,
      ),
    ]
  | De => pages
  }
}

module Styles = {
  @unboxed
  type inserted = Css(string) | Flag(bool)
  type cache = {inserted: dict<inserted>}
  @module("@emotion/css") external cache: cache = "cache"

  // Only the generated CSS, not Emotion's JS runtime, is shipped to the browser.
  let get = () =>
    cache.inserted
    ->Dict.valuesToArray
    ->Array.filterMap(value =>
      switch value {
      | Css(css) => Some(css)
      | Flag(_) => None
      }
    )
    ->Array.join("\n")
}

let writeData = (language, posts: array<post>) => {
  let prefix = Language.filePrefix(language)
  // Retain the former rescript-pages JSON/RSS paths for old links and subscribers.
  posts->Array.forEach(post => {
    let item: item = {
      slug: post.slug,
      filename: post.filename,
      title: post.title,
      date: ?post.date,
      draft: post.draft,
      meta: post.meta,
      body: post.body,
    }
    writeJson(prefix ++ "api/blog/items/" ++ post.filename ++ ".json", item)
    if post.slug != post.filename {
      writeJson(prefix ++ "api/blog/items/" ++ post.slug ++ ".json", item)
    }
  })

  [("desc", posts), ("asc", posts->Array.toReversed)]->Array.forEach(((direction, sorted)) => {
    let items = sorted->Array.map(post => {
      let item: listItem = {
        slug: post.slug,
        filename: post.filename,
        title: post.title,
        date: ?post.date,
        draft: post.draft,
        meta: post.meta,
        summary: post.summary,
      }
      item
    })
    let totalCount = Array.length(items)
    let directory = prefix ++ "api/blog/pages/" ++ direction ++ "/"
    let listing: listing = {hasPreviousPage: false, hasNextPage: false, totalCount, items}
    writeJson(directory ++ "0.json", listing)
    let pages = (totalCount + pageSize - 1) / pageSize
    for i in 1 to pages {
      let listing: listing = {
        hasPreviousPage: i > 1,
        hasNextPage: i < pages,
        totalCount,
        items: items->Array.slice(~start=(i - 1) * pageSize, ~end=i * pageSize),
      }
      writeJson(directory ++ Int.toString(i) ++ ".json", listing)
    }
    write(
      prefix ++ "api/blog/feeds/" ++ direction ++ "/feed.xml",
      feed(language, sorted, direction),
    )
  })
}

let prerender = async () => {
  let posts = loadPosts(~language=En)
  let translations = loadPosts(~language=De, ~originals=posts)
  remove(dist, {recursive: true, force: true})
  copy("static", dist, {recursive: true})
  let routes = [...makeRoutes(En, posts, translations), ...makeRoutes(De, translations, posts)]
  let toPagePosts = (posts: array<post>) =>
    posts->Array.map(post => {
      let item: Content.post = {
        slug: post.slug,
        title: post.title,
        date: post.date,
        body: post.body,
        aiDisclosure: ?(post.meta.aiDisclosure->Option.flatMap(JSON.Decode.bool)),
        aiTranslation: ?(post.meta.aiTranslation->Option.flatMap(JSON.Decode.bool)),
        description: ?(post.meta.description->Option.flatMap(JSON.Decode.string)),
        playground: ?post.playground,
      }
      item
    })
  let enPosts = toPagePosts(posts)
  let dePosts = toPagePosts(translations)
  let pages = routes->Array.map(route => (
    route.file,
    App.render({
      path: route.path,
      language: route.language,
      alternate: route.alternate,
      title: route.title,
      canonical: route.canonical,
      posts: route.language == En ? enPosts : dePosts,
    }),
  ))
  let css = Styles.get()
  let filename = Stylesheet.filename(css)
  write(filename, css)
  // Keep the unversioned path for existing HTML cached before content hashing.
  write("styles.css", css)
  pages->Array.forEach(((file, render)) => write(file, render("/" ++ filename)))
  let locations =
    routes
    ->Array.map(route => "<url><loc>" ++ xml(route.canonical) ++ "</loc></url>")
    ->Array.join("")
  write(
    "sitemap.xml",
    "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n" ++
    `<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${locations}</urlset>` ++ "\n",
  )
  writeData(En, posts)
  writeData(De, translations)
  await PlaygroundPage.build()
  Console.log(
    "Generated " ++ Int.toString(Array.length(routes) + 2) ++ " static pages in " ++ dist ++ "/.",
  )
}

let () = await prerender()

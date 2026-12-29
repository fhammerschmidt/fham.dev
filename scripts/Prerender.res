open BuildFs

let baseUrl = "https://fham.dev"
let siteTitle = "fham.dev"
let siteDescription = "Web- and mobile app developer. ReScript. React. React-Native."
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
type route = {path: array<string>, file: string, title: string, canonical: string}

let validSlug = RegExp.fromString("^[a-zA-Z0-9][a-zA-Z0-9._-]*$")
let validateSlug = slug =>
  if validSlug->RegExp.test(slug) {
    slug
  } else {
    panic("Invalid post slug: " ++ slug)
  }

let playgroundCard = (meta: Markdown.metadata) =>
  switch meta.playground {
  | None => None
  | Some(JSON.Object(fields)) => {
      let field = name =>
        fields
        ->Dict.get(name)
        ->Option.flatMap(JSON.Decode.string)
        ->Option.getOrThrow(~message="Missing playground field: " ++ name)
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
  | Some(_) => panic("Invalid playground front matter")
  }

let embed = (card: Content.playgroundCard) => {
  let path =
    card.player->String.slice(~start=baseUrl->String.length)->String.replaceAll("&", "&amp;")
  `<figure class="playground-example"><iframe title="Interactive ReScript example" src="${path}" width="480" height="480" loading="lazy" sandbox="allow-scripts allow-popups"></iframe><figcaption><a href="${path}" target="_blank" rel="noopener noreferrer">Open the example in its own tab</a></figcaption></figure>`
}

let loadPost = (directory, entry): post => {
  let name = entry->BuildFs.name
  let filename = Path.basename(name, ".md")->validateSlug
  let {attributes: meta, body} = Path.join(directory, name)->readFile->Markdown.parse
  let playground = playgroundCard(meta)
  let markup = Markdown.render(body)
  let renderedBody = switch playground {
  | Some(card) =>
    if markup->String.includes("<!--playground-->") {
      markup->String.replace("<!--playground-->", embed(card))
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
  let slug = switch meta.slug {
  | None | Some(JSON.Null) => filename
  | Some(String(slug)) => validateSlug(slug)
  | Some(value) => panic("Invalid post slug: " ++ JSON.stringify(value))
  }
  {
    slug,
    filename,
    title: meta.title->Option.flatMap(JSON.Decode.string)->Option.getOr("Untitled"),
    ?date,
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

let loadPosts = () => {
  let directory = "content/blog"
  let published =
    directory
    ->entries
    ->Array.filter(entry => entry->isFile && entry->name->String.endsWith(".md"))
    ->Array.map(entry => loadPost(directory, entry))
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

let urlFor = (post: post) => baseUrl ++ "/blog/" ++ post.slug ++ "/"

let feed = (posts: array<post>, direction) => {
  let self = baseUrl ++ "/api/blog/feeds/" ++ direction ++ "/feed.xml"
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
          urlFor(post),
        )}</link><guid isPermaLink="false">${xml(post.slug)}</guid>${pubDate}</item>`
    })
    ->Array.join("")
  "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" ++
  `<rss xmlns:atom="http://www.w3.org/2005/Atom" version="2.0"><channel><title>${xml(
      siteTitle,
    )}</title><description>${xml(
      siteDescription,
    )}</description><link>${baseUrl}</link><lastBuildDate>${lastBuildDate}</lastBuildDate><atom:link href="${self}" rel="self" type="application/rss+xml"/>${items}</channel></rss>` ++ "\n"
}

let makeRoutes = (posts: array<post>): array<route> =>
  [
    {
      path: [],
      file: "index.html",
      title: posts[0]->Option.mapOr(siteTitle, post => post.title ++ " - " ++ siteTitle),
      canonical: baseUrl ++ "/",
    },
    {path: ["about"], file: "about/index.html", title: siteTitle, canonical: baseUrl ++ "/about/"},
    {
      path: ["blog"],
      file: "blog/index.html",
      title: "Blog - " ++ siteTitle,
      canonical: baseUrl ++ "/blog/",
    },
    ...posts->Array.map(post => {
      path: ["blog", post.slug],
      file: "blog/" ++ post.slug ++ "/index.html",
      title: post.title ++ " - " ++ siteTitle,
      canonical: urlFor(post),
    }),
    {path: ["404.html"], file: "404.html", title: siteTitle, canonical: baseUrl ++ "/404.html"},
  ]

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

let writeData = (posts: array<post>) => {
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
    writeJson("api/blog/items/" ++ post.filename ++ ".json", item)
    if post.slug != post.filename {
      writeJson("api/blog/items/" ++ post.slug ++ ".json", item)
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
    let directory = "api/blog/pages/" ++ direction ++ "/"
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
    write("api/blog/feeds/" ++ direction ++ "/feed.xml", feed(sorted, direction))
  })
}

let prerender = async () => {
  let posts = loadPosts()
  remove(dist, {recursive: true, force: true})
  copy("static", dist, {recursive: true})
  let routes = makeRoutes(posts)
  let pagePosts = posts->Array.map(post => {
    let item: Content.post = {
      slug: post.slug,
      title: post.title,
      date: post.date,
      body: post.body,
      aiDisclosure: ?(post.meta.aiDisclosure->Option.flatMap(JSON.Decode.bool)),
      playground: ?post.playground,
    }
    item
  })
  let pages = routes->Array.map(route => (
    route.file,
    App.render({
      path: route.path,
      title: route.title,
      canonical: route.canonical,
      posts: pagePosts,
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
  writeData(posts)
  await PlaygroundPage.build()
  Console.log(
    "Generated " ++ Int.toString(Array.length(routes) + 2) ++ " static pages in " ++ dist ++ "/.",
  )
}

let () = await prerender()

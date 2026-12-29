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
type post = {
  ...postFields,
  body: string,
  summary: string,
  sourceRevision: string,
  playground?: Content.playgroundCard,
}
type item = {...postFields, body: string}
type listItem = {...postFields, summary: string}
type listing = {
  hasPreviousPage: bool,
  hasNextPage: bool,
  totalCount: int,
  items: array<listItem>,
}
type localized = {language: Language.t, posts: array<post>}

type route = {
  path: array<string>,
  language: Language.t,
  file: string,
  title: string,
  canonical: string,
  alternates: array<Language.alternate>,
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
    ~fr="Exemple ReScript interactif",
    ~ko="상호작용형 ReScript 예제",
    ~ja="インタラクティブな ReScript の例",
    ~ptBr="Exemplo interativo de ReScript",
  )
  let label = Language.text(
    language,
    ~en="Open the example in its own tab",
    ~de="Beispiel in einem eigenen Tab öffnen",
    ~fr="Ouvrir l’exemple dans un nouvel onglet",
    ~ko="새 탭에서 예제 열기",
    ~ja="別のタブで例を開く",
    ~ptBr="Abrir o exemplo em uma nova aba",
  )
  let path =
    card.player->String.slice(~start=baseUrl->String.length)->String.replaceAll("&", "&amp;")
  `<figure class="playground-example"><iframe title="${title}" src="${path}" width="480" height="480" loading="lazy" sandbox="allow-scripts allow-popups"></iframe><figcaption><a href="${path}" target="_blank" rel="noopener noreferrer">${label}</a></figcaption></figure>`
}

let loadPost = (~language: Language.t, ~originals: array<post>, directory, entry): post => {
  let name = entry->BuildFs.name
  let filename = Path.basename(name, ".md")->validateSlug
  let raw = Path.join(directory, name)->readFile
  let {attributes: meta, body} = Markdown.parse(raw)
  let sourceRevision = "sha256-" ++ Stylesheet.sha256(raw)
  let slug = switch meta.slug {
  | None | Some(JSON.Null) => filename
  | Some(String(slug)) => validateSlug(slug)
  | Some(value) => panic("Invalid post slug: " ++ JSON.stringify(value))
  }
  let original = switch language {
  | En => None
  | De | Fr | Ko | Ja | PtBr =>
    Some(
      originals
      ->Array.find(post => post.slug == slug)
      ->Option.getOrThrow(~message="Missing English original for " ++ slug),
    )
  }
  // This is a build-time warning, not a gate on publishing new English edits.
  switch (original, meta.sourceRevision->Option.flatMap(JSON.Decode.string)) {
  | (Some(original), Some(revision)) if revision !== original.sourceRevision =>
    Console.warn("Translation may be stale: " ++ Language.tag(language) ++ "/" ++ slug)
  | _ => ()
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
    sourceRevision,
    body: renderedBody,
    summary: body
    ->String.slice(~start=0, ~end=truncation == -1 ? 250 : truncation)
    ->Markdown.render,
  }
}

let dateTime = (post: post) =>
  post.date->Option.map(date => Date.fromString(date)->Date.getTime)->Option.getOr(0.)

let loadPosts = (~language, ~originals=[]) => {
  let directory = "content/blog" ++ Language.prefix(language)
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
  let lang = language == En ? "" : `<language>${Language.tag(language)}</language>`
  let home = language == En ? baseUrl : baseUrl ++ Language.href(language, "/")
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

let makeRoutes = (locale: localized, locales: array<localized>): array<route> => {
  let {language, posts} = locale
  let route = (~path, ~file, ~title, ~suffix, ~articleSlug=?, ~paired=true) => {
    let alternates: array<Language.alternate> = if paired {
      locales->Array.filterMap(locale => {
        let available = switch articleSlug {
        | None => true
        | Some(slug) => locale.posts->Array.some(post => post.slug == slug)
        }
        available
          ? Some({Language.language: locale.language, path: Language.href(locale.language, suffix)})
          : None
      })
    } else {
      []
    }
    {
      path,
      language,
      file: Language.filePrefix(language) ++ file,
      title,
      canonical: baseUrl ++ Language.href(language, suffix),
      alternates,
    }
  }
  let pages = [
    route(
      ~path=[],
      ~file="index.html",
      ~title=posts[0]->Option.mapOr(siteTitle, post => post.title ++ " - " ++ siteTitle),
      ~suffix="/",
    ),
    route(~path=["about"], ~file="about/index.html", ~title=siteTitle, ~suffix="/about/"),
    route(
      ~path=["blog"],
      ~file="blog/index.html",
      ~title=Language.blogLabel(language) ++ " - " ++ siteTitle,
      ~suffix="/blog/",
    ),
    ...posts->Array.map(post =>
      route(
        ~path=["blog", post.slug],
        ~file="blog/" ++ post.slug ++ "/index.html",
        ~title=post.title ++ " - " ++ siteTitle,
        ~suffix="/blog/" ++ post.slug ++ "/",
        ~articleSlug=post.slug,
      )
    ),
  ]
  language == En
    ? [
        ...pages,
        route(
          ~path=["404.html"],
          ~file="404.html",
          ~title=siteTitle,
          ~suffix="/404.html",
          ~paired=false,
        ),
      ]
    : pages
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
  let locales: array<localized> = Language.all->Array.map(language => {
    language,
    posts: language == En ? posts : loadPosts(~language, ~originals=posts),
  })
  remove(dist, {recursive: true, force: true})
  copy("static", dist, {recursive: true})
  let routes = locales->Array.flatMap(locale => makeRoutes(locale, locales))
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
  let pagePosts = locales->Array.map(locale => (locale.language, toPagePosts(locale.posts)))
  let pages = routes->Array.map(route => (
    route.file,
    App.render({
      path: route.path,
      language: route.language,
      alternates: route.alternates,
      title: route.title,
      canonical: route.canonical,
      posts: pagePosts
      ->Array.find(((language, _)) => language === route.language)
      ->Option.map(((_, posts)) => posts)
      ->Option.getOrThrow,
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
  locales->Array.forEach(locale => writeData(locale.language, locale.posts))
  await PlaygroundPage.build()
  Console.log(
    "Generated " ++ Int.toString(Array.length(routes) + 3) ++ " static pages in " ++ dist ++ "/.",
  )
}

let () = await prerender()

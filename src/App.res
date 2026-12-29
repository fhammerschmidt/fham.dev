Emotion.injectGlobal(`
:root {
  --primary-color: #e6484f;
  --bg-color-light: #ffffff;
  --text-color-light: #333333;
  --bg-color-dark: #121212;
  --text-color-dark: #f0f0f0;
}

* {
  box-sizing: inherit;
}

::selection {
  background-color: #cf4147;
  background-color: color-mix(in srgb, var(--primary-color) 90%, black);
  color: var(--bg-color-light);
}

html, body, #root {
  height: 100%;
  display: flex;
  flex-direction: column;
}

body {
  font-family: Menlo, HelveticaNowDisplay, "Helvetica Neue", Helvetica, Arial, sans-serif;
  margin: 0;
  padding: 0;
  color: var(--text-color-light);
  background-color: var(--bg-color-light);
  transition: background-color 0.3s ease, color 0.3s ease;
  color: var(--text-color-light);
  @media (prefers-color-scheme: dark) {
    background-color: var(--bg-color-dark);
    color: var(--text-color-dark);
  }
}

a > svg:hover {
  fill: var(--primary-color);
}

*, *::before, *::after { box-sizing: border-box; }
a:active, button:active {opacity: 0.5}
`)

Emotion.injectGlobal(`pre, .hljs {
  color: #adbac7;
  background: #22272e;
}

.hljs-doctag,
.hljs-keyword,
.hljs-meta .hljs-keyword,
.hljs-template-tag,
.hljs-template-variable,
.hljs-type,
.hljs-variable.language_ {
  /* prettylights-syntax-keyword */
  color: var(--primary-color);
}

.hljs-title,
.hljs-title.class_,
.hljs-title.class_.inherited__,
.hljs-title.function_ {
  /* prettylights-syntax-entity */
  color: #dcbdfb;
}

.hljs-attr,
.hljs-attribute,
.hljs-literal,
.hljs-meta,
.hljs-number,
.hljs-operator,
.hljs-variable,
.hljs-selector-attr,
.hljs-selector-class,
.hljs-selector-id {
  /* prettylights-syntax-constant */
  color: #6cb6ff;
}

.hljs-regexp,
.hljs-string,
.hljs-meta .hljs-string {
  /* prettylights-syntax-string */
  color: #96d0ff;
}

.hljs-built_in,
.hljs-symbol {
  /* prettylights-syntax-variable */
  color: #f69d50;
}

.hljs-comment,
.hljs-code,
.hljs-formula {
  /* prettylights-syntax-comment */
  color: #768390;
}

.hljs-name,
.hljs-quote,
.hljs-selector-tag,
.hljs-selector-pseudo, .hljs-constructor {
  /* prettylights-syntax-entity-tag */
  color: #8ddb8c;
}

.hljs-subst {
  /* prettylights-syntax-storage-modifier-import */
  color: #adbac7;
}

.hljs-section {
  /* prettylights-syntax-markup-heading */
  color: #316dca;
  font-weight: bold;
}

.hljs-bullet {
  /* prettylights-syntax-markup-list */
  color: #eac55f;
}

.hljs-emphasis {
  /* prettylights-syntax-markup-italic */
  color: #adbac7;
  font-style: italic;
}

.hljs-strong {
  /* prettylights-syntax-markup-bold */
  color: #adbac7;
  font-weight: bold;
}

.hljs-addition {
  /* prettylights-syntax-markup-inserted */
  color: #b4f1b4;
  background-color: #1b4721;
}

.hljs-deletion {
  /* prettylights-syntax-markup-deleted */
  color: #ffd8d3;
  background-color: #78191b;
}

.hljs-char.escape_,
.hljs-link,
.hljs-params,
.hljs-property,
.hljs-punctuation,
.hljs-tag {
  /* purposely ignored */
}`)

module Styles = {
  let wrapper = Emotion.css`
    flex: 1;
  `
}

type page = {
  path: array<string>,
  language: Language.t,
  alternates: array<Language.alternate>,
  title: string,
  canonical: string,
  posts: array<Content.post>,
}

let content = (page: page) =>
  switch page.path {
  | [] => <Home posts=page.posts language=page.language />
  | ["about"] => <About language=page.language />
  | ["blog"] => <BlogPostList posts=page.posts language=page.language />
  | ["blog", slug] =>
    switch page.posts->Array.find(post => post.slug == slug) {
    | Some(post) => <Post post language=page.language />
    | None => View.fragment([])
    }
  | _ => View.fragment([])
  }

// Xote escapes text nodes, including script data. Insert this constant, non-executable
// JSON rule into the generated head without HTML-escaping it.
let speculationRules = language => {
  let prefix = Language.prefix(language)
  `<script type="speculationrules">{"prefetch":[{"where":{"and":[{"href_matches":["${prefix}/","${prefix}/blog","${prefix}/blog/","${prefix}/about","${prefix}/about/","${prefix}/blog/:slug/"]},{"not":{"selector_matches":"a[download], a[href*='#'], a[target]:not([target='_self'])"}}]},"eagerness":"moderate"}]}</script>`
}

// Render each page body first so Emotion has collected its CSS before linking the stylesheet.
let render = page => {
  let body = SSR.renderToString(() =>
    <body>
      <div id="root">
        <div class=Styles.wrapper>
          <Header path=page.path language=page.language alternates=page.alternates />
          <div> {content(page)} </div>
        </div>
        <Footer language=page.language />
      </div>
    </body>
  )
  stylesheetHref => {
    let post = switch page.path {
    | ["blog", slug] => page.posts->Array.find(post => post.slug == slug)
    | _ => None
    }
    let playground = post->Option.flatMap(post => post.playground)
    let description = playground->Option.mapOr(
      post
      ->Option.flatMap(post => post.description)
      ->Option.getOr(Language.siteDescription(page.language)),
      card => card.description,
    )
    let head = SSR.renderToString(() =>
      <head>
        <title> {s(page.title)} </title>
        <meta attrs=[("charset", "UTF-8")] />
        <meta name="description" attrs=[("content", description)] />
        <meta
          name="viewport"
          attrs=[
            (
              "content",
              "width=device-width, initial-scale=1, shrink-to-fit=no, viewport-fit=cover",
            ),
          ]
        />
        {switch playground {
        | None =>
          switch page.language {
          | En => <meta name="twitter:card" attrs=[("content", "summary_large_image")] />
          | De | Fr | Ko | Ja | PtBr =>
            View.fragment([
              <meta name="twitter:card" attrs=[("content", "summary_large_image")] />,
              <meta attrs=[("property", "og:title"), ("content", page.title)] />,
              <meta attrs=[("property", "og:description"), ("content", description)] />,
              <meta attrs=[("property", "og:url"), ("content", page.canonical)] />,
            ])
          }
        | Some(card) =>
          View.fragment([
            <meta name="twitter:card" attrs=[("content", "player")] />,
            <meta name="twitter:site" attrs=[("content", "@fham_r")] />,
            <meta name="twitter:title" attrs=[("content", page.title)] />,
            <meta name="twitter:description" attrs=[("content", card.description)] />,
            <meta name="twitter:player" attrs=[("content", card.player)] />,
            <meta name="twitter:player:width" attrs=[("content", "480")] />,
            <meta name="twitter:player:height" attrs=[("content", "480")] />,
            <meta name="twitter:image" attrs=[("content", card.image)] />,
            <meta
              name="twitter:image:alt"
              attrs=[
                (
                  "content",
                  Language.text(
                    page.language,
                    ~en="The interactive ReScript example and its generated JavaScript",
                    ~de="Das interaktive ReScript-Beispiel und das daraus erzeugte JavaScript",
                    ~fr="L’exemple ReScript interactif et le JavaScript généré",
                    ~ko="상호작용형 ReScript 예제와 생성된 JavaScript",
                    ~ja="インタラクティブな ReScript の例と生成された JavaScript",
                    ~ptBr="O exemplo interativo de ReScript e o JavaScript gerado",
                  ),
                ),
              ]
            />,
            <meta attrs=[("property", "og:title"), ("content", page.title)] />,
            <meta attrs=[("property", "og:description"), ("content", card.description)] />,
            <meta attrs=[("property", "og:image"), ("content", card.image)] />,
            <meta attrs=[("property", "og:url"), ("content", page.canonical)] />,
            <meta attrs=[("property", "og:image:width"), ("content", "480")] />,
            <meta attrs=[("property", "og:image:height"), ("content", "480")] />,
          ])
        }}
        <meta attrs=[("property", "og:type"), ("content", "website")] />
        <link attrs=[("rel", "canonical")] href=page.canonical />
        {if page.alternates->Array.length > 1 {
          let links =
            page.alternates->Array.map(alternate =>
              <link
                attrs=[
                  ("rel", "alternate"),
                  ("hreflang", Language.tag(alternate.Language.language)),
                ]
                href={Language.siteUrl ++ alternate.path}
              />
            )
          let defaultLink = switch page.alternates->Array.find(alternate =>
            alternate.language === En
          ) {
          | Some(english) => [
              <link
                attrs=[("rel", "alternate"), ("hreflang", "x-default")]
                href={Language.siteUrl ++ english.path}
              />,
            ]
          | None => []
          }
          View.fragment([...links, ...defaultLink])
        } else {
          View.empty()
        }}
        {if page.language === En {
          View.empty()
        } else {
          <link
            attrs=[
              ("rel", "alternate"),
              ("type", "application/rss+xml"),
              ("title", "fham.dev – " ++ Language.nativeName(page.language)),
            ]
            href={Language.href(page.language, "/api/blog/feeds/desc/feed.xml")}
          />
        }}
        <link
          attrs=[("rel", "icon"), ("type", "image/svg+xml"), ("sizes", "any")] href="/favicon.svg"
        />
        <link attrs=[("rel", "stylesheet")] href=stylesheetHref />
      </head>
    )->String.replace("</head>", speculationRules(page.language) ++ "</head>")
    `<!DOCTYPE html><html lang="${Language.tag(page.language)}">${head}${body}</html>`
  }
}

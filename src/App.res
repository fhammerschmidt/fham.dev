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
  title: string,
  canonical: string,
  posts: array<Content.post>,
}

let content = (page: page) =>
  switch page.path {
  | [] => <Home posts=page.posts />
  | ["about"] => <About />
  | ["blog"] => <BlogPostList posts=page.posts />
  | ["blog", slug] =>
    switch page.posts->Array.find(post => post.slug == slug) {
    | Some(post) => <Post post />
    | None => View.fragment([])
    }
  | _ => View.fragment([])
  }

// Xote escapes text nodes, including script data. Insert this constant, non-executable
// JSON rule into the generated head without HTML-escaping it.
let speculationRules = `<script type="speculationrules">{"prefetch":[{"where":{"and":[{"href_matches":["/","/blog","/blog/","/about","/about/","/blog/:slug/"]},{"not":{"selector_matches":"a[download], a[href*='#'], a[target]:not([target='_self'])"}}]},"eagerness":"moderate"}]}</script>`

// Render each page body first so Emotion has collected its CSS before linking the stylesheet.
let render = page => {
  let body = SSR.renderToString(() =>
    <body>
      <div id="root">
        <div class=Styles.wrapper>
          <Header path=page.path />
          <div> {content(page)} </div>
        </div>
        <Footer />
      </div>
    </body>
  )
  stylesheetHref => {
    let playground = switch page.path {
    | ["blog", slug] =>
      page.posts->Array.find(post => post.slug == slug)->Option.flatMap(post => post.playground)
    | _ => None
    }
    let head = SSR.renderToString(() =>
      <head>
        <title> {s(page.title)} </title>
        <meta attrs=[("charset", "UTF-8")] />
        <meta
          name="description"
          attrs=[
            (
              "content",
              playground->Option.mapOr(
                "Web- and mobile app developer. ReScript. React. React-Native.",
                card => card.description,
              ),
            ),
          ]
        />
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
        | None => <meta name="twitter:card" attrs=[("content", "summary_large_image")] />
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
              attrs=[("content", "The interactive ReScript example and its generated JavaScript")]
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
        <link
          attrs=[("rel", "icon"), ("type", "image/svg+xml"), ("sizes", "any")] href="/favicon.svg"
        />
        <link attrs=[("rel", "stylesheet")] href=stylesheetHref />
      </head>
    )->String.replace("</head>", speculationRules ++ "</head>")
    `<!DOCTYPE html><html lang="en">${head}${body}</html>`
  }
}

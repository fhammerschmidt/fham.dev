module Styles = {
  open Emotion

  let container = css`
    width: 100%;
    max-width: 860px;
    margin: 0 auto;
    padding: 48px 30px 64px;
    @media (max-width: 640px) {
      padding: 24px 24px 48px;
    }
  `
  let hero = css`
    position: relative;
    padding-bottom: 42px;
    border-bottom: 1px solid rgba(128, 128, 128, 0.3);
    @media (max-width: 640px) {
      padding-bottom: 32px;
    }
  `
  let greeting = css`
    font: 600 0.9rem ui-monospace, Menlo, Consolas, monospace;
    color: var(--primary-color);
    margin: 0 0 12px;
  `
  let name = css`
    margin: 0;
    font-size: clamp(2rem, 4vw, 3rem);
    line-height: 1.15;
    letter-spacing: -0.035em;
    overflow-wrap: anywhere;
  `
  let intro = css`
    margin: 20px 0 24px;
    max-width: 32em;
    font-size: 1.15rem;
    line-height: 1.65;
  `
  let link = css`
    color: var(--primary-color);
    font-weight: bold;
    text-decoration: none;
    &:hover, &:focus-visible {
      text-decoration: underline;
      text-underline-offset: 0.15em;
    }
  `
  let heroText = css`
    position: relative;
  `
  let watermark = css`
    position: absolute;
    top: 50%;
    right: 0;
    transform: translateY(-50%);
    width: clamp(150px, 30vw, 260px);
    height: auto;
    color: var(--primary-color);
    opacity: 0.06;
    pointer-events: none;
    @media (max-width: 640px) {
      top: 0;
      transform: none;
      opacity: 0.045;
    }
  `
  let recentHeading = css`
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    gap: 12px;
    margin: 32px 0 12px;
    & h2 {
      margin: 0;
      font-size: 1.2rem;
    }
  `
  let entry = css`
    display: grid;
    grid-template-columns: minmax(0, 1fr) auto;
    gap: 6px 16px;
    padding: 18px 0;
    border-bottom: 1px solid rgba(128, 128, 128, 0.22);
    color: inherit;
    text-decoration: none;
    &:hover h3, &:focus-visible h3 {
      color: var(--primary-color);
      text-decoration: underline;
      text-underline-offset: 0.15em;
    }
    & h3 {
      font-size: 1.1rem;
      line-height: 1.4;
      margin: 0;
      overflow-wrap: anywhere;
    }
    & p {
      grid-column: 1 / -1;
      margin: 0;
      line-height: 1.5;
      opacity: 0.78;
    }
    @media (max-width: 520px) {
      grid-template-columns: 1fr;
      & time { grid-row: 1; }
    }
  `
  let date = css`
    font-family: ui-monospace, Menlo, Consolas, monospace;
    font-size: 0.8rem;
    line-height: 1.7;
    opacity: 0.65;
    white-space: nowrap;
  `
}

let rec plainText = (node: Content.htmlNode) =>
  if node.nodeName == "#text" {
    node.value->Option.getOr("")
  } else {
    node.childNodes->Option.getOr([])->Array.map(plainText)->Array.join("")
  }

let excerpt = (post: Content.post) => {
  let paragraphs =
    (post.body->Content.parseFragment).childNodes
    ->Array.filterMap(node => node.tagName == Some("p") ? Some(plainText(node)->String.trim) : None)
    ->Array.filter(paragraph => paragraph != "")
  paragraphs
  ->Array.find(paragraph => paragraph->String.length >= 45)
  ->Option.orElse(paragraphs[0])
  ->Option.map(paragraph => {
    let firstSentence = paragraph->String.indexOf(". ")
    let sentence =
      firstSentence == -1 ? paragraph : paragraph->String.slice(~start=0, ~end=firstSentence + 1)
    if sentence->String.length <= 135 {
      sentence
    } else {
      let prefix = sentence->String.slice(~start=0, ~end=135)
      let end = prefix->String.lastIndexOf(" ")
      (end == -1 ? prefix : prefix->String.slice(~start=0, ~end)) ++ "…"
    }
  })
}

@jsx.component
let make = (~posts: array<Content.post>) =>
  <main class=Styles.container>
    <section class=Styles.hero>
      <PipeMark class=Styles.watermark />
      <div class=Styles.heroText>
        <p class=Styles.greeting> {"Servus!"->s} </p>
        <h2 class=Styles.name> {"Florian Hammerschmidt"->s} </h2>
        <p class=Styles.intro>
          {"Senior software engineer in Vienna, Austria. I build reliable web and mobile applications and contribute to "->s}
          <a class=Styles.link href="https://rescript-lang.org/"> {"ReScript"->s} </a>
          {"."->s}
        </p>
        <a class=Styles.link href="/about/"> {"About me →"->s} </a>
      </div>
    </section>
    <section>
      <div class=Styles.recentHeading>
        <h2> {"Recent posts"->s} </h2>
        <a class=Styles.link href="/blog/"> {"All posts →"->s} </a>
      </div>
      {posts
      ->Array.slice(~start=0, ~end=2)
      ->Array.map(post =>
        <a class=Styles.entry href={`/blog/${post.slug}/`}>
          <h3> {post.title->s} </h3>
          {post.date->Option.mapOr(View.fragment([]), date =>
            <time class=Styles.date> {date->getFormattedDateString->s} </time>
          )}
          {excerpt(post)->Option.mapOr(View.fragment([]), summary => <p> {summary->s} </p>)}
        </a>
      )
      ->View.fragment}
    </section>
  </main>

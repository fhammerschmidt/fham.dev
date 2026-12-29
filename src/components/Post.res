module Styles = {
  open Emotion

  let container = css`
    margin: 20px auto;
    padding: 0 10px;
    width: 100%;
    min-width: 0;
    flex-grow: 1;
  `
  let title = css`
    margin: 0;
    font-size: 48;
    margin-top: 50;
    margin-bottom: 10;
    line-height: 1.15;
  `
  let date = css`
    font-size: 14;
    opacity: 0.5;
    margin-bottom: 50;
  `
  let body = css`
    margin-top: 40px;
    font-size: 20;
    line-height: 1.5;
    a {
      color: var(--primary-color);;
    }
    img {
      max-width: 100%;
      height: auto;
    }
    pre {
      padding: 10px 20px;
      overflow-x: auto;
      webkit-overflow-scrolling: touch;
      font-size: 16;
      border-radius: 8;
    }
    @media (min-width: 860px) {
      & > pre {
        width: max-content;
        min-width: 100%;
        /* From the prose left edge to the viewport right gutter. */
        max-width: min(1100px, calc(50vw + 50% - 20px));
      }
    }
    code {
      font-family: SFMono-Regular, Consolas, Liberation Mono, Menlo, Courier, monospace;
      font-size: 0.85em;
      line-height: 1.0;
    }
    .playground-example {
      margin: 24px auto;
      max-width: 480px;
      iframe {
        display: block;
        width: 100%;
        height: 480px;
        border: 1px solid color-mix(in srgb, currentColor 20%, transparent);
        border-radius: 8px;
        box-sizing: border-box;
      }
      figcaption {
        margin-top: 8px;
        font-size: 14px;
        text-align: center;
      }
    }
    table {width: 100%; text-align: center}
    table thead th {
      background-color: #000;
      color: #FFF;
      padding: 10px 0;
    }
    blockquote {
      opacity: 0.6;
      border-left: 4px solid;
      margin: 0;
      padding: 0 20px;
    }
    hr {
      border-color: rgba(0, 0, 0, 0.1);
    }
  `
}

@jsx.component
let make = (~post: Content.post, ~language: Language.t) =>
  <Section wide=true>
    <div class=Styles.container>
      <h1 class=Styles.title> {post.title->s} </h1>
      <div class=Styles.date>
        {post.date->Option.mapOr(View.fragment([]), str => Language.date(language, str)->s)}
      </div>
      {if post.aiDisclosure->Option.getOr(false) || post.aiTranslation->Option.getOr(false) {
        <article class=Styles.body>
          {Content.render(post.body)}
          <AiDisclosure
            language
            drafted={post.aiDisclosure->Option.getOr(false)}
            translated={post.aiTranslation->Option.getOr(false)}
          />
        </article>
      } else {
        <article class=Styles.body> {Content.render(post.body)} </article>
      }}
    </div>
    <p>
      <a class=CommonStyles.inlineLink href={Language.href(language, "/blog")}>
        {s(
          Language.text(
            language,
            ~en="More articles",
            ~de="Weitere Beiträge",
            ~fr="Autres articles",
            ~ko="다른 글 보기",
            ~ja="ほかの記事",
            ~ptBr="Mais artigos",
          ),
        )}
      </a>
    </p>
  </Section>

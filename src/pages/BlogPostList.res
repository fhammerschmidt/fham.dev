module Styles = {
  open Emotion

  let date = css`
    font-size: 18;
    opacity: 0.5;
  `
  let title = css`
    font-weight: bold;
    font-size: 1em;
    margin: 0;
    line-height: 1.2;
  `
  let bigTitle = css`
    margin: 20px 10px;
    font-size: 4rem;
    font-weight: bold;
    @media (max-width: 450px): {
      font-size: 2rem;
    }
  `
}

let class = Emotion.css`
  width: max-content;
  max-width: 100%;
  min-width: 0;
  text-align: left;
  overflow-wrap: anywhere;
`

@jsx.component
let make = (~posts: array<Content.post>) =>
  <Section>
    <h2 class=Styles.bigTitle> {"Blog"->s} </h2>
    <div class>
      {posts
      ->Array.map(item =>
        <a class=CommonStyles.link href={"/blog/" ++ item.slug ++ "/"}>
          <div class=Styles.date>
            {item.date->Option.mapOr(View.fragment([]), str => str->getFormattedDateString->s)}
          </div>
          <h3 class=Styles.title>
            <span> {item.title->s} </span>
          </h3>
        </a>
      )
      ->View.fragment}
    </div>
  </Section>

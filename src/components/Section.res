module Styles = {
  open Emotion

  let container = css`
    padding: 0 20px 2vh;
    max-width: 640px;
    margin: 20px auto;
    display: flex;
    flex: 1;
    flex-direction: column;
    align-items: center;
    justify-content: center;
  `

  // Leave room for the section and post container padding around 800px of prose.
  let wide = css`
    max-width: 860px;
  `
}

@jsx.component
let make = (~children, ~wide=false) => {
  let class = wide ? Emotion.cx(Styles.container, Styles.wide) : Styles.container
  <section class> {children} </section>
}

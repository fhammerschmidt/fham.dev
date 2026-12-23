module Styles = {
  open Emotion

  let container = css`
    display: flex;
    flex-direction: row;
    align-items: center;
    flex-grow: 1;
    justify-content: space-between;
    color: inherit;
    padding: 20px;
    @media (max-width: 600px): {
      flex-direction: column;
      justify-content: center;
    },
  `
  let nav = css`
    display: flex;
    flex-direction: row;
    align-items: center;
  `
  let shoot = keyframes`
    0% { transform: translateX(0); }
    35% { transform: translateX(-3px); animation-timing-function: ease-in; }
    58% { transform: translateX(5px); animation-timing-function: ease-out; }
    82%, 100% { transform: translateX(0); }
  `
  let branding = css`
    display: flex;
    flex-direction: row;
    align-items: center;
    flex-grow: 1;
    text-decoration: none;
    color: inherit;
    @media (min-width: 700px) and (hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference) {
      &:hover [data-pipe-arrow], &:focus-visible [data-pipe-arrow] {
        animation: ${shoot} 760ms ease-out both;
      }
    }
    @media (max-width: 600px): {
      flex-grow: 0;
      flex-direction: column;
      text-align: center;
      margin-bottom: 10px;
    },
  `
  let mark = css`
    width: 24px;
    overflow: visible;
    height: 24px;
    flex-shrink: 0;
    margin-right: 4px;
    color: var(--primary-color);
  `
  let title = css`
    margin: 0;
    display: flex;
    flex-direction: column;
    font-weight: bold;
    font-size: 1rem;
    line-height: 1.2;
    color: var(--primary-color);
  `
  let activeLink = css`
    color: var(--primary-color);
    text-shadow: 0 0 5px #ff6b73;
  `
  let link = css`
    font-size: 1.25rem;
    font-weight: 700;
    padding: 10px 20px;
    text-decoration: none;
    color: inherit;
    :hover {${activeLink}}
  `
  let slash = css`         
    font-size: 2rem;
    user-select: none;
  `
}

@jsx.component
let make = (~path: array<string>) => {
  let linkClass = name =>
    path[0] == Some(name) ? Emotion.cx(Styles.link, Styles.activeLink) : Styles.link
  <header class=Styles.container>
    <a href="/" class=Styles.branding>
      <Spacer height="10px" width="0" />
      <PipeMark class=Styles.mark />
      <h1 class=Styles.title> {"fham.dev"->s} </h1>
    </a>
    <Spacer height="20px" width="0" />
    <nav class=Styles.nav>
      <a href="/blog" class={linkClass("blog")}> {"Blog"->s} </a>
      <div class=Styles.slash> {s("/")} </div>
      <a href="/about" class={linkClass("about")}> {"About"->s} </a>
    </nav>
  </header>
}

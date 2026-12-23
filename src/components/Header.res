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
  let drawShaft = keyframes`
    0%, 8% { transform: translateX(1.5px) scaleX(1); animation-timing-function: cubic-bezier(0.25, 0.6, 0.35, 1); }
    28% { transform: translateX(1.5px) scaleX(0.68); animation-timing-function: ease-in-out; }
    34% { transform: translateX(1.5px) scaleX(0.62); animation-timing-function: cubic-bezier(0.7, 0, 0.95, 0.4); }
    46%, 49% { transform: translateX(1.5px) scaleX(1.55); animation-timing-function: cubic-bezier(0.2, 0.65, 0.4, 1); }
    60% { transform: translateX(1.5px) scaleX(0.93); animation-timing-function: ease-out; }
    73% { transform: translateX(1.5px) scaleX(1.13); animation-timing-function: ease-out; }
    85%, 100% { transform: translateX(1.5px) scaleX(1); }
  `
  let releaseHead = keyframes`
    0%, 8% { transform: translateX(1.5px); animation-timing-function: cubic-bezier(0.25, 0.6, 0.35, 1); }
    28% { transform: translateX(-1.7px); animation-timing-function: ease-in-out; }
    34% { transform: translateX(-2.3px); animation-timing-function: cubic-bezier(0.7, 0, 0.95, 0.4); }
    46%, 49% { transform: translateX(7px); animation-timing-function: cubic-bezier(0.2, 0.65, 0.4, 1); }
    60% { transform: translateX(0.8px); animation-timing-function: ease-out; }
    73% { transform: translateX(2.8px); animation-timing-function: ease-out; }
    85%, 100% { transform: translateX(1.5px); }
  `
  let branding = css`
    display: flex;
    flex-direction: row;
    align-items: center;
    flex-grow: 1;
    text-decoration: none;
    color: inherit;
    @media (min-width: 700px) and (hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference) {
      &:focus-visible [data-pipe-shaft] {
        animation: ${drawShaft} 1150ms linear both;
      }
      &:focus-visible [data-pipe-head] {
        animation: ${releaseHead} 1150ms linear both;
      }
    }
    @media (max-width: 600px): {
      flex-grow: 0;
      flex-direction: column;
      text-align: center;
      margin-bottom: 10px;
    },
  `
  let wordmark = css`
    display: flex;
    align-items: center;
    @media (min-width: 700px) and (hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference) {
      &:hover [data-pipe-shaft] {
        animation: ${drawShaft} 1150ms linear infinite;
      }
      &:hover [data-pipe-head] {
        animation: ${releaseHead} 1150ms linear infinite;
      }
    }
  `
  let mark = css`
    width: 24px;
    overflow: visible;
    height: 24px;
    /* The f ends at y=25 in a 32-unit viewBox, leaving 5.25px below its baseline. */
    vertical-align: -5.25px;
    margin-right: 4px;
    color: var(--primary-color);
    & [data-pipe-shaft], & [data-pipe-head] {
      transform-box: fill-box;
      transform-origin: left center;
      transform: translateX(1.5px);
    }
  `
  let title = css`
    margin: 0;
    white-space: nowrap;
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
      <div class=Styles.wordmark>
        <h1 class=Styles.title>
          <PipeMark class=Styles.mark />
          {"fham.dev"->s}
        </h1>
      </div>
    </a>
    <Spacer height="20px" width="0" />
    <nav class=Styles.nav>
      <a href="/blog" class={linkClass("blog")}> {"Blog"->s} </a>
      <div class=Styles.slash> {s("/")} </div>
      <a href="/about" class={linkClass("about")}> {"About"->s} </a>
    </nav>
  </header>
}

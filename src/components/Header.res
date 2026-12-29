module Styles = {
  open Emotion

  let container = css`
    display: flex;
    flex-direction: row;
    align-items: center;
    flex-grow: 1;
    justify-content: space-between;
    flex-wrap: wrap;
    column-gap: 12px;
    color: inherit;
    padding: 20px;
    @media (max-width: 600px) {
      justify-content: center;
      row-gap: 6px;
    }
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
    @media (max-width: 600px) {
      flex: 0 0 100%;
      justify-content: center;
      text-align: center;
    }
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
  let languages = css`
    display: flex;
    gap: 6px;
    flex-wrap: wrap;
    align-items: center;
    justify-content: center;
    font-size: 0.9rem;
    a { color: var(--primary-color); text-underline-offset: 3px; }
  `
  let slash = css`         
    font-size: 2rem;
    user-select: none;
  `
}

@jsx.component
let make = (
  ~path: array<string>,
  ~language: Language.t,
  ~alternates: array<Language.alternate>,
) => {
  let linkClass = name =>
    path[0] == Some(name) ? Emotion.cx(Styles.link, Styles.activeLink) : Styles.link
  <header class=Styles.container>
    <a href={Language.href(language, "/")} class=Styles.branding>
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
      <a href={Language.href(language, "/blog")} class={linkClass("blog")}>
        {s(Language.blogLabel(language))}
      </a>
      <div class=Styles.slash> {s("/")} </div>
      <a href={Language.href(language, "/about")} class={linkClass("about")}>
        {s(
          Language.text(
            language,
            ~en="About",
            ~de="Über mich",
            ~fr="À propos",
            ~ko="소개",
            ~ja="プロフィール",
            ~ptBr="Sobre mim",
          ),
        )}
      </a>
    </nav>
    {if alternates->Array.length > 1 {
      let label = Language.text(
        language,
        ~en="Language",
        ~de="Sprache",
        ~fr="Langue",
        ~ko="언어",
        ~ja="言語",
        ~ptBr="Idioma",
      )
      <nav class=Styles.languages ariaLabel=label>
        {View.fragment(
          alternates->Array.mapWithIndex((alternate, index) => {
            let locale = alternate.Language.language
            let name = Language.nativeName(locale)
            let code = Language.code(locale)
            let tag = Language.tag(locale)
            let item = if locale === language {
              <span ariaLabel=name title=name attrs=[("lang", tag), ("aria-current", "page")]>
                {s(code)}
              </span>
            } else {
              <a
                href=alternate.path
                ariaLabel=name
                title=name
                attrs=[("lang", tag), ("hreflang", tag)]
              >
                {s(code)}
              </a>
            }
            index === 0 ? item : View.fragment([<span ariaHidden=true> {s("|")} </span>, item])
          }),
        )}
      </nav>
    } else {
      View.empty()
    }}
  </header>
}

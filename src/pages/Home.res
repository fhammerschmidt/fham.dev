let class = Emotion.css`
  position: relative;
  isolation: isolate;
`

let watermark = Emotion.css`
  position: absolute;
  z-index: -1;
  top: 24px;
  right: calc(50% - 50vw + 24px);
  width: min(220px, calc((100vw - 860px) / 2 - 48px));
  height: auto;
  color: var(--primary-color);
  opacity: 0.18;
  pointer-events: none;
  @media (max-width: 1179px) {
    display: none;
  }
`

@jsx.component
let make = (~posts: array<Content.post>, ~language: Language.t) =>
  <div class>
    <PipeMark class=watermark />
    {switch posts[0] {
    | Some(post) => <Post post language />
    | None => View.fragment([])
    }}
  </div>

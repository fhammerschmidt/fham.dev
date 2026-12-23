let class = Emotion.css`
  position: relative;
  isolation: isolate;
`

let watermark = Emotion.css`
  position: absolute;
  z-index: -1;
  top: 16px;
  right: max(24px, calc((100% - 800px) / 2));
  width: clamp(120px, 30vw, 320px);
  height: auto;
  color: var(--primary-color);
  opacity: 0.045;
  pointer-events: none;
  @media (max-width: 640px) {
    right: 24px;
    width: 120px;
    opacity: 0.025;
  }
`

@jsx.component
let make = (~posts: array<Content.post>) =>
  <div class>
    <PipeMark class=watermark />
    {switch posts[0] {
    | Some(post) => <Post post />
    | None => View.fragment([])
    }}
  </div>

let class = Emotion.css`
  display: flex;
  flex-direction: column;
  justify-content: center;
  align-items: center;
  flex-grow: 1;
`

@jsx.component
let make = (~children) => <div class> {children} </div>

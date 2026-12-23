@jsx.component
let make = (~width="10px", ~height="10px", ()) => {
  let class = Emotion.css`
    width: ${width}; 
    height: ${height}; 
    flexShrink: 0;
  `

  <div class />
}

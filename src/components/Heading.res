let className = Emotion.css`
    margin: 20px 0;
    fontSize: 2.625rem;
    fontWeight: bold;
    textAlign: center;
    @media (max-width: 450px): {
      fontSize: 2rem;
    }
  `

@jsx.component
let make = (~text, ~level=2, ()) =>
  <div class=className role="heading" attrs=[("aria-level", Int.toString(level))]> {text->s} </div>

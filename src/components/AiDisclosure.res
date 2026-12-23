let class = Emotion.css`
  margin-top: 2rem;
  padding: 12px 16px;
  border: 1px solid rgba(0, 0, 0, 0.12);
  border-radius: 6px;
  background-color: rgba(0, 0, 0, 0.035);
  font-size: 15px;
  line-height: 1.5;
  @media (prefers-color-scheme: dark) {
    border-color: rgba(255, 255, 255, 0.14);
    background-color: rgba(255, 255, 255, 0.045);
  }
`

@jsx.component
let make = () =>
  <aside class ariaLabel="AI disclosure">
    <strong> {"AI disclosure:"->s} </strong>
    {" this post was drafted by an agent, and reviewed by me."->s}
  </aside>

open Emotion

let link = css`
  padding: 10px 0;
  font-size: 24;
  color: inherit;
  text-decoration: none;
  display: flex;
  flex-direction: column;
  &:hover h3 span, &:focus-visible h3 span {
    color: var(--primary-color);
    text-decoration: underline;
    text-underline-offset: 0.15em;
  }
`

let inlineLink = css`
  font-weight: bold;
  color: var(--primary-color);
`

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
let make = (~language: Language.t, ~drafted: bool, ~translated: bool) => {
  let label = Language.text(language, ~en="AI disclosure", ~de="KI-Hinweis")
  let message = switch (language, drafted, translated) {
  | (En, true, _) => " this post was drafted by an agent, and reviewed by me."
  | (En, false, _) => " this translation was created with AI assistance, and reviewed by me."
  | (
      De,
      true,
      true,
    ) => " Dieser Beitrag wurde von einem KI-Agenten entworfen, mit KI-Unterstützung ins Deutsche übersetzt und von mir überprüft."
  | (
      De,
      true,
      false,
    ) => " Dieser Beitrag wurde von einem KI-Agenten entworfen und von mir überprüft."
  | (
      De,
      false,
      _,
    ) => " Die deutsche Übersetzung dieses Beitrags wurde mit KI-Unterstützung erstellt und von mir überprüft."
  }
  <aside class ariaLabel=label>
    <strong> {s(label ++ ":")} </strong>
    {s(message)}
  </aside>
}

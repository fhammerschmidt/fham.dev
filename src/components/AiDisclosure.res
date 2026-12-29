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
  let label = Language.text(
    language,
    ~en="AI disclosure",
    ~de="KI-Hinweis",
    ~fr="Mention relative à l’IA",
    ~ko="AI 사용 안내",
    ~ja="AI 利用について",
    ~ptBr="Aviso sobre uso de IA",
  )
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
  | (Fr | Ko | Ja | PtBr, drafted, translated) => {
      let original = drafted
        ? Language.text(
            language,
            ~en="",
            ~de="",
            ~fr=" Le texte original a été rédigé par un agent d’IA et relu par mes soins.",
            ~ko=" 원문은 AI 에이전트가 초안을 작성했고 제가 검토했습니다.",
            ~ja=" 原文は AI エージェントが下書きを作成し、私が確認しました。",
            ~ptBr=" O texto original foi redigido por um agente de IA e revisado por mim.",
          )
        : ""
      let translation = translated
        ? Language.text(
            language,
            ~en="",
            ~de="",
            ~fr=" Cette traduction a été réalisée à l’aide de l’IA et peut contenir des erreurs. Le texte anglais fait foi.",
            ~ko=" 이 번역은 AI의 도움으로 작성되었으며 오류가 있을 수 있습니다. 영어 원문이 기준입니다.",
            ~ja=" この翻訳は AI の支援で作成されており、誤りが含まれる可能性があります。英語の原文が正式な内容です。",
            ~ptBr=" Esta tradução foi produzida com auxílio de IA e pode conter erros. O texto original em inglês é a referência.",
          )
        : ""
      original ++ translation
    }
  }
  <aside class ariaLabel=label>
    <strong> {s(label ++ ":")} </strong>
    {s(message)}
  </aside>
}

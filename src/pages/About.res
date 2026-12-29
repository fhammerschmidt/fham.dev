module Styles = {
  open Emotion

  let container = css`
    display: flex;
    flex-direction: column;
    align-items: center;
    flex-grow: 1;
    padding: 0 12px;
  `
  let imageContainer = css`
    padding-top: 20px;
    width: 30%;
    border-radius: 50;
    max-width: 150px;
    @media (max-width: 500px): {
      margin-top: 0;
      margin-left: 10px;
      border-radius: 30;
    },
  `
  let imageContents = css`
    padding-bottom: 100%;
    position: relative;
    overflow: hidden;
  `
  let image = css`
    position: absolute;
    top: 0;
    left: 0;
    width: 100%;
    height: 100%;
    object-fit: contain;
    object-position: 50% 50%;
    transform: translateZ(0);
    border-radius: 50%;
    @media (max-width: 500px): {
      margin-top: 0;
      border-radius: 20;
    },
  `
  let text = css`
    font-size: 1.25rem;
    line-height: 1.5;
  `
  let firstParagraph = css`
    margin-top: 0;
  `
}

@jsx.component
let make = (~language: Language.t) => {
  <Section>
    <div class=Styles.imageContainer>
      <div class=Styles.imageContents>
        <img class=Styles.image alt="Florian Hammerschmidt" src="/images/avatar.webp" />
      </div>
    </div>
    <Spacer height="40px" />
    <div class=Styles.text>
      <p class=Styles.firstParagraph>
        <strong> {`Servus!`->s} </strong>
      </p>
      <p class=Styles.firstParagraph>
        {s(
          Language.text(
            language,
            ~en="My name is Florian and I am from Vienna, Austria.",
            ~de="Ich heiße Florian und komme aus Wien.",
          ),
        )}
      </p>
      <p class=Styles.firstParagraph>
        {s(
          Language.text(
            language,
            ~en="I am a Senior Software Engineer at ",
            ~de="Ich arbeite als Senior Software Engineer bei ",
          ),
        )}
        <a class=CommonStyles.inlineLink href="https://cca.io" target="__blank"> {"cca.io"->s} </a>
        {s(
          Language.text(
            language,
            ~en=", where we build web and mobile apps for public safety and public transport companies. In these domains it is very important to have reliable and robust software, which is why we build our software with statically and soundly typed programming languages like ReScript.",
            ~de=". Wir entwickeln Web- und mobile Anwendungen für die öffentliche Sicherheit und den öffentlichen Verkehr. Zuverlässige Software ist gerade in diesen Bereichen besonders wichtig. Deshalb setzen wir auf Programmiersprachen wie ReScript, deren Typsystem bereits vor der Ausführung viele mögliche Fehler ausschließt.",
          ),
        )}
        <Spacer />
        {s(
          Language.text(
            language,
            ~en="If you are interested in the ReScript programming language, please check out my ",
            ~de="Wenn dich die Programmiersprache ReScript interessiert, schau gerne in meinen ",
          ),
        )}
        <a class=CommonStyles.inlineLink href={Language.href(language, "/blog")}>
          {s(Language.text(language, ~en="blog", ~de="Blog"))}
        </a>
        {"."->s}
      </p>
    </div>
  </Section>
}

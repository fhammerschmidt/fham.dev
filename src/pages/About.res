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
            ~fr="Je m’appelle Florian et je viens de Vienne, en Autriche.",
            ~ko="저는 플로리안이고 오스트리아 빈 출신입니다.",
            ~ja="フロリアンです。オーストリアのウィーン出身です。",
            ~ptBr="Meu nome é Florian e sou de Viena, na Áustria.",
          ),
        )}
      </p>
      <p class=Styles.firstParagraph>
        {s(
          Language.text(
            language,
            ~en="I am a Senior Software Engineer at ",
            ~de="Ich arbeite als Senior Software Engineer bei ",
            ~fr="Je suis ingénieur logiciel senior chez ",
            ~ko="",
            ~ja="",
            ~ptBr="Trabalho como engenheiro de software sênior na ",
          ),
        )}
        <a class=CommonStyles.inlineLink href="https://cca.io" target="__blank"> {"cca.io"->s} </a>
        {s(
          Language.text(
            language,
            ~en=", where we build web and mobile apps for public safety and public transport companies. In these domains it is very important to have reliable and robust software, which is why we build our software with statically and soundly typed programming languages like ReScript.",
            ~de=". Wir entwickeln Web- und mobile Anwendungen für die öffentliche Sicherheit und den öffentlichen Verkehr. Zuverlässige Software ist gerade in diesen Bereichen besonders wichtig. Deshalb setzen wir auf Programmiersprachen wie ReScript, deren Typsystem bereits vor der Ausführung viele mögliche Fehler ausschließt.",
            ~fr=", où nous développons des applications web et mobiles pour les services de sécurité publique et les entreprises de transport public. Dans ces domaines, la fiabilité et la robustesse sont essentielles. C’est pourquoi nous utilisons des langages à typage statique et sûr comme ReScript.",
            ~ko="에서 시니어 소프트웨어 엔지니어로 일하고 있습니다. 공공 안전과 대중교통 분야의 기업을 위한 웹 및 모바일 앱을 개발합니다. 이런 분야에서는 소프트웨어의 신뢰성과 안정성이 매우 중요하기 때문에 ReScript처럼 안전한 정적 타입 시스템을 갖춘 프로그래밍 언어를 사용합니다.",
            ~ja="でシニアソフトウェアエンジニアとして働いています。公共安全や公共交通の分野の企業向けに、ウェブアプリとモバイルアプリを開発しています。これらの分野では、信頼性と堅牢性が特に重要なため、ReScript のような健全な静的型システムを持つプログラミング言語を採用しています。",
            ~ptBr=", onde desenvolvemos aplicativos web e móveis para empresas dos setores de segurança pública e transporte público. Nessas áreas, a confiabilidade e a robustez do software são essenciais. Por isso, usamos linguagens com tipagem estática e segura, como ReScript.",
          ),
        )}
        <Spacer />
        {s(
          Language.text(
            language,
            ~en="If you are interested in the ReScript programming language, please check out my ",
            ~de="Wenn dich die Programmiersprache ReScript interessiert, schau gerne in meinen ",
            ~fr="Si le langage ReScript vous intéresse, je vous invite à lire mon ",
            ~ko="ReScript에 관심이 있다면 제 ",
            ~ja="ReScript に興味があれば、私の",
            ~ptBr="Se você se interessa pela linguagem ReScript, confira meu ",
          ),
        )}
        <a class=CommonStyles.inlineLink href={Language.href(language, "/blog")}>
          {s(
            Language.text(
              language,
              ~en="blog",
              ~de="Blog",
              ~fr="blog",
              ~ko="블로그",
              ~ja="ブログ",
              ~ptBr="blog",
            ),
          )}
        </a>
        {s(
          Language.text(
            language,
            ~en=".",
            ~de=".",
            ~fr=".",
            ~ko="를 읽어 보세요.",
            ~ja="もぜひご覧ください。",
            ~ptBr=".",
          ),
        )}
      </p>
    </div>
  </Section>
}

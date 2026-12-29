type t = En | De | Fr | Ko | Ja | PtBr

type alternate = {language: t, path: string}

let all = [En, De, Fr, Ko, Ja, PtBr]
let siteUrl = "https://fham.dev"

let tag = language =>
  switch language {
  | En => "en"
  | De => "de"
  | Fr => "fr"
  | Ko => "ko"
  | Ja => "ja"
  | PtBr => "pt-BR"
  }

let flag = language =>
  switch language {
  | En => "🇬🇧"
  | De => "🇦🇹"
  | Fr => "🇫🇷"
  | Ko => "🇰🇷"
  | Ja => "🇯🇵"
  | PtBr => "🇧🇷"
  }
let nativeName = language =>
  switch language {
  | En => "English"
  | De => "Deutsch"
  | Fr => "Français"
  | Ko => "한국어"
  | Ja => "日本語"
  | PtBr => "Português (Brasil)"
  }
let prefix = language => language == En ? "" : "/" ++ tag(language)->String.toLowerCase
let href = (language, path) => prefix(language) ++ path
let filePrefix = language => language == En ? "" : tag(language)->String.toLowerCase ++ "/"

let text = (language, ~en, ~de, ~fr, ~ko, ~ja, ~ptBr) =>
  switch language {
  | En => en
  | De => de
  | Fr => fr
  | Ko => ko
  | Ja => ja
  | PtBr => ptBr
  }

let blogLabel = language =>
  text(language, ~en="Blog", ~de="Blog", ~fr="Blog", ~ko="블로그", ~ja="ブログ", ~ptBr="Blog")

let siteDescription = language =>
  text(
    language,
    ~en="Web- and mobile app developer. ReScript. React. React-Native.",
    ~de="Entwickler für Web- und mobile Anwendungen. ReScript. React. React-Native.",
    ~fr="Développeur d'applications web et mobiles. ReScript. React. React Native.",
    ~ko="웹 및 모바일 앱 개발자. ReScript. React. React Native.",
    ~ja="ウェブ・モバイルアプリ開発者。ReScript、React、React Native。",
    ~ptBr="Desenvolvedor de aplicativos web e móveis. ReScript. React. React Native.",
  )

let date = (language, value) => {
  let parsed = Date.fromString(value)
  let day = Date.getUTCDate(parsed)->Int.toString
  let month = (Date.getUTCMonth(parsed) + 1)->Int.toString
  let year = Date.getUTCFullYear(parsed)->Int.toString
  switch language {
  | En => getFormattedDateString(value)
  | De => day->padLeft ++ "." ++ month->padLeft ++ "." ++ year
  | Fr | PtBr => day->padLeft ++ "/" ++ month->padLeft ++ "/" ++ year
  | Ko => year ++ "년 " ++ month ++ "월 " ++ day ++ "일"
  | Ja => year ++ "年" ++ month ++ "月" ++ day ++ "日"
  }
}

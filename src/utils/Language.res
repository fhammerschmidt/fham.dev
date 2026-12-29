type t = En | De

let siteUrl = "https://fham.dev"

let tag = language =>
  switch language {
  | En => "en"
  | De => "de"
  }
let other = language =>
  switch language {
  | En => De
  | De => En
  }
let prefix = language =>
  switch language {
  | En => ""
  | De => "/de"
  }
let href = (language, path) => prefix(language) ++ path
let filePrefix = language =>
  switch language {
  | En => ""
  | De => "de/"
  }
let text = (language, ~en, ~de) =>
  switch language {
  | En => en
  | De => de
  }
let siteDescription = language =>
  text(
    language,
    ~en="Web- and mobile app developer. ReScript. React. React-Native.",
    ~de="Entwickler für Web- und mobile Anwendungen. ReScript. React. React-Native.",
  )
let date = (language, value) =>
  switch language {
  | En => getFormattedDateString(value)
  | De => {
      let value = Date.fromString(value)
      Date.getUTCDate(value)->Int.toString->padLeft ++
      "." ++
      (Date.getUTCMonth(value) + 1)->Int.toString->padLeft ++
      "." ++
      Date.getUTCFullYear(value)->Int.toString
    }
  }

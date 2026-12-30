type params
@new external params: string => params = "URLSearchParams"
@send @return(nullable) external get: (params, string) => option<string> = "get"
@send external set: (params, string, string) => unit = "set"
@send external toString: params => string = "toString"

@val external btoa: string => string = "btoa"
@val external atob: string => string = "atob"
type encoder
type decoder
@new external encoder: unit => encoder = "TextEncoder"
@new external decoder: unit => decoder = "TextDecoder"
@send external encodeBytes: (encoder, string) => Uint8Array.t = "encode"
@send external decodeBytes: (decoder, Uint8Array.t) => string = "decode"

let limit = 12000

// Compatible with the developer playground's b: base64url share format.
let encode = source => {
  let bytes = encoder()->encodeBytes(source)
  let chars = Array.fromInitializer(~length=bytes->TypedArray.length, index =>
    bytes->TypedArray.get(index)->Option.getOr(0)
  )
  "b:" ++
  chars
  ->String.fromCharCodeMany
  ->btoa
  ->String.replaceAll("+", "-")
  ->String.replaceAll("/", "_")
  ->String.replaceAll("=", "")
}

let base64Bytes = value => {
  let binary = value->String.replaceAll("-", "+")->String.replaceAll("_", "/")->atob
  let bytes = Uint8Array.fromLength(binary->String.length)
  for i in 0 to binary->String.length - 1 {
    bytes->TypedArray.set(i, binary->String.charCodeAtUnsafe(i))
  }
  bytes
}

let decode = value =>
  if value->String.startsWith("b:") {
    decoder()->decodeBytes(value->String.slice(~start=2)->base64Bytes)
  } else {
    value
  }

let read = search => {
  let query = params(search)
  switch query->get("code") {
  | Some(value) if value->String.length <= limit * 6 =>
    try {
      let decoded = decode(value)
      decoded->String.length <= limit ? decoded : PlaygroundConfig.source
    } catch {
    | _ => PlaygroundConfig.source
    }
  | _ => PlaygroundConfig.source
  }
}

type theme = Auto | Light | Dark

let theme = search =>
  switch params(search)->get("theme") {
  | Some("light") => Light
  | Some("dark") => Dark
  | _ => Auto
  }

let themeId = theme =>
  switch theme {
  | Auto => "auto"
  | Light => "light"
  | Dark => "dark"
  }

let href = (~path, ~source, ~theme=Auto) => {
  let query = params("")
  query->set("code", encode(source))
  if theme !== Auto {
    query->set("theme", themeId(theme))
  }
  path ++ "?" ++ query->toString
}

let autocompletePath = "/playground/autocomplete/"

let autocompletePlayer =
  href(
    ~path="/playground/embed/",
    ~source=PlaygroundConfig.autocompleteSource,
  ) ++ "&demo=autocomplete"

let isAutocompletePlayer = search => params(search)->get("demo") == Some("autocomplete")

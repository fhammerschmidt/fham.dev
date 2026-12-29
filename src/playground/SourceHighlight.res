// Lightweight source lexer adapted from ReScript’s developer playground.
// This is only for display; the original editor source is always passed to the compiler.
type tokenKind =
  | Plain
  | Keyword
  | Builtin
  | Constructor
  | StringLiteral
  | Number
  | Comment
  | Attribute
  | Operator

type token = {
  kind: tokenKind,
  text: string,
}

let syntaxKeywords = [
  "and",
  "as",
  "async",
  "await",
  "break",
  "catch",
  "constraint",
  "continue",
  "downto",
  "else",
  "exception",
  "external",
  "false",
  "for",
  "if",
  "in",
  "include",
  "let",
  "module",
  "of",
  "mutable",
  "open",
  "private",
  "rec",
  "switch",
  "to",
  "true",
  "try",
  "type",
  "when",
  "while",
]

let syntaxBuiltins = [
  "array",
  "bigint",
  "bool",
  "dict",
  "float",
  "int",
  "list",
  "option",
  "promise",
  "result",
  "string",
  "unit",
  "unknown",
]

let charAt = (source, index) => source->String.charAt(index)

let isLower = char => char >= "a" && char <= "z"
let isUpper = char => char >= "A" && char <= "Z"
let isDigit = char => char >= "0" && char <= "9"
let isAlpha = char => isLower(char) || isUpper(char)
let isIdentStart = char => isAlpha(char) || char === "_"
let isIdentPart = char => isIdentStart(char) || isDigit(char) || char === "'"

let isOperatorChar = char =>
  switch char {
  | "="
  | ">"
  | "<"
  | "+"
  | "-"
  | "*"
  | "/"
  | "|"
  | "&"
  | "!"
  | "?"
  | ":"
  | "."
  | "~"
  | "^"
  | "%"
  | "#" => true
  | _ => false
  }

let startsWithAt = (source, index, prefix) =>
  source->String.slice(~start=index, ~end=index + String.length(prefix)) === prefix

let rec findLineEnd = (source, index, length) =>
  if index >= length || charAt(source, index) === "\n" {
    index
  } else {
    findLineEnd(source, index + 1, length)
  }

let rec findBlockEnd = (source, index, length, depth) =>
  if index >= length {
    length
  } else if startsWithAt(source, index, "/*") {
    findBlockEnd(source, index + 2, length, depth + 1)
  } else if startsWithAt(source, index, "*/") {
    depth === 1 ? index + 2 : findBlockEnd(source, index + 2, length, depth - 1)
  } else {
    findBlockEnd(source, index + 1, length, depth)
  }

let rec findStringEnd = (source, index, length, delimiter, escaped) =>
  if index >= length {
    length
  } else {
    let char = charAt(source, index)
    if escaped {
      findStringEnd(source, index + 1, length, delimiter, false)
    } else if char === "\\" {
      findStringEnd(source, index + 1, length, delimiter, true)
    } else if char === delimiter {
      index + 1
    } else {
      findStringEnd(source, index + 1, length, delimiter, false)
    }
  }

let rec findIdentEnd = (source, index, length) =>
  if index < length && isIdentPart(charAt(source, index)) {
    findIdentEnd(source, index + 1, length)
  } else {
    index
  }

let rec findAttributeEnd = (source, index, length) =>
  if index < length {
    let char = charAt(source, index)
    if isIdentPart(char) || char === "." || char === "@" {
      findAttributeEnd(source, index + 1, length)
    } else {
      index
    }
  } else {
    index
  }

let rec findNumberEnd = (source, index, length) =>
  if index < length {
    let char = charAt(source, index)
    if isDigit(char) || isAlpha(char) || char === "_" || char === "." {
      findNumberEnd(source, index + 1, length)
    } else {
      index
    }
  } else {
    index
  }

let rec findOperatorEnd = (source, index, length) =>
  if index < length && isOperatorChar(charAt(source, index)) {
    findOperatorEnd(source, index + 1, length)
  } else {
    index
  }

let tokenKindForIdent = word =>
  if syntaxKeywords->Array.includes(word) {
    Keyword
  } else if syntaxBuiltins->Array.includes(word) {
    Builtin
  } else if String.length(word) > 0 && isUpper(charAt(word, 0)) {
    Constructor
  } else {
    Plain
  }

let tokenize = source => {
  let tokens: array<token> = []
  let length = String.length(source)
  let index = ref(0)
  let plainStart = ref(0)
  let flushPlain = end_ => {
    if plainStart.contents < end_ {
      tokens->Array.push({
        kind: Plain,
        text: source->String.slice(~start=plainStart.contents, ~end=end_),
      })
    }
  }

  while index.contents < length {
    let start = index.contents
    let char = charAt(source, start)
    let (next, kind) = if startsWithAt(source, start, "//") {
      (findLineEnd(source, start, length), Comment)
    } else if startsWithAt(source, start, "/*") {
      (findBlockEnd(source, start + 2, length, 1), Comment)
    } else if char === "\"" || char === "`" {
      (findStringEnd(source, start + 1, length, char, false), StringLiteral)
    } else if char === "@" {
      (findAttributeEnd(source, start + 1, length), Attribute)
    } else if isDigit(char) {
      (findNumberEnd(source, start + 1, length), Number)
    } else if isIdentStart(char) {
      let next = findIdentEnd(source, start + 1, length)
      let word = source->String.slice(~start, ~end=next)
      (next, tokenKindForIdent(word))
    } else if isOperatorChar(char) {
      (findOperatorEnd(source, start + 1, length), Operator)
    } else {
      (start + 1, Plain)
    }

    if kind !== Plain {
      flushPlain(start)
      tokens->Array.push({kind, text: source->String.slice(~start, ~end=next)})
      plainStart := next
    }
    index := next
  }

  flushPlain(length)
  tokens
}

let tokenClass = kind =>
  switch kind {
  | Plain => ""
  | Keyword => "source-keyword"
  | Builtin => "source-builtin"
  | Constructor => "source-constructor"
  | StringLiteral => "source-string"
  | Number => "source-number"
  | Comment => "source-comment"
  | Attribute => "source-attribute"
  | Operator => "source-operator"
  }

let render = source =>
  source
  ->tokenize
  ->Array.map(token =>
    switch token.kind {
    | Plain => s(token.text)
    | kind => <span class={tokenClass(kind)}> {s(token.text)} </span>
    }
  )

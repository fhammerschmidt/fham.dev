// The preview API uses LSP UTF-16 positions, which match JS textarea offsets.
type position = {line: int, character: int}
type range = {start: position, end: position}
type textEdit = {range?: range, newText: string}
type item = {
  label: string,
  detail?: string,
  insertText?: string,
  insertTextFormat?: int,
  textEdit?: textEdit,
  additionalTextEdits?: array<textEdit>,
}
type result = {range: range, items: array<item>}
type candidate = {label: string, detail: string, text: string}

let positionAt = (source, offset) => {
  let lines = source->String.slice(~start=0, ~end=offset)->String.split("\n")
  let line = lines->Array.length - 1
  {line, character: lines[line]->Option.getOr("")->String.length}
}

let offsetAt = (source, position: position) => {
  let lines = source->String.split("\n")
  switch lines[position.line] {
  | Some(line)
    if position.line >= 0 && position.character >= 0 && position.character <= line->String.length =>
    let prefix =
      lines
      ->Array.slice(~start=0, ~end=position.line)
      ->Array.reduce(0, (total, line) => total + line->String.length + 1)
    Some(prefix + position.character)
  | _ => None
  }
}

// Ask the semantic compiler at the same triggers as dotted module/member access.
let shouldTrigger = (~source, ~cursor) =>
  if cursor <= 0 || cursor > source->String.length {
    false
  } else {
    let trailing = source->String.slice(~start=max(0, cursor - 2), ~end=cursor)
    trailing->String.endsWith(".") || trailing === "->"
  }

// This small editor does not implement snippets or multi-edit actions.
let candidate = (item: item) =>
  if (
    item.insertTextFormat === Some(2) ||
    item.textEdit->Option.isSome ||
    item.additionalTextEdits->Option.getOr([])->Array.length > 0
  ) {
    None
  } else {
    Some({
      label: item.label,
      detail: item.detail->Option.getOr(""),
      text: item.insertText->Option.getOr(item.label),
    })
  }

let replace = (~source, ~cursor, ~range, ~text) =>
  switch (offsetAt(source, range.start), offsetAt(source, range.end)) {
  | (Some(start), Some(end)) if start <= cursor && cursor <= end =>
    let updated =
      source->String.slice(~start=0, ~end=start) ++ text ++ source->String.slice(~start=end)
    Some((updated, start + text->String.length))
  | _ => None
  }

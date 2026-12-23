// This module is automatically opened.

let s = View.text

let padLeft = value =>
  switch String.length(value) {
  | 1 => "0" ++ value
  | _ => value
  }

let getFormattedDateString = date => {
  let date = date->Date.fromString

  Date.getUTCFullYear(date)->Int.toString ++
  "/" ++
  (Date.getUTCMonth(date) + 1)->Int.toString->padLeft ++
  "/" ++
  Date.getUTCDate(date)->Int.toString->padLeft
}

let nbsp = "\u00A0"

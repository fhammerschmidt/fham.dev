module Card = {
  type t = {
    image: string,
    name: string,
    description?: string,
    url?: string,
  }

  module Styles = {
    open Emotion
    let container = css`
      flex-shrink: 0;
      display: flex;
      flex-direction: column;
      align-items: stretch;
      text-decoration: none;
      padding: 20px 20px 20px 0;
      color: inherit;
    `
    let imageContainer = css`
      padding: 10px;
      border: 0.5px dashed;
      border-radius: 50;
    `
    let image = css`
      width: 128;
      height: 128;
      border-radius: 40;
      display: block;
      transform: translateZ(0);
    `
    let text = css`
      text-align: center;
      font-size: 18;
      padding-top: 10px;
    `
    let textSmall = css`
      text-align: center;
      font-size: 14;
    `
  }

  @jsx.component
  let make = (~card, ()) => {
    let contents =
      <>
        <div class=Styles.imageContainer>
          <img class=Styles.image src=card.image alt="" />
        </div>
        <div class=Styles.text> {card.name->s} </div>
        {switch card.description {
        | Some(description) => <div class=Styles.textSmall> {description->s} </div>
        | None => View.fragment([])
        }}
      </>
    switch card.url {
    | Some(href) => <a href class=Styles.container> contents </a>
    | None => <div class=Styles.container> contents </div>
    }
  }
}

module Styles = {
  open Emotion
  let root = css`
    display: block;
  `
  let container = css`
    display: flex;
    flex-direction: row;
    align-items: center;
    justify-content: center;
    flex-wrap: wrap;
    max-width: 1024 / 2;
  `
}

@jsx.component
let make = (~cards, ()) =>
  <div class=Styles.root>
    <div class=Styles.container>
      {cards->Array.map(((id, card)) => <Card key=id card />)->View.fragment}
    </div>
  </div>

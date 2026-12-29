---
date: 2026-12-29
title: このコードブロックは生きている
slug: this-code-block-is-alive
description: パックマンにちなんだ小さな例を編集して、ReScript が生成する JavaScript を確認できます。
aiDisclosure: true
aiTranslation: true
sourceRevision: sha256-c41bc0da361556f3eabf85958a8b8a09f5af5e5d0cce6382abd282e8e0eaccad
playground:
  description: パックマンのスコアを計算する小さな関数を編集して、ReScript が生成する JavaScript を見てみましょう。
---

前回の記事で、このブログにインタラクティブな ReScript の例を追加したいと書きました。なんと今回は、次の記事を書くのに1週間もかかりませんでした。ようやくブログを書くコツがつかめてきたのかもしれません。

<!--truncate-->

下の小さなエディタは [Xote](https://xote.dev/) で作られていて、現在公開されている最新の ReScript 13 のアルファ版（`13.0.0-alpha.8`）を使っています。また Hello World を使うより、パックマンを題材にしたほうが少し面白いかなと思いました。

<!--playground-->

`Dot(10)` を `Dot("10")` に変えてみてください。あるいは、バリアント型 `tile` に `PowerPellet` を追加して、`switch` に対応する分岐を加えないままにしてみてください。コンパイラが何を見落としたか教えてくれます。生成された JavaScript の `score` にも注目してください。コンパイラはすでにその値が `10` になると分かっています。

コンパイラはすべてブラウザ内で動いています。生成された JavaScript は表示されるだけで、実行されません。そしてエディタは iframe 内にあるので、ブログのほかの部分は引き続き、ブラウザ側の JavaScript なしで静的な HTML としてレンダリングできます。

もう一つ気になっていることがあります。同じ小さなエディタを X の投稿にも埋め込めるでしょうか。このページはそのための実験も兼ねています。うまくいくか見てみましょう！

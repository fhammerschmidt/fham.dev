---
date: 2024-11-29
title: bun run Init.res.mjs
description: 私が ReScript というプログラミング言語を好んで使う理由と、このブログができるまで。
aiTranslation: true
sourceRevision: sha256-2a0f5ad0694a483c24873b609d1ea3ed6dfd6df7ec5a4efa534e54019cb3652c
---

読者の皆さん、こんにちは！

私はフロリアンです。自称 [ReScript](https://rescript-lang.org/) 愛好家です。ReScript は JavaScript にコンパイルされる、現代的な静的型付きプログラミング言語です。ほとんどすべてが値を返す式である [ML 系の言語](<https://en.wikipedia.org/wiki/ML_(programming_language)>)から発展しましたが、構文は主に JavaScript の影響を受けています。そのため、例えば次のようなコードが書けます。

```res
switch await myResultPromise {
| Ok(data) => data->handleData
| Error(error) error->handleError
}
```

素の JavaScript では、これと同じことを直接表現することはできません。JavaScript の `switch` は式ではなく文であり、[パターンマッチング](https://github.com/tc39/proposal-pattern-matching)もまだ使えないからです。

私は ReScript が登場した 2020 年から、毎日の仕事でこの言語を使っています。そして多くの仲間とともに、少しずつより良い言語にするために取り組んでいます。ドキュメントや標準ライブラリに貢献したり、エディタ関連のツールやコンパイラのバグを修正したり、こうしたブログ記事を増やしたりしています。

ご想像のとおり、このウェブサイト自体も ReScript で作られています。シンプルで実用的な静的サイトジェネレータ [rescript-pages](https://bloodyowl.github.io/rescript-pages/) を作ってくれた [bloodyowl.io](https://bloodyowl.io/) に感謝したいと思います。

もちろん、新しい技術も試したくて [Bun](https://bun.sh/) を使いました。記事のタイトルはそこから来ています。これからも、このような短い記事をもっと書いていくのが楽しみです。

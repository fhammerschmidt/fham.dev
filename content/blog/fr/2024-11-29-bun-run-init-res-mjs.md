---
date: 2024-11-29
title: bun run Init.res.mjs
description: Pourquoi j'aime programmer en ReScript et comment ce blog est né.
aiTranslation: true
sourceRevision: sha256-2a0f5ad0694a483c24873b609d1ea3ed6dfd6df7ec5a4efa534e54019cb3652c
---

Bonjour à toutes et à tous !

Je m'appelle Florian et je suis un passionné de [ReScript](https://rescript-lang.org/) autoproclamé. ReScript est un langage de programmation moderne à typage statique qui se compile en JavaScript. Il descend de la [famille ML](<https://en.wikipedia.org/wiki/ML_(programming_language)>), où presque tout est une expression, c'est-à-dire quelque chose qui produit une valeur. Sa syntaxe est toutefois largement inspirée de JavaScript. Cela permet notamment d'écrire du code de cette façon :

```res
switch await myResultPromise {
| Ok(data) => data->handleData
| Error(error) error->handleError
}
```

On ne peut pas faire directement la même chose en JavaScript pur, car `switch` y est une instruction et le [filtrage par motifs (pattern matching)](https://github.com/tc39/proposal-pattern-matching) n'y est pas encore disponible.

J'utilise ce langage au quotidien dans mon travail depuis ses débuts (en 2020). Avec bien d'autres personnes, je contribue chaque jour à l'améliorer, que ce soit en participant à sa documentation ou à sa bibliothèque standard, en corrigeant des bugs dans les outils d'édition ou le compilateur, ou tout simplement en écrivant davantage de billets comme celui-ci.

Comme vous pouvez l'imaginer, ce site lui-même utilise ReScript. Un grand merci à [bloodyowl.io](https://bloodyowl.io/) pour avoir créé le générateur de sites statiques [rescript-pages](https://bloodyowl.github.io/rescript-pages/), que je trouve très simple et pratique.

Bien sûr, il fallait aussi que j'essaie une technologie de pointe : [Bun](https://bun.sh/), d'où le titre. J'ai déjà hâte d'écrire d'autres petits billets comme celui-ci.

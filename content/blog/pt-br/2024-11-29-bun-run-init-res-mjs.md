---
date: 2024-11-29
title: bun run Init.res.mjs
description: Por que gosto tanto de programar em ReScript e como este blog surgiu.
aiTranslation: true
sourceRevision: sha256-2a0f5ad0694a483c24873b609d1ea3ed6dfd6df7ec5a4efa534e54019cb3652c
---

Olá, caro leitor!

Meu nome é Florian e me considero um entusiasta de [ReScript](https://rescript-lang.org/). ReScript é uma linguagem de programação moderna, com tipagem estática, que compila para JavaScript. Ela vem da [família ML](<https://en.wikipedia.org/wiki/ML_(programming_language)>), em que praticamente tudo é uma expressão, ou seja, algo que produz um valor. Sua sintaxe, porém, é influenciada principalmente pelo JavaScript. Isso permite escrever código, por exemplo, da seguinte forma:

```res
switch await myResultPromise {
| Ok(data) => data->handleData
| Error(error) error->handleError
}
```

Não é possível expressar isso diretamente em JavaScript puro, porque `switch` é um comando, não uma expressão, e o [pattern matching (casamento de padrões)](https://github.com/tc39/proposal-pattern-matching) ainda não está disponível na linguagem.

Uso ReScript diariamente no trabalho desde que a linguagem surgiu, em 2020. Junto com muitas outras pessoas, ajudo a melhorá-la a cada dia: contribuindo para a documentação ou a biblioteca padrão, corrigindo bugs nas ferramentas de edição ou no compilador, ou simplesmente escrevendo mais artigos como este.

Como você deve imaginar, este próprio site foi feito com ReScript. Quero agradecer ao [bloodyowl.io](https://bloodyowl.io/) por criar o gerador de sites estáticos [rescript-pages](https://bloodyowl.github.io/rescript-pages/), que é simples e prático.

Claro que também precisava experimentar uma tecnologia de ponta, e foi aí que entrou o [Bun](https://bun.sh/), daí o título. Já estou ansioso para escrever outros artigos curtos como este.

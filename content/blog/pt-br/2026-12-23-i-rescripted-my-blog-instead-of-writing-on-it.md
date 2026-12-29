---
date: 2026-12-23
title: Reescrevi meu blog em ReScript em vez de escrever nele
slug: i-rescripted-my-blog-instead-of-writing-on-it
description: Dois anos depois do primeiro artigo, preferi reescrever o site em vez de publicar um segundo texto.
aiDisclosure: true
aiTranslation: true
sourceRevision: sha256-98570b2a2ebea36bf0ca384d203e982c22a2e7875d4ed199fb502318a83da7ee
---

Em novembro de 2024, terminei meu primeiro artigo no blog dizendo que estava ansioso para escrever outros artigos curtos como aquele.

Pois bem, já se passaram mais de dois anos e, até agora, este blog tinha exatamente um artigo. Então, naturalmente, em vez de escrever outro, reescrevi o site.

Ele continua usando [ReScript](https://rescript-lang.org/) e [Bun](https://bun.com/), mas o [Xote](https://xote.dev/) substituiu React e rescript-pages. O Xote gera as páginas como HTML estático durante o build, e o blog em si não envia nenhum JavaScript ao navegador. Até o script de build, o servidor de pré-visualização e os testes agora são escritos em ReScript.

Isso também abre espaço para algo que gostaria de fazer: incorporar exemplos reais e executáveis de ReScript aos meus artigos, em vez de apenas trechos de código estáticos. Se precisar de interatividade no navegador para esses exemplos, posso adicioná-la sem carregar um playground em todas as páginas.

Esse foi o artigo número dois. Vamos ver se consigo escrever o terceiro antes de trocar novamente toda a stack de tecnologia.

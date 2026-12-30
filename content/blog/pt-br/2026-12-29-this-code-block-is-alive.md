---
date: 2026-12-29
title: Este bloco de código está vivo
slug: this-code-block-is-alive
description: Edite um pequeno exemplo inspirado em Pac-Man e veja o JavaScript que ReScript gera.
aiDisclosure: true
aiTranslation: true
sourceRevision: sha256-306da4280652bcdda8091c949dd394da88fb401d4a7f29d72da36ffa7f71a797
playground:
  description: Edite uma pequena função de pontuação inspirada em Pac-Man e veja o JavaScript que ReScript produz.
---

No meu último artigo, mencionei que queria adicionar exemplos interativos de ReScript a este blog. E veja só, levei menos de uma semana para escrever outro. Talvez eu esteja finalmente pegando o jeito de manter um blog.

<!--truncate-->

O pequeno editor abaixo foi feito com [Xote](https://xote.dev/). Originalmente, usava a versão alfa de ReScript 13 mais recente publicada na época (`13.0.0-alpha.8`). Agora usa a versão experimental do compilador indicada na barra de ferramentas. Pensei que um exemplo inspirado em Pac-Man seria um pouco mais divertido que mais um Hello World.

<!--playground-->

Experimente trocar `Dot(10)` por `Dot("10")`. Ou acrescente `PowerPellet` ao tipo variante `tile` sem acrescentar o caso correspondente ao `switch`. O compilador vai indicar o que você esqueceu. Observe também o que acontece com `score` no JavaScript gerado: o compilador já sabe que o valor é `10`.

O compilador roda inteiramente no seu navegador. O JavaScript gerado é exibido, mas não é executado. E, como o editor fica dentro de um iframe, o restante do blog ainda pode ser renderizado como HTML estático, sem JavaScript no navegador.

Há mais uma coisa que me deixa curioso: será que dá para incorporar esse mesmo editor em uma publicação no X? Esta página também serve de experimento para isso. Vamos ver se funciona!

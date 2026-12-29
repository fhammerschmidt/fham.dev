---
date: 2026-12-23
title: J'ai réécrit mon blog en ReScript au lieu d'y écrire
slug: i-rescripted-my-blog-instead-of-writing-on-it
description: Deux ans après le premier billet, j'ai finalement préféré réécrire le site plutôt que de publier un deuxième texte.
aiDisclosure: true
aiTranslation: true
sourceRevision: sha256-98570b2a2ebea36bf0ca384d203e982c22a2e7875d4ed199fb502318a83da7ee
---

En novembre 2024, je terminais mon premier billet de blog en disant que j'avais hâte d'en écrire d'autres, courts, comme celui-là.

Eh bien, nous voilà plus de deux ans plus tard, et jusqu'ici ce blog ne comptait qu'un seul billet. Tout naturellement, plutôt que d'en écrire un autre, j'ai réécrit le site.

Il tourne toujours avec [ReScript](https://rescript-lang.org/) et [Bun](https://bun.com/), mais [Xote](https://xote.dev/) a remplacé React et rescript-pages. Xote génère les pages sous forme de HTML statique au moment de la construction du site, et le blog n'envoie aucun JavaScript au navigateur. Même le script de construction, le serveur de prévisualisation et les tests sont désormais écrits en ReScript.

Cela laisse aussi de la place à quelque chose que j'aimerais faire : insérer de vrais exemples ReScript exécutables dans mes billets, plutôt que de simples extraits de code statiques. Si j'ai besoin d'interactivité côté navigateur pour ces exemples, je peux l'ajouter sans charger un environnement de programmation sur chaque page.

Voilà donc le billet numéro deux. Voyons si j'arrive à en écrire un troisième sans changer d'abord toute la pile technologique.

---
date: 2026-12-29
title: Ce bloc de code est vivant
slug: this-code-block-is-alive
description: Un petit exemple interactif inspiré de Pac-Man montre ce que ReScript produit en JavaScript.
aiDisclosure: true
aiTranslation: true
sourceRevision: sha256-306da4280652bcdda8091c949dd394da88fb401d4a7f29d72da36ffa7f71a797
playground:
  description: Modifiez une petite fonction de score inspirée de Pac-Man et découvrez le JavaScript que ReScript génère.
---

Dans mon dernier billet, j'évoquais l'envie d'ajouter des exemples ReScript interactifs à ce blog. Et regardez, il m'a fallu moins d'une semaine pour écrire le suivant. Je commence peut-être enfin à prendre le pli.

<!--truncate-->

Le petit éditeur ci-dessous fonctionne avec [Xote](https://xote.dev/). À l’origine, il utilisait la dernière version alpha publiée de ReScript 13 (`13.0.0-alpha.8`). Il utilise désormais la version expérimentale du compilateur indiquée dans la barre d’outils. Je me suis dit qu'un exemple inspiré de Pac-Man serait un peu plus amusant qu'un énième Hello World.

<!--playground-->

Essayez de remplacer `Dot(10)` par `Dot("10")`. Ou bien ajoutez `PowerPellet` au type variant `tile` sans ajouter de branche correspondante au `switch`. Le compilateur vous indiquera ce que vous avez oublié. Remarquez aussi ce qui se passe avec `score` dans le JavaScript généré : le compilateur sait déjà que sa valeur est `10`.

Le compilateur fonctionne entièrement dans votre navigateur. Le JavaScript généré est affiché, pas exécuté. Et comme l'éditeur se trouve dans une iframe, le reste du blog peut toujours être rendu en HTML statique sans JavaScript côté navigateur.

Il y a encore une chose qui m'intrigue : est-il possible d'intégrer ce même petit éditeur à une publication sur X ? Cette page sert donc aussi d'expérience pour le vérifier. Voyons si ça marche !

---
date: 2024-11-29
title: bun run Init.res.mjs
description: Warum ich so gerne mit der Programmiersprache ReScript arbeite und wie dieser Blog entstanden ist.
aiTranslation: true
---

Hallo, liebe Leserinnen und Leser!

Ich heiße Florian und bin ein selbsternannter [ReScript](https://rescript-lang.org/)-Enthusiast. ReScript ist eine moderne Programmiersprache, die meinen Programmcode in JavaScript übersetzt. Sie hat ein statisches Typsystem: Das bedeutet, dass viele Fehler schon erkannt werden, bevor das Programm überhaupt läuft. ReScript stammt aus der [ML-Sprachfamilie](<https://en.wikipedia.org/wiki/ML_(programming_language)>), in der fast alles ein Ausdruck ist, also etwas, das einen Wert liefert. Die Schreibweise ist aber größtenteils von JavaScript beeinflusst. Das ermöglicht zum Beispiel folgenden Code:

```res
switch await myResultPromise {
| Ok(data) => data->handleData
| Error(error) error->handleError
}
```

Hier wird unterschieden, ob eine Operation erfolgreich war oder einen Fehler geliefert hat. So lässt sich das in reinem JavaScript nicht direkt ausdrücken, weil `switch` dort eine Anweisung ist und [Pattern Matching](https://github.com/tc39/proposal-pattern-matching), also das Unterscheiden verschiedener Fälle anhand ihrer Form, noch nicht zur Verfügung steht.

Seit es ReScript gibt (2020), verwende ich diese Sprache täglich bei der Arbeit. Gemeinsam mit vielen anderen versuche ich, sie jeden Tag ein bisschen besser zu machen: etwa indem ich zur Dokumentation oder zur Standardbibliothek beitrage, Fehler in den Programmierwerkzeugen oder im Compiler behebe oder einfach mehr Blogbeiträge wie diesen schreibe.

Wie ihr euch vorstellen könnt, ist auch diese Website mit ReScript gebaut. Ein großes Dankeschön geht deshalb an [bloodyowl.io](https://bloodyowl.io/) für den angenehm unkomplizierten Generator [rescript-pages](https://bloodyowl.github.io/rescript-pages/), der aus meinen Texten fertige Webseiten erstellt.

Natürlich musste ich auch wieder besonders neue Technik ausprobieren, in diesem Fall [Bun](https://bun.sh/), daher der Titel. Ich freue mich schon darauf, weitere kleine Beiträge wie diesen zu schreiben.

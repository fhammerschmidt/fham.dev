---
date: 2026-12-23
title: Ich habe meinen Blog neu programmiert, statt darin zu schreiben
slug: i-rescripted-my-blog-instead-of-writing-on-it
description: Zwei Jahre nach dem ersten Beitrag habe ich lieber die Website umgebaut, als einen zweiten Text zu schreiben.
aiDisclosure: true
aiTranslation: true
---

Im November 2024 beendete ich meinen ersten Blogbeitrag mit dem Satz, dass ich mich darauf freue, weitere kleine Beiträge wie diesen zu schreiben.

Tja, jetzt sind mehr als zwei Jahre vergangen, und dieser Blog bestand bisher aus genau einem Beitrag. Also habe ich natürlich, statt einen weiteren zu schreiben, die Website neu programmiert.

Sie verwendet immer noch [ReScript](https://rescript-lang.org/) und [Bun](https://bun.com/), aber an die Stelle von React und rescript-pages ist [Xote](https://xote.dev/) getreten. Xote erzeugt beim Erstellen der Website bereits die fertigen HTML-Seiten, die der Browser direkt anzeigen kann. Der Blog muss deshalb keinen JavaScript-Programmcode an den Browser schicken. Sogar das Programm, das die Website erstellt, der Vorschau-Server und die Tests sind jetzt in ReScript geschrieben.

Damit habe ich auch Platz für etwas geschaffen, das ich gerne ausprobieren möchte: echte ReScript-Beispiele, mit denen man in meinen Beiträgen selbst experimentieren kann, statt sie nur als Text anzuzeigen. Falls dafür JavaScript im Browser nötig ist, kann ich es gezielt für diese Beispiele laden, ohne auf jeder Seite eine Programmierumgebung mitliefern zu müssen.

Das war also Beitrag Nummer zwei. Mal sehen, ob ich einen dritten schaffe, ohne vorher wieder die ganze Technik auszutauschen.

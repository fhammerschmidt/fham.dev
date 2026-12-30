---
date: 2026-12-29
title: Dieser Codeblock lebt
slug: this-code-block-is-alive
description: Ein kleines interaktives Pac-Man-Beispiel zeigt, wie ReScript Programmcode prüft und in JavaScript übersetzt.
aiDisclosure: true
aiTranslation: true
playground:
  description: Verändere die kleine Funktion zum Punktesammeln in Pac-Man und sieh dir an, welches JavaScript ReScript daraus erzeugt.
---

In meinem letzten Beitrag habe ich erwähnt, dass ich gerne interaktive ReScript-Beispiele in diesen Blog einbauen möchte. Und siehe da, es hat nicht einmal eine Woche gedauert, bis ich wieder einen Beitrag geschrieben habe. Langsam komme ich vielleicht doch noch ins Bloggen hinein.

<!--truncate-->

Der kleine Editor weiter unten wurde mit [Xote](https://xote.dev/) gebaut. Ursprünglich verwendete er die damals neueste veröffentlichte Vorabversion von ReScript 13 (`13.0.0-alpha.8`). Inzwischen läuft er mit der experimentellen Compiler-Version, die in der Werkzeugleiste angezeigt wird. Ich dachte mir, ein Beispiel mit Pac-Man macht vielleicht ein bisschen mehr Spaß als das übliche „Hello World“.

<!--playground-->

Die Funktion berechnet, wie viele Punkte Pac-Man auf einem Feld sammelt: `Dot(10)` ist ein Punkt, der zehn Spielpunkte bringt. Probier einmal, `Dot(10)` in `Dot("10")` zu ändern. Obwohl beides nach zehn aussieht, ist `"10"` ein Text und keine Zahl. Oder füge dem Datentyp `tile` einen weiteren Fall `PowerPellet` hinzu, ohne ihn im `switch` zu berücksichtigen. Der Compiler, also das Programm, das ReScript prüft und übersetzt, meldet dir, was du übersehen hast. Schau dir auch `score` im erzeugten JavaScript an: Der Compiler hat bereits ausgerechnet, dass der Wert `10` ist.

Der Compiler läuft vollständig in deinem Browser. Das erzeugte JavaScript wird angezeigt, aber nicht ausgeführt. Und weil der Editor in einem eigenen kleinen Fenster innerhalb der Seite steckt (einem sogenannten iframe), kann der Rest des Blogs weiterhin aus fertigen HTML-Seiten bestehen, ohne dass dafür JavaScript im Browser ausgeführt werden muss.

Was mich außerdem neugierig macht: Lässt sich derselbe kleine Editor auch in einen Beitrag auf X einbetten? Diese Seite dient also zugleich als Experiment dafür. Mal sehen, ob es funktioniert!

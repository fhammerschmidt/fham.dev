---
date: 2026-12-29
title: This code block is alive
slug: this-code-block-is-alive
aiDisclosure: true
playground:
  description: Edit a little Pac-Man scoring function and see what ReScript compiles it to.
  image: /images/playground-pacman.png
  source: |
    type tile = Wall | Dot(int) | Ghost
    let eat = tile =>
      switch tile {
      | Dot(points) => points
      | Wall | Ghost => 0
      }
    let score = eat(Dot(10))
---

In my last post I mentioned that I would like to add interactive ReScript examples to this blog. And look, it took me less than a week to write another post. I may be getting the hang of this blogging thing after all.

<!--truncate-->

The little editor below is powered by [Xote](https://xote.dev/). It originally used the latest published ReScript 13 alpha (`13.0.0-alpha.8`) and now runs the experimental compiler build shown in the toolbar. I thought Pac-Man might be a bit more fun than another Hello World.

<!--playground-->

Try changing `Dot(10)` to `Dot("10")`. Or add `PowerPellet` to the `tile` variant without adding a case to the switch. The compiler will tell you what you missed. Also notice what happens to `score` in the generated JavaScript: the compiler already knows it is `10`.

The compiler is running entirely in your browser. The generated JavaScript is displayed, not executed. And since it's in an iframe, the rest of the blog can still be rendered to static HTML without any client-side JavaScript.

One more thing I have been curious about is whether that same little editor can be embedded in a post on X. This page doubles as an experiment for that, too. Let's see if it works!

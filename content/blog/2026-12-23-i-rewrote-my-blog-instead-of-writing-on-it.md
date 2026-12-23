---
date: 2026-12-23
title: I rewrote my blog instead of writing on it
---

In November 2024, I ended my first blog post by saying that I was looking forward to writing more smaller posts like that one.

Well, here we are, more than two years later, and so far this blog consisted of exactly one post. So naturally, instead of writing another one, I rewrote the website.

It is still powered by [ReScript](https://rescript-lang.org/) and [Bun](https://bun.com/), but [Xote](https://xote.dev/) has taken the place of React and rescript-pages. Xote renders the pages to static HTML at build time, and the blog doesn't ship any JavaScript to the browser. Even the build script, the preview server and the tests are written in ReScript now.

This also leaves room for something I'd like to do: add actual, executable ReScript examples to my posts rather than just static code snippets. If I need client-side interactivity for those, I can add it without loading a playground on every page.

So that's post number two. Let's see whether I can manage a third one without changing the tech stack first.

*Agent-written, human-reviewed: this post was drafted by RESI, my AI assistant, and reviewed by me.*

---
date: 2026-12-23
title: 블로그에 글을 쓰는 대신 ReScript로 다시 만들었습니다
slug: i-rescripted-my-blog-instead-of-writing-on-it
description: 첫 글을 쓴 지 2년 만에 두 번째 글 대신 웹사이트를 다시 만들었습니다.
aiDisclosure: true
aiTranslation: true
sourceRevision: sha256-98570b2a2ebea36bf0ca384d203e982c22a2e7875d4ed199fb502318a83da7ee
---

2024년 11월, 저는 첫 블로그 글을 마무리하면서 앞으로도 이런 짧은 글을 더 쓰고 싶다고 했습니다.

그런데 2년이 넘게 지난 지금까지 이 블로그에는 글이 딱 하나뿐이었습니다. 그래서 자연스럽게 새 글을 쓰는 대신 웹사이트를 다시 만들었습니다.

여전히 [ReScript](https://rescript-lang.org/)와 [Bun](https://bun.com/)을 사용하지만, React와 rescript-pages 대신 [Xote](https://xote.dev/)를 쓰게 되었습니다. Xote는 사이트를 빌드할 때 페이지를 정적인 HTML로 생성하고, 블로그 자체는 브라우저에 JavaScript를 전송하지 않습니다. 빌드 스크립트, 미리보기 서버, 테스트까지 모두 ReScript로 작성했습니다.

이렇게 바꾸면서 제가 해 보고 싶었던 일도 할 수 있게 되었습니다. 단순히 정적인 코드 조각을 보여 주는 것이 아니라 글 속에 실제로 실행 가능한 ReScript 예제를 넣는 것입니다. 예제에 브라우저에서의 상호작용이 필요하다면 모든 페이지에 플레이그라운드를 불러오지 않고도 필요한 곳에만 추가할 수 있습니다.

이렇게 해서 두 번째 글이 완성되었습니다. 과연 기술 스택을 또 바꾸기 전에 세 번째 글을 쓸 수 있을지 지켜봅시다.

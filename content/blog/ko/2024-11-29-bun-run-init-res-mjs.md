---
date: 2024-11-29
title: bun run Init.res.mjs
description: 제가 ReScript라는 프로그래밍 언어를 즐겨 쓰는 이유와 이 블로그가 만들어진 과정입니다.
aiTranslation: true
sourceRevision: sha256-2a0f5ad0694a483c24873b609d1ea3ed6dfd6df7ec5a4efa534e54019cb3652c
---

독자 여러분, 안녕하세요!

저는 플로리안이고, 자칭 [ReScript](https://rescript-lang.org/) 애호가입니다. ReScript는 JavaScript로 컴파일되는 현대적인 정적 타입 프로그래밍 언어입니다. 거의 모든 것이 값을 만들어 내는 표현식인 [ML 계열 언어](<https://en.wikipedia.org/wiki/ML_(programming_language)>)에서 발전했지만, 문법은 주로 JavaScript의 영향을 받았습니다. 덕분에 다음과 같은 코드를 작성할 수 있습니다.

```res
switch await myResultPromise {
| Ok(data) => data->handleData
| Error(error) error->handleError
}
```

순수 JavaScript에서는 이를 그대로 표현할 수 없습니다. JavaScript의 `switch`는 표현식이 아니라 문(statement)이고, [패턴 매칭(pattern matching)](https://github.com/tc39/proposal-pattern-matching)도 아직 지원하지 않기 때문입니다.

ReScript가 등장한 2020년부터 저는 매일 업무에 이 언어를 사용하고 있습니다. 그리고 많은 분들과 함께 언어를 조금씩 더 좋게 만들기 위해 노력하고 있습니다. 문서나 표준 라이브러리에 기여하고, 에디터 도구나 컴파일러의 버그를 고치거나, 이렇게 블로그 글을 더 쓰는 일도 그중 하나입니다.

짐작하셨겠지만 이 웹사이트도 ReScript로 만들어졌습니다. 간결하고 실용적인 정적 사이트 생성기 [rescript-pages](https://bloodyowl.github.io/rescript-pages/)를 만든 [bloodyowl.io](https://bloodyowl.io/)에게 감사의 말을 전하고 싶습니다.

물론 최신 기술도 써 보고 싶어서 [Bun](https://bun.sh/)을 사용했습니다. 그래서 글 제목도 이렇게 지었습니다. 앞으로도 이런 짧은 글을 더 쓰고 싶습니다.

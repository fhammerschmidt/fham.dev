---
date: 2026-12-29
title: 이 코드 블록은 살아 있습니다
slug: this-code-block-is-alive
description: 작은 팩맨 예제를 직접 편집하고 ReScript가 생성하는 JavaScript를 확인해 보세요.
aiDisclosure: true
aiTranslation: true
sourceRevision: sha256-306da4280652bcdda8091c949dd394da88fb401d4a7f29d72da36ffa7f71a797
playground:
  description: 팩맨의 점수를 계산하는 작은 함수를 편집하고 ReScript가 생성하는 JavaScript를 살펴보세요.
---

지난 글에서 저는 이 블로그에 상호작용이 가능한 ReScript 예제를 추가하고 싶다고 했습니다. 그런데 이번에는 다음 글을 쓰는 데 일주일도 걸리지 않았습니다. 이제 조금씩 블로그 쓰는 법을 익히고 있나 봅니다.

<!--truncate-->

아래의 작은 에디터는 [Xote](https://xote.dev/)로 만들었습니다. 처음에는 당시 최신 공개 ReScript 13 알파 버전(`13.0.0-alpha.8`)을 사용했고, 이제는 도구 모음에 표시된 실험용 컴파일러 버전을 사용합니다. 또 하나의 Hello World보다는 팩맨 예제가 조금 더 재미있을 것 같았습니다.

<!--playground-->

`Dot(10)`을 `Dot("10")`으로 바꿔 보세요. 또는 `tile`이라는 variant 타입에 `PowerPellet`을 추가하되, `switch`에 해당 분기를 넣지 않아 보세요. 컴파일러가 어떤 경우를 빠뜨렸는지 알려 줍니다. 생성된 JavaScript에서 `score`가 어떻게 되는지도 살펴보세요. 컴파일러는 이미 그 값이 `10`이라는 것을 알고 있습니다.

컴파일러는 전적으로 여러분의 브라우저에서 실행됩니다. 생성된 JavaScript는 화면에 표시될 뿐 실행되지는 않습니다. 그리고 에디터가 iframe 안에 있기 때문에 블로그의 나머지 부분은 여전히 브라우저에서 JavaScript 없이 정적인 HTML로 렌더링할 수 있습니다.

또 한 가지 궁금한 점이 있습니다. 이 작은 에디터를 X 게시물에도 삽입할 수 있을까요? 이 페이지는 그것을 시험하는 역할도 합니다. 과연 잘 될지 봅시다!

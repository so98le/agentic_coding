---
name: single-html-page-builder
description: 단일 `index.html` 페이지를 HTML/CSS/JS 한 파일로 생성하거나 수정할 때 사용하는 재사용 workflow. 외부 CDN, npm, React, Vue 없이 반응형 메인 페이지, 랜딩 페이지, 소개 페이지, 카드형 페이지를 만들거나 다듬을 때 사용한다.
---

# Single HTML Page Builder

## 핵심 원칙
- 단일 `index.html`만 생성하거나 수정한다.
- HTML, CSS, JS를 한 파일 안에 둔다.
- 외부 CDN, npm, React, Vue는 사용하지 않는다.
- 브라우저에서 바로 열 수 있게 만든다.
- 반응형 레이아웃과 읽기 쉬운 정보 구조를 우선한다.
- 구현은 `html-builder` agent에 맡기고, 검증은 이미 설정된 hooks에 맡긴다.

## 시작 전 확인
1. 현재 OS와 shell을 확인한다.
2. `git rev-parse --show-toplevel`로 repo root를 확인한다.
3. `.codex/` 구조를 살펴서 기존 agent, rule, hook 구성이 있는지 확인한다.
4. 기존 `index.html` 존재 여부를 확인한다.
5. 기존 hooks 존재 여부를 확인한다.

## 질문 처리
- 요구사항의 핵심이 모호하면 먼저 3개의 질문을 한다.
- 각 질문은 선택지 3개를 제공한다.
- 답변이 없으면 안전한 기본값으로 진행하고, 추측한 부분은 마지막에 짧게 적는다.

## 구현 절차
1. 사용자의 주제, 목적, 대상 사용자, 원하는 스타일을 정리한다.
2. 첨부 이미지가 있으면 레이아웃, 여백, 밀도, 시각적 균형만 참고하고 그대로 복제하지 않는다.
3. `html-builder` agent로 `index.html`만 생성하거나 수정한다.
4. 구조는 먼저 `nav`, `hero`, 핵심 섹션들, `footer` 순서로 잡는다.
5. CSS는 `<style>` 안에 작성하고, 어두운 테마와 카드 UI, hover animation, 반응형 규칙을 넣는다.
6. JS가 필요하면 `<script>` 안에 최소 기능만 넣는다.
7. 단순 더미 박스보다 실제적인 제목, 설명, 상태, 비교 정보, 안내 문구를 넣는다.

## 검증과 종료
- `index.html` 생성 또는 수정이 끝나면 PostToolUse hook이 자동으로 기본 구조를 검증하도록 둔다.
- 작업 종료 시 Stop hook이 자동 테스트와 auto commit을 수행하도록 둔다.
- hooks는 직접 호출하지 않는다.
- 검증은 `test-runner` agent가 아니라 이미 구성된 hooks가 담당한다.
- 브라우저 실행이 필요하면 정적 결과와 미검증 항목을 분리해 보고한다.

## 완료 보고
- 생성 또는 수정한 파일 경로를 적는다.
- 반영한 주요 섹션을 적는다.
- 브라우저 실행 방법을 짧게 적는다.
- PostToolUse hook 로그 확인 여부를 적는다.
- Stop hook auto commit 결과 또는 추가 확인 필요 여부를 적는다.
- `git push`를 실행하지 않았는지 적는다.

## 제한
- `~/.codex`를 수정하지 않는다.
- `.git/hooks`를 수정하지 않는다.
- `.claude`를 수정하지 않는다.
- 프로젝트 밖 파일을 수정하지 않는다.
- `git push`는 실행하지 않는다.
- remote나 branch를 변경하지 않는다.

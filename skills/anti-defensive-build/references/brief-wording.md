# Brief wording that does not get amplified

For task briefs, plans, AGENTS.md / CLAUDE.md and review orders. Adapted from qq101251/anti-overdefense `references/writing-rules.md` (MIT), with Korean forms added.

Recent models read instructions literally. "Consider every case" is not taken as emphasis; the worker really tries to cover every case.

| Wording that invites over-building | Write instead |
|---|---|
| 견고하게, 모든 예외를 처리 / must be robust, handle every error | 사용자가 실제로 만나는 오류에는 할 일을 알려 주는 메시지를 낸다. 나머지 오류는 감싸지 않고 올려 보낸다 |
| 철저히 검증, 증거 첨부 / thorough evidence | 테스트 출력을 붙인다. 화면이 바뀌었으면 캡처 한 장 |
| 빠짐없이, 누락 없이 / miss nothing | 막을 것은 이 다섯뿐: 데이터 손실, 권한 밖 접근, 비밀 유출, 중복 전달, 주 흐름 고장 |
| 보수적으로, 안전하게 / conservative, safe | 나중에 바꿀 수 있는 가장 단순한 쪽을 고른다. 되돌릴 수 없는 일만 먼저 묻는다 |
| 불확실하면 중단 / stop when unsure | 로컬 동작은 다시 실행하면 된다. 반복하면 안 되는 전달만 멈춘다 |
| 실행 전 항상 확인 / always confirm | 정해진 것은 그대로 한다. 삭제, 배포, 외부 전송 전에만 확인한다 |
| 호환성 유지 / keep compatibility | X와 Y만 호환한다. 그 밖은 호환하지 않아도 된다 |
| 계약을 반드시 지킬 것 / must honour the contract | 완료 조건: <항목>. 이 밖의 검사는 하지 않아도 된다 |

## Principles

1. State the consequence, not the volume. "여기서 틀리면 같은 prompt가 두 번 전달된다" works better than "매우 주의".
2. Give every requirement an end point: what counts as done.
3. Grant permission to skip. Workers rarely drop a step on their own.
4. Name the strict items instead of writing "중요한 곳은 엄격하게".
5. When two rules disagree, say which one wins. Faced with a conflict, a worker satisfies both, which doubles the defenses.
6. Requested verification (pin tests for a refactor, a release gate) is the work. Say so, and say where it ends.

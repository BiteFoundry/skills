# 실제 실행 기록과 v0.3 후보

v0.2를 Linear 터미널 클라이언트에 실제로 두 번 돌리고 정리한 기록이다. 설계 배경과 측정 계획은 `DESIGN.md`에 있다. 이 문서는 그 뒤에 일어난 일을 적는다.

## 실행 기록

| 실행 | 대상 | 토큰 | 도구 호출 | 시간 | 보고된 이슈 |
|---|---|---|---|---|---|
| run1 | Linear 0.3.0 | 165,032 | 95 | 약 15분 | 10 |
| run2 | Linear 0.4.0 | 159,905 | 93 | 약 13분 | 10 |

- 두 실행 모두 서브에이전트(Claude Opus 계열)가 skill을 읽고 수행했다. 각 실행에 준 지시는 아래 "브리프 예시"와 같다.
- run2에게는 run1의 결과를 보여 주지 않았다. 두 실행의 결과가 겹치는 정도로 일관성을 재려는 것이다.

## 측정 결과 (측정 계획 기준)

**1. 비용:** 실행 한 번에 토큰 약 16만, 도구 호출 약 95번, 13~15분이 든다.

**2. 정확도(오너 분류):** 아직 하지 않았다. 오너가 이슈마다 "고칠 것 / 사소함 / 가짜·과장"으로 나누면 채운다.

**3. 일관성:** run2는 run1의 이슈 10개 중 무엇을 다시 찾았나?

| 결과 | 개수 | 내용 |
|---|---|---|
| 이슈 목록에 다시 올림 | 7 | 이슈 1, 2, 4, 5, 6, 7, 8 |
| 본문에만 언급 | 2 | MCP 응답 크기(잘림은 시험 안 함), `docs/` 누락("테스트 못 함"에 적음) |
| 놓침 | 1 | 상태를 바꾸고 0.1초 안에 종료하면 변경이 사라짐. 0.4.0에서도 직접 재현됐으니 run2가 놓친 것이다 |

- **심각도는 흔들린다.** 다시 찾은 7개 중 4개의 등급이 바뀌었다(2개 올라가고 2개 내려감). 문제를 찾는 것은 꽤 일관되지만 등급은 참고용이다.
- **새로 찾은 것도 있다.** run2는 run1이 보지 않은 화면에서 새 이슈 3개를 찾았다.
- **놓친 이유:** 타이밍에 따라 나타나는 문제는 시나리오에 타이밍을 적어 두지 않으면 실행에 따라 잡히기도 하고 안 잡히기도 한다.

**4. 기준선 비교:** 아직 하지 않았다. skill 없이 짧은 지시("최대 10개, 적으면 적은 대로")만 준 에이전트로 1회 돌리는 계획이다.

## v0.3 후보 (두 실행에서 드러난 skill 문제)

"실행"은 그 문제를 겪은 실행이다. 둘 다 겪은 것이 우선이다.

| # | 문제 | 실행 | 고칠 방향 |
|---|---|---|---|
| 1 | `run_fresh`와 `tui_start`가 항상 빈 홈을 써서, 이미 로그인된 테스트 계정으로는 돌릴 수 없다 | 둘 다 | 실제 홈 모드(예: `tui_start_real`)를 추가하고 언제 쓰는지 적는다 |
| 2 | Setup 예시가 `cd "$WORK"` 뒤에 `scripts/mcp_call.py`를 상대 경로로 부른다 | 둘 다 | 스킬 폴더 절대 경로(`$SKILL_DIR/scripts/...`)를 쓴다 |
| 3 | `mcp_call.py --call`이 응답을 4,000자에서 잘라, 큰 응답을 분석할 수 없다 | 둘 다 | `--out <파일>`로 전체 응답을 저장한다 |
| 4 | 응답 크기를 `content`와 `structuredContent`를 합쳐서 센다 | run2 | 두 크기를 따로 출력한다 |
| 5 | Newcomer의 "단계" 단위가 정해져 있지 않다 | 둘 다 | "의도를 가진 조작 한 번 = 1단계"로 정한다(run2 방식) |
| 6 | 보고서 형식에 Skeptic과 Small terminal 결과를 둘 자리가 없다. 작업이 없는 Skeptic에는 심각도 기준도 없다 | 둘 다 | 보고서에 두 칸을 추가하고, Skeptic의 심각도 기준을 정한다 |
| 7 | 첫 실행을 볼 수 없을 때(이미 로그인됨) Newcomer의 시작점 규칙이 없다 | run1 | "로그인 화면은 빈 홈에서 보기만 하고, Newcomer는 로그인 직후부터 센다"(run2 방식) |
| 8 | Breaker의 "작업 중 Ctrl+C"에 타이밍 기준이 없다 | run1이 찾고 run2가 놓침 | "저장 직후 0.1초 안에 종료"를 시나리오로 넣는다 |
| 9 | 창 크기 변경 뒤 다시 그리지 않을 때, tmux 탓인지 앱 탓인지 가르는 절차가 없다 | 둘 다 | "키 하나를 보내서 복구되면 앱이 크기 변경에 반응하지 않는 것"이라고 적는다 |
| 10 | 스크롤되는 오버레이(도움말)를 한 번에 캡처할 방법이 없다 | run1 | 스크롤하며 캡처하는 헬퍼나 방법을 적는다 |
| 11 | 마우스 입력 헬퍼가 없어 드래그 앤 드롭과 클릭을 시험할 수 없다 | 둘 다 | 헬퍼를 넣거나, 범위 밖이라고 적는다 |
| 12 | `NO_COLOR`일 때 `.ansi`에서 무엇을 문제로 볼지 기준이 없다 | run2 | "색 코드(30~37, 38;5 등)만 문제, 굵게와 반전은 정상"으로 정한다 |
| 13 | "소스 코드를 읽지 말 것"이 패키지 메타데이터(`package.json`)까지 포함하는지 불분명하다 | run1 | 허용 범위를 적는다 |
| 14 | 서브에이전트로 돌리면 보고서 파일을 쓸 수 없고, 저장 위치도 정해져 있지 않다 | 둘 다 | "보고서는 답장으로 돌려주고 호출자가 저장한다"고 적는다 |
| 15 | CLI와 MCP의 JSON 응답 캡처에 계정 이메일 같은 개인 정보가 남는다 | 실행 후 확인 | 캡처 폴더를 넘길 때 주의하라고 적거나, 저장 전에 가린다 |

## 브리프 예시 (v0.2로 바로 쓸 때)

v0.2에는 위 1, 2, 7번이 반영되지 않았다. 그래서 실제 계정으로 돌릴 때는 브리프에 아래 내용을 넣어야 한다. 아래는 run2에 준 지시를 일반화한 것이다. `<...>`를 채워 쓴다.

```text
Goal: Run the dogfood skill at <SKILL_DIR>/SKILL.md once, end to end, on <app> <version>, and write the report it asks for.

Read <SKILL_DIR>/SKILL.md first and follow it, with the owner decisions below taking precedence over it.

The app: <absolute path to the binary> (`<app> --version` prints `<version>`). Its README, which is what npm users see, is <absolute path to the installed README>.

Owner decisions for this run (they override SKILL.md where they differ):
- Run the jobs in the real home, not an isolated one. The owner is already signed in, and an isolated run cannot see that login. So for the jobs do NOT use `tui_start` or `run_fresh`. Start the TUI like this instead:
  `. <SKILL_DIR>/scripts/tui.sh`
  `tmux new-session -d -s dog -x 120 -y 40 -- sh -c '<binary>; printf "\n[exit %d]\n" $?; sleep 3600'`
  For the agent persona run `python3 <SKILL_DIR>/scripts/mcp_call.py --cmd "<binary> mcp" ...`. Use absolute paths for the scripts.
- Sign-in screen: you may look at it by starting the TUI with `tui_start` and an empty home inside the work folder. Look only: do not sign in there, do not paste or type any key. Do not sign out of, or change, the real login.
- Test workspace: "<workspace>". Writes are allowed there. Confirm with `<app> whoami --json` that the organization is "<workspace>" before the first write; if it is not, do read-only jobs only. Do not quote email addresses in the report.
- The 3 jobs: (1) ... (2) ... (3) .... Every item you create has a title starting with "[dogfood]". Only change items you created. When you are done, archive every "[dogfood]" item you created.
- Treat the Newcomer as someone who has just signed in and starts from the main screen.
- Minimum supported terminal size is 60x20.

Rules that stay as SKILL.md says: you are a user, not a developer. Do not read any source code. Use only the README above, `--help`, the screen and error messages. Do not paste or print any API key, and do not capture a screen showing one.

Work folder: <absolute path>/runN/ (put captures in runN/out/).

Size: this is a test run, not a code change. Don't: write helper tools beyond small shell loops, fix anything in the app or the skill, pad the issue list, or test anything outside the 5 personas.

You cannot write report.md yourself if the harness stops you; in that case return the full report text in your reply.

Done when: the report exists in the SKILL.md report format (in Korean), every issue cites a capture file that exists, the "[dogfood]" items are archived, and all tmux sessions you started are stopped.

Add at the end of the report a short section "skill 자체에 대한 메모": where SKILL.md or the helper scripts were unclear, wrong, or got in your way, one line each.
```

## 실행 뒤 호출자가 확인한 것
- 보고서가 인용한 캡처 파일이 모두 있는지 확인한다(run1 66개, run2 43개, 모두 있었다).
- 캡처에 API 키 패턴이 없는지 확인한다(`lin_api_...`, 둘 다 0건).
- tmux 세션이 남아 있지 않은지 확인한다(`tmux ls`).
- 테스트로 만든 항목이 보관됐는지 확인한다.

## v0.4 반영 (2026-12-03 — 9개 앱 실사용 결함 역반영)

v0.3까지 통과했지만 실사용에서 드러난 4가지 사각지대를 추가했다.

1. **드래그 선택 유지 & 스크롤 중 선택 (`tui_drag`, `tui_drag_scroll`)**: `tui.sh`에 SGR 1006 드래그/드래그+휠 헬퍼를 추가하고, 마우스를 뗀 직후 하이라이트가 사라지거나 스크롤로 올라간 본문이 잘리는 결함을 Breaker가 검증하도록 보강.
2. **전수 힌트·어포던스 클릭 스윕**: 헤더/푸터의 모든 `[키]`·배지를 실제 `tui_click`으로 눌러 클릭 불가 힌트(`T Theme`)와 빈/무관 동작 버튼(`[H: HTML]`)을 적발.
3. **Read vs Edit 시각 패리티 + CJK 마크다운 픽스처**: `#`/`##`/`###` 헤딩 raw 누수와 `**한글**(괄호)` 같은 CJK 구두점 볼드 깨짐을 Breaker 마크다운 검증에 추가.
4. **쓰기/상태 토글 피드백 확인**: 읽음 처리·저장·전송 등 상태 변경 조작 뒤 화면 상태/배지/오류 피드백이 실제로 바뀌는지(조용한 무반응 적발) Newcomer에 추가.

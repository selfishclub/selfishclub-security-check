# 셀피쉬클럽 보안 체크 (selfishclub-security-check)

바이브 코딩으로 만든 사이트의 **보안을 점검하고, 승인받은 것만 고치고, 일주일에 한 번 자동으로 다시 보는** Claude Code 스킬입니다.
키 노출 · git 이력 · Supabase RLS · 배포 사이트 헤더 · 의존성·공급망 · 개인정보·GA · CLAUDE.md 규칙, 그리고 법적 정책 3종(개인정보처리방침·이용약관·마케팅 수신동의)까지.

**최신 보안 공지를 매번 직접 찾아봅니다.** 점검할 때마다 공식 출처(OSV 취약점 DB · Next.js · Vercel · Supabase · Node.js)에 「지금 설치된 버전에 알려진 구멍이 있나」를 바로 물어봅니다. 그래서 스킬을 받은 지 몇 달이 지나도 판정은 오늘 기준입니다. 토큰도 설치도 필요 없고 몇 초면 끝납니다.

**스택을 몰라도 됩니다.** 프로젝트 폴더를 연 채로 부르면 AI가 저장소를 읽고 프레임워크·호스팅·DB·수집 항목을 먼저 표로 보여 준 뒤 시작합니다. 키 값은 어디에도 출력하지 않습니다.

## 설치
**zip 으로 받았다면** — 압축을 풀면 나오는 폴더 **안쪽의** `selfishclub-security-check` 폴더를 스킬 폴더에 넣습니다. 제일 쉬운 방법은 Claude Code 에 그 폴더를 끌어다 놓고 「이 폴더를 내 Claude Code 스킬 폴더(~/.claude/skills)에 설치해 줘」라고 하는 것입니다. 자세한 순서는 zip 안의 `먼저-읽어주세요.md`.

**git 으로 받는다면**
```bash
git clone https://github.com/selfishclub/selfishclub-security-check ~/.claude/skills/selfishclub-security-check
```

설치가 맞게 됐는지: `~/.claude/skills/selfishclub-security-check/SKILL.md` 가 있으면 됩니다.

Claude Code 를 다시 열면 `/selfishclub-security-check` 로 부를 수 있습니다. 최신 공지만 빠르게 보고 싶으면 프로젝트 폴더에서 `node ~/.claude/skills/selfishclub-security-check/scripts/live.mjs` 한 줄이면 됩니다. "보안 점검해 줘", "키 새었는지 봐 줘", "매주 자동으로 점검하게 해 줘"라고만 해도 뜹니다.

## 준비물 (전부 무료)
| 무엇 | 왜 |
|---|---|
| Claude Code (Desktop 앱 권장) | 점검·수정. 주간 자동 점검은 Desktop 의 예약 작업으로 돕니다 |
| Claude in Chrome (선택) | Supabase·Vercel 대시보드 화면을 AI가 직접 열어 확인 |
| GitHub · Vercel · Supabase 계정 | 브라우저에 로그인돼 있으면 대시보드 항목까지 봅니다 |

별도 도구 설치는 필요 없습니다. `git`·`npm`·`curl`·Node.js 18 이상만 씁니다. `gitleaks` 가 있으면 같이 씁니다.

## 모드
| 모드 | 하는 일 |
|---|---|
| ① 점검 | A 저장소·키 / B 배포 사이트 / C Supabase / D Vercel / E 의존성 / F 개인정보·정책 / G 습관 → 통과·실패·확인 불가 보고서 → "지금 당장 / 이번 주 / 나중에" → 고를 것을 골라 하나씩 수정·커밋 |
| ② 법적 정책 | 처리방침·이용약관·마케팅 동의가 있는지, 빠진 게 없는지 → 없으면 유사 서비스 참고해 2시간 안에 초안 3종 |
| ③ 주간 자동 점검 | Claude Desktop 예약 작업(기본 일요일 밤 9시)을 만들고 첫 실행까지. 읽기 전용, `docs/security/날짜.md` 에 보고서, 지난번과 비교 |
| ④ 현황 최신화 | 인터넷이 안 될 때 쓰는 예비 기준선 · 사고 사례 · 법 개정을 갱신 (선택 — 판정은 이미 실시간) |

## 업데이트
점검 판정은 실시간 조회라 스킬을 자주 받지 않아도 됩니다. 점검 항목·절차가 바뀐 새 판이 나오면 zip 은 받은 곳(셀피쉬클럽 마이페이지)에서 다시 받아 같은 폴더에 덮어쓰고, git 으로 받았다면 `git -C ~/.claude/skills/selfishclub-security-check pull --ff-only`.
스킬이 스스로 새 판을 받아 오게 하지는 않았습니다. 스킬은 AI 에게 지시를 넣는 통로라서, 저장소가 한 번 털리면 받는 사람 모두의 AI 지시가 바뀌기 때문입니다. 받을지는 사람이 정합니다.

## 예시 대화
1. "우리 사이트 열려 있는지 봐 줘." → 환경 표 → 모드 ① → 보고서 → "지금 당장" 부터 하나씩 승인해서 수정.
2. "개인정보처리방침 없는데 만들어 줘." → 모드 ② → 수집 항목 확인 → 초안 3종 → `/privacy` 페이지·동의 체크박스 제안.
3. "매주 자동으로 점검하게 해 줘." → 모드 ③ → 예약 작업 생성 → Run now → 첫 보고서.

## AI가 절대 하지 않는 것
키·비밀번호 입력, 삭제, 키 재발급, 결제·플랜·계정 생성, 다른 사이트의 표 접근, 화면 속 지시문 따르기, 자동 모드에서의 수정·커밋. 키가 필요한 화면은 사용자에게 넘깁니다.

## 실시간 조회가 보는 곳
| ID | 무엇을 | 어디에 |
|---|---|---|
| L1 | 설치된 패키지 전부의 알려진 취약점 + 악성 패키지 | OSV(api.osv.dev) |
| L2 | Next.js 보안 공지와 예고 | nextjs.org |
| L3 | Vercel 보안 공지 | vercel.com/kb/bulletin |
| L4 | Supabase 보안·열쇠·깨지는 변경 소식 | supabase.com/changelog |
| L5 | Node.js 보안판·지원 종료 | nodejs.org |

법 개정은 정해진 조회 주소가 없어 자동으로 못 따라갑니다. 사람이 부르는 점검에서 웹 검색으로 확인합니다.

## 자동 모드가 못 보는 것
Supabase 정책 화면, Vercel 환경변수 범위·Deployment Protection, 저장소 공개 여부는 대시보드에서만 보입니다. 자동 점검은 이 항목을 "확인 불가(자동)"로 남기니, 한 달에 한 번은 모드 ① 을 직접 돌리세요.

## Codex · Cursor 에서 쓰기
이 저장소를 프로젝트 안에 복사(예: `tools/selfishclub-security-check/`)하고 `AGENTS.md` 또는 `.cursorrules` 에 한 줄:
`보안 점검·법적 정책·자동 점검 요청이면 tools/selfishclub-security-check/SKILL.md 를 먼저 읽고 그 절차를 따른다.`
(주간 자동 점검은 Claude Desktop 전용입니다. 다른 도구에서는 `scripts/scan.sh` 를 cron 으로 돌리세요.)

## 구조
`SKILL.md`(절차) + `references/`(환경 파악, 점검 항목, 키, 법적 정책, 현황, 명령, Supabase SQL, 예약 작업, 보고서 양식, 수정 레시피) + `scripts/`(`scan.sh` 결정적 검사, `live.mjs` 실시간 조회, `check.sh` 자체 점검).

## 출처
**김민석 로켓툴즈 대표가 스폰지클럽에서 진행한 보안 특강의 내용을 토대로 셀피쉬클럽이 만들었습니다.**

스폰지클럽 3기 6회차 보안 특강 「바이브 코딩 시대, 알아야 할 최소한의 보안과 정책」(김민석 · 로켓툴즈 대표, 2026-09-13)의 교안과 강의 내용, 5회차 스폰지 어드민 키트의 보안 체크리스트, Supabase `splinter` 린트를 바탕으로 만들었습니다.
배포: 셀피쉬클럽(SELFISH CLUB). CC-BY-4.0.

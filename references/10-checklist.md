# 10 · 점검 항목 — 영역 A~G

항목마다 **확인 방법 · 판정 · 왜 · 고치는 법 · [자동]** 을 적는다. `[자동 O]` 는 자동 모드(읽기 전용, 브라우저 없음)에서도 돌릴 수 있는 항목, `[자동 X]` 는 대시보드나 사용자 답이 필요해 자동 모드에서 "확인 불가(자동)"로 남기는 항목. 명령은 `20-commands.md` 에 ID 별로 있다. 고치는 법의 R 번호는 `50-fix-recipes.md`.

점검 중에는 아무것도 바꾸지 않는다. 판정은 **통과 / 실패 / 확인 불가 / 해당 없음** 넷이다. "해당 없음"은 항목의 전제 자체가 없을 때만(서버 라우트 없음, 업로드 없음, LLM 호출 없음, 커스텀 도메인 없음) 쓰고 통과로 세지 않는다.

## A. 저장소와 키

| ID | 항목 | 확인 | 실패 판정 | 왜 위험한가 | 고치는 법 | 자동 |
|---|---|---|---|---|---|---|
| A1 | `.env*`, `.claude/settings.local.json`, `.vercel/`, `.cursor/mcp.json` 이 `.gitignore` 에 있고 추적되지 않는다 | `git ls-files` + `.gitignore` 내용 | 하나라도 추적 중이거나 gitignore 에 없음 | 커밋 한 번이면 키가 원격 이력에 남는다. Claude Code 설정 파일에 키가 평문으로 기록되기도 한다 | R1 | O |
| A2 | 소스 코드에 키 값이 직접 적혀 있지 않다 | `11-keys.md` B 절 정규식으로 src/app/lib grep | 매치가 있고 공개값(`sb_publishable_`, `G-`, `pk_`)이 아님 | `.gitignore` 를 아무리 잘 해도 그 파일이 커밋되는 순간 노출 | R2 → 재발급은 사용자 | O |
| A3 | git 이력 전체에 키가 들어간 적이 없다 | `git log --all -p` grep | 과거 커밋에 매치 | 지워도 이미 복제된 곳에 남는다 → **재발급이 답** | 사용자: 재발급(11-keys C) · AI: R2 | O |
| A4 | 브라우저 노출 변수(`NEXT_PUBLIC_`, `VITE_`, `REACT_APP_`)에 비밀값 이름이 없다 | 변수 이름 목록 | `NEXT_PUBLIC_SUPABASE_SERVICE_ROLE_KEY` 같은 이름 | 그 접두사는 번들에 그대로 들어간다 | 변수 이름 변경 + 재배포(사용자가 값 입력) | O |
| A5 | `.env.example` 이 있고 값은 비어 있다 | 파일 존재 + 값 패턴 | 없음, 또는 실제 값이 들어 있음 | 팀원·미래의 나에게 필요한 변수 이름을 안전하게 전달하는 유일한 방법 | R1 | O |
| A6 | README·주석·docs·이슈에 키 값이 없다 | 정규식 grep (md, txt, 주석) | 매치 | 문서는 검색·복사가 쉬워 코드보다 더 잘 샌다 | R2 | O |
| A7 | 서버 전용 Supabase 클라이언트가 브라우저 코드에서 import 되지 않는다 | `SERVICE_ROLE`·`SECRET_KEY` 를 읽는 파일 → 그 파일을 import 하는 파일에 `"use client"` 또는 components/ 경로 | 있음 | 서버 키가 번들에 실린다 | 서버 전용 파일로 분리(`server-only`) | O |

## B. 배포된 사이트 (공개 주소로 curl — 읽기 요청만)

공개 주소를 모르면 B1·B2·B4·B6·B8 은 "확인 불가" — **아직 배포 전**이면(사용자 답) "해당 없음(배포 전)"으로 적어 확인 불가 수를 부풀리지 않는다. 대신 아래 **코드판(B3c·B5c·B7c)** 은 주소가 없어도 저장소로 본다. 요청은 GET·HEAD·OPTIONS 와 **빈 POST 한 번**까지만. 실제 데이터를 넣는 요청은 보내지 않는다.

| ID | 항목 | 확인 | 실패 판정 | 왜 | 고치는 법 | 자동 |
|---|---|---|---|---|---|---|
| B1 | 배포된 JS 번들에 서버 전용 키가 없다 | 첫 페이지 HTML 의 `/_next/static/` 스크립트를 받아 정규식 grep | `sb_secret_`·service_role 이름·JWT(anon 이 아닌 것) 매치 | 누구나 소스 보기로 가져간다 | A4·A7 조치 + **재발급** | O |
| B2 | 보안 헤더가 있다: `X-Content-Type-Options: nosniff`, `X-Frame-Options` 또는 CSP `frame-ancestors`, `Referrer-Policy`, `Strict-Transport-Security` | `curl -sI` | 셋 이상 없음 → 실패, 하나 없음 → 이번 주 | 클릭재킹·MIME 스니핑·리퍼러 유출 | R5 | O |
| B3 | 어드민·관리 경로가 인증 없이 열리지 않는다 | `/admin`, `/tools`, `/dashboard`, `/api/admin` 을 GET → 상태 코드 | 200 + 관리 화면 내용 | 신청자 명단이 통째로 | R12 어드민 인증 | O |
| B4 | 비밀 파일이 서빙되지 않는다 | `/.env`, `/.env.local`, `/.git/HEAD`, `/.git/config` → 404 | 200 | 정적 호스팅 설정 실수로 실제로 자주 샌다 | 호스팅 설정·`public/` 정리 | O |
| B5 | 공개 쓰기 API 가 빈 요청을 거절한다 | 신청·문의 라우트에 빈 POST 1회 → 400/422, GET → 405 | 200 또는 500 | 검증 없는 라우트는 스팸·SQL 주입·용량 폭탄의 입구 | R6 | O |
| B6 | 리다이렉트가 외부 URL 로 열리지 않는다 | `/l/test?url=https://example.org`, `?next=//example.org` → 302 Location 이 외부가 아님 | 외부로 302 | 피싱 링크가 우리 도메인을 달고 나간다 | 목적지는 DB 에 저장된 주소 · 우리 도메인 경로만 허용 | O |
| B7 | 오류 응답에 스택·SQL·경로가 없다 | 존재하지 않는 API 경로, 잘못된 JSON POST → 본문 검사 | `at `, `node_modules`, `syntax error at` | 내부 구조가 공격 지도가 된다 | 에러 핸들러에서 일반 메시지만 | O |
| B3c | (코드판) 관리 화면 · 관리 API 코드에 로그인 확인이 있다 | `app/admin`·`app/dashboard`·`app/api/admin` 아래 page·route 파일과 `middleware.ts`/`proxy.ts` 에서 session·auth·cookies·requireAdmin 같은 확인을 grep (20-commands B3c) | 관리 경로가 있는데 파일에도 미들웨어에도 확인이 없음 → "실패(코드 기준)" | 배포하는 순간 명단이 열린다 | R12 | O |
| B5c | (코드판) 쓰기 라우트가 받은 값을 검사한 뒤 저장한다 | POST 핸들러에서 `req.json()` 결과를 그대로 `.insert(`·`.update(` 에 넣는지 | 검사 없이 그대로 저장 → "실패(코드 기준)" | 아무 칸이나 넣을 수 있다(관리자 표시 칸 포함) | R6 | O |
| B7c | (코드판) 오류를 그대로 돌려주지 않는다 | `Response.json(…error…)`·`NextResponse.json(error)`·`err.message` 응답 grep | 있음 → "실패(코드 기준)" | DB 구조 · 표 이름이 응답에 실린다 | 일반 메시지만 돌려주고 자세한 건 서버 로그에 | O |
| B8 | robots: 어드민 경로가 색인되지 않는다 | `/robots.txt`, 어드민 HTML 의 `noindex` | 없음 | 검색엔진이 관리 화면을 노출 | R5 (헤더) | O |

## C. Supabase

`SUPABASE_URL` 과 anon(publishable) 키는 공개값이라 `.env.local` 에서 읽어 써도 된다. **service/secret 키는 읽지 않는다.** SQL 은 사용자 브라우저의 SQL Editor 에서 실행하고 화면을 읽는다(수동 모드).

| ID | 항목 | 확인 | 실패 판정 | 왜 | 고치는 법 | 자동 |
|---|---|---|---|---|---|---|
| C1 | public 스키마 모든 표에 RLS 가 켜져 있다 | `21-splinter.sql` §1 | 한 표라도 `relrowsecurity = false` | Lovable 170개 앱 사고의 원인. anon 키 하나로 전체 읽기·쓰기·삭제 | R3 | X(SQL) / **C5 로 대체 확인**. anon 키가 저장소에 없으면 마이그레이션 파일의 `enable row level security`·`revoke … from anon` 문장을 근거로 "통과(파일 기준)", **개인정보 칸이 있는 표에 그 문장이 없으면 "실패(파일 기준)"** — 대시보드 확인은 수동 점검으로 |
| C2 | 정책이 "누구나(true)"가 아니다 (SELECT 공개 읽기는 의도된 경우만) | §2 | INSERT/UPDATE/DELETE 에 `true` 정책 | RLS 켜고도 열려 있는 것 | 정책 재작성 | X |
| C3 | 정책 없는 표에 anon·authenticated 권한이 남아 있지 않다 | §3 | grant 잔존 | RLS 켜고 정책 없으면 원래 막히지만, 명시적 revoke 가 실수를 막는다 | R3 (revoke 포함) | X |
| C4 | SECURITY DEFINER 함수는 `search_path` 고정, anon 이 EXECUTE 못 한다 | §4 | 위반 | 함수가 RLS 우회 통로가 된다 | `revoke execute … from anon`, `set search_path` | X |
| C5 | **배포된 anon 키로 REST 를 직접 호출하면 데이터가 나오지 않는다** | 표마다 `GET /rest/v1/<표>?select=*&limit=1` → 401/403/`[]`. 빈 `POST` 1회 → 4xx | 행이 나옴 → **지금 당장** / POST 가 201 | 이게 곧 "열린 DB". 자동 모드에서 C1~C3 의 대체 증거 | R3 + 사용자: 노출 데이터 파악 | O (anon 키가 저장소에 없으면 확인 불가 — 서버 전용 설계라는 뜻이니 좋은 신호로 적는다. **단 A4·A7 이 실패면**(서버 키가 브라우저로 나감) 좋은 신호가 아니라 그 반대다) |
| C6 | Auth 를 안 쓰면 이메일 가입이 꺼져 있다. 쓰면 이메일 확인·비밀번호 규칙이 있다 | 대시보드 Authentication → Providers | 안 쓰는데 켜짐 | 아무나 계정을 만들어 authenticated 정책을 탄다 | 대시보드에서 끔(사용자) | X |
| C7 | Storage 버킷이 public 이면 그 안에 개인정보가 없다 | 대시보드 Storage · `21-splinter.sql` §5 | public 버킷에 신청서·사진 | URL 만 알면 전부 열람 | 버킷 private + signed URL | X |
| C8 | 프로젝트를 공유하면 이 사이트 표에 접두사가 있고, 다른 접두사 표를 코드가 만지지 않는다 | 코드의 `from('…')` 목록 | 접두사 섞임 | 남의 사이트 데이터를 지운 사고(2026 스폰지클럽 실습) | 접두사 규칙 + CLAUDE.md(R7) | O |
| C9 | 백업 방법이 있다 (무료 플랜은 자동 백업 없음) | 사용자에게 묻거나 README | 없음 | 실수 한 번이 복구 불가 | 주기적 pg_dump/CSV 내보내기 — "나중에" | X |
| C10 | Security Advisor 에 ERROR 급이 0 | 대시보드 Advisors → Security | ERROR 있음 | Supabase 가 공식으로 잡아 주는 것부터 | 각 항목 링크대로 | X |
| C11 | 구 `anon`/`service_role` JWT 대신 `sb_publishable_`/`sb_secret_` 신키를 쓴다 | `.env.local` 값의 앞 3자만(`eyJ` = 구, `sb_` = 신) | 구 키 | 2026년 말 폐지 예정. 신키는 대시보드에서 개별 회수 가능 | 대시보드에서 신키 발급 → 변수 교체(사용자) — "나중에" | O |

## D. Vercel (대시보드)

전부 [자동 X]. 수동 모드에서 Claude in Chrome 으로 사용자 브라우저에서 화면을 열어 확인하고 스크린샷을 남긴다. 값은 화면에서 읽지 않는다.

| ID | 항목 | 확인 | 실패 판정 | 왜 | 고치는 법 |
|---|---|---|---|---|---|
| D1 | 비밀 환경변수가 **Sensitive** 이고 **Production 에만** 있다 | Settings → Environment Variables | 서버 키가 Preview·Development 에도, 또는 Plain | 2026-04 Vercel 침해에서 Sensitive 아닌 값만 유출됐다. Preview 는 누구나 여는 주소 | 사용자: 타입·범위 변경 후 재배포 |
| D2 | Preview 배포에서 실제 DB 에 쓰기가 되지 않거나 Deployment Protection 이 켜져 있다 | Settings → Deployment Protection + D1 | Preview 가 Production 키를 씀 | 테스트 링크가 운영 데이터를 오염 | Protection 켜기 또는 Preview 용 별도 키 |
| D3 | Cron Job 라우트가 `CRON_SECRET` 을 검사한다 | 배포 주소의 cron 라우트에 가짜 Bearer 로 GET → 401/403 이어야 함 (20-commands B9) [자동 O]. 코드의 "시크릿이 있으면 검사" 구조는 변수 미설정이면 무방비 | 200 | 아무나 호출해 작업을 반복 실행 | `CRON_SECRET` 설정(사용자) + 없으면 거부하는 코드 |
| D4 | 빌드·런타임 로그에 키·개인정보가 찍힌 적이 없다 | Deployments → 최근 로그 + 코드의 `console.log(req.body)` [코드 부분 자동 O] | 본문·연락처 로그 | 로그는 팀 전체·연동 도구에 보인다 | 로그 마스킹 |
| D5 | 연결된 OAuth 앱·통합이 지금 쓰는 것뿐이다 | Settings → Integrations | 안 쓰는 통합 | 2026-04 침해 경로 | 사용자: 해제 |
| D6 | 커스텀 도메인이면 `vercel.app` 주소도 같은 앱이므로 어드민 보호가 두 주소 모두에 적용된다 | B3 를 두 주소로 [자동 O] | 한쪽만 보호 | 우회 주소 | 라우트 단위 보호 |
| D7 | Deployment Protection 이 최소 Standard 이고, **보호 우회 토큰**(Protection Bypass for Automation)·공유 링크가 지금 쓰는 것뿐이며 2026-04 사건 뒤 재발급됐다 | Settings → Deployment Protection | 꺼짐 / 안 쓰는 토큰 · 재발급 안 함 | 우회 토큰이 새면 보호가 없는 것과 같다. Vercel 10-16 종결 공지의 권고 | 사용자: 켜기 · 토큰 재발급 |

## E. 의존성·공급망

| ID | 항목 | 확인 | 실패 판정 | 왜 | 고치는 법 | 자동 |
|---|---|---|---|---|---|---|
| E1 | 설치된 패키지 전부에 알려진 high/critical 취약점이 없다 | **live.mjs L1**(OSV — 간접 의존성까지). 실패하면 `npm audit --json` | 있음. 단 권고문의 「영향받는 조건」(특정 플러그인 · 기능)을 우리 코드가 안 쓰면 근거(경로:줄)와 함께 한 단계 낮춘다 | 알려진 취약점은 스캐너가 먼저 찾는다 | `npm audit fix` 는 승인 뒤(R4). 로그인 · 결제 라이브러리는 배포 후 실계정 확인까지 | O |
| E2 | lockfile 이 커밋돼 있다 | `git ls-files package-lock.json …` | 없음 | 배포마다 다른 버전이 설치돼 공급망 공격 창이 열린다 | lockfile 커밋 | O |
| E3 | 프레임워크(next 등)에 걸린 권고가 없다 | **live.mjs L1** 의 next 줄 + L2 예고. 오프라인이면 `scan.sh` E3(13-latest 예비 기준선) | 권고 있음 / 오프라인이면 예비 기준선 미달 | Next.js 월간 보안 릴리스 — 2026 하반기만 RCE 급 Critical 5건 | R4 (`npm install next@<L1 의 고친 버전 중 같은 메이저>`) | O |
| E4 | 최근 추가된 패키지가 실제로 존재하고 관리되는 패키지다 | 최근 30일 `package.json` diff 의 새 이름 → npm registry 조회: 주간 다운로드·마지막 배포·저장소 | 다운로드 극소·저장소 없음·이름이 유명 패키지와 한 글자 차이 | 슬롭스쿼팅 — AI 가 지어낸 이름을 공격자가 선점 | 제거 후 정품으로 교체 | O |
| E5 | 설치 시 스크립트(`postinstall` 등)를 가진 의존성이 목록화돼 있고 이유를 안다 | `npm query ':attr(scripts,[postinstall])'` | 낯선 패키지의 postinstall | Shai-Hulud 웜의 전파 경로 | `.npmrc` `ignore-scripts=true` 검토 — "나중에" | O |
| E6 | 파일 업로드가 있으면 크기·형식 제한과 저장 위치 공개 범위가 있다 | 업로드 라우트 코드 | 제한 없음 | 저장소 폭탄·악성 파일 | 제한 추가 | O |
| E7 | 악성 패키지(OSV `MAL-`)가 lockfile 에 없다 | **live.mjs L1** | 하나라도 → **지금 당장** | 웜은 설치한 컴퓨터 · CI 의 npm · GitHub · 클라우드 토큰을 훔쳐 간다. 출처 증명(provenance)이 붙은 채 퍼진 사례도 있다 | 사용자: 그 컴퓨터 · CI 의 토큰 전부 재발급 · AI: 승인 뒤 깨끗한 버전으로 고정 | O |
| E8 | Node.js 가 쓰는 계열의 최신 보안판이고 지원 종료 전이다 | **live.mjs L5** + `engines.node`·`.nvmrc`. 배포 서버 값은 Vercel Project Settings → Node.js Version | 보안판에 뒤처짐 / 지원 종료 | 2026-10 Brotli 해제 RCE 처럼 런타임 자체 구멍 | 이 컴퓨터: 새 버전 설치(사용자) · 배포: engines.node 또는 대시보드 | O(이 컴퓨터 · 파일) |

## F. 개인정보·GA·정책

| ID | 항목 | 확인 | 실패 판정 | 왜 | 고치는 법 | 자동 |
|---|---|---|---|---|---|---|
| F1 | 수집 항목이 목적에 필요한 최소다 | 폼 필드 vs 표 컬럼 vs 실제 사용처 | 쓰지 않는 주소·생년월일 등을 받음 | 개인정보보호법 최소수집. 안 받으면 샐 것도 없다 | 필드 제거 — 사용자 결정 | O(목록) |
| F2 | 동의 체크박스가 기본 해제, 필수(약관·개인정보)와 선택(광고)이 분리, 동의 시각·문구 버전이 저장된다 | 폼 코드 `defaultChecked`, 스키마의 `consent_at`/`consent_version` | 기본 체크, 일괄 동의, 시각 미저장 | 2년 재확인 의무의 기준점이 없다 | 12-legal + 스키마 컬럼 | O |
| F3 | 개인정보처리방침 페이지가 있고 수집 항목·목적·보관 기간·수탁자(Vercel·Supabase·발송사)·**국외 이전**·책임자가 적혀 있다 | 페이지 본문 grep | 없거나 국외 이전·책임자 누락 | 개인정보보호법 §30 의무. 국외 이전은 바이브 코딩 스택의 가장 흔한 누락 | 모드 ② | O(존재·키워드) |
| F4 | 테스트로 넣은 신청 데이터가 파악돼 있다. 로컬 폴백 저장소(`.local-data/*.json`, `data/*.json`, sqlite)에 개인정보 모양 데이터가 있으면 파일·건수·키 이름만 적는다 | DB 는 사용자에게 묻는다. 로컬 파일은 20-commands F4 (값은 읽지 않는다) | 모름 / 로컬 파일에 name·phone 키 | 가짜 데이터도 개인정보처럼 보이면 유출 사고. 로컬 파일은 노트북 분실 시 그대로 | 목록만 보고, 삭제는 사용자 | 부분(로컬 파일만) |
| F5 | GA 이벤트 파라미터에 이름·번호·이메일·토큰이 없다 | `gtag(`·`track(` 호출 전부 | 개인정보 필드 전달 | GA 약관 위반 + 제3자 제공 | 파라미터 제거 | O |
| F6 | 마케팅 발송이 있으면: "(광고)" 표기·수신거부 수단·야간(21~08시) 차단·2년 재확인 기준일 컬럼·발송 대행사가 전송자격인증 사업자 | 발송 코드·템플릿·스키마 + 사용자 답 | 하나라도 없음 | 정보통신망법 §50 — 2026년 개정으로 과징금 매출 6% | 12-legal 마케팅 절 | 발송 코드가 저장소에 없으면 확인 불가(자동). 있으면 "(광고)"·수신거부·야간 차단 grep 은 자동, 대행사 인증·재확인 운영은 사용자 답 |
| F7 | 서버 로그에 요청 본문·연락처를 찍지 않는다 | `console.log(req`, `console.log(body` | 있음 | D4 와 같음 | 마스킹 | O |
| F8 | 개인정보를 LLM API 로 보내는 코드가 있으면 필요한 필드만, 방침에 기재 | OpenAI/Anthropic 호출부의 입력 | 이름·연락처 통째로 전송 | 학습 방지 설정과 무관하게 제3자 제공 | 필드 축소 + 방침 기재 | O |

## G. 습관·설정

| ID | 항목 | 확인 | 실패 판정 | 왜 | 고치는 법 | 자동 |
|---|---|---|---|---|---|---|
| G1 | GitHub 저장소가 private 이다 (public 이면 의도된 것) | `gh repo view --json isPrivate` (gh 없으면 사용자에게) | public 인데 의도 아님 | 소스 유출. 단, public 은 GitHub 시크릿 스캐닝 무료 — 양쪽을 알려 준다 | 사용자: 설정 변경 | O(gh) |
| G2 | GitHub·Supabase·Vercel 계정에 2FA 가 켜져 있다 | 사용자에게 묻는다 | 아니오 | 키 유출과 계정 탈취는 다른 문제 | 사용자: 켜기 | X |
| G3 | `CLAUDE.md`(또는 AGENTS.md)에 보안 규칙이 있다: 키를 코드에 쓰지 않는다 · `.env` 커밋 금지 · 표 접두사 · 삭제·결제는 승인 | 파일 grep | 없음 | 매 세션 자동으로 읽히는 유일한 상시 지침. 강제는 아니지만 실수를 크게 줄인다 | R7 | O |
| G4 | `.claude/settings.local.json` 안에 키 값이 없다 | 정규식 grep (파일은 읽되 값은 출력 안 함) | 있음 | Claude Code 가 키를 평문 기록하는 경우가 있다 | 값 제거 + A1 | O |
| G5 | 주간 자동 점검이 설정돼 있고 `docs/security/` 에 최근 4주 내 보고서가 있다 | `ls docs/security`, Routines 목록(사용자) | 없음 | 강의 권고: 주 1회, 금·일 밤 | 모드 ③ | O(파일) |
| G6 | 되돌리기 어려운 작업(삭제·결제·이력 정리)이 AI 단독으로 실행된 흔적이 없다 | 최근 커밋 메시지·`git log --diff-filter=D` | 대량 삭제 커밋에 설명 없음 | 습관 항목 — "의심하고 재확인" | 변경계획 프롬프트 사용 권고 — "나중에" | O |
| G7 | 설치한 AI 스킬 · MCP 서버의 출처를 안다 | `~/.claude/skills`, `.claude/skills`, `.mcp.json`, `.cursor/mcp.json` 목록 + 각 스킬 폴더의 `git remote` + 스크립트 속 `curl … \| sh` · `base64 -d` · `eval` grep (20-commands G7) | 출처를 모르는 스킬 · MCP / 위험 패턴 | 스킬 · MCP 는 AI 에게 지시를 넣는 통로다. 공개 스킬 13% 에 치명 문제(2026 Snyk) | 사용자: 모르는 것 제거 · AI: 목록만 | O(목록) |

## 스택이 다를 때
Netlify → D 영역은 Site configuration → Environment variables·Deploy contexts 로 같은 뜻. Cloudflare Pages/Workers → `wrangler secret`. Firebase → C 영역은 `firestore.rules`·`storage.rules` 의 `if true` 검사. 서버 라우트 없는 정적 사이트 → B5~B7·D3 은 "해당 없음", 폼이 외부 서비스(Tally·Google Form)면 F 영역은 그 서비스의 설정 화면.

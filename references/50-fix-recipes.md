# 50 · 수정 레시피 — 승인받은 항목만, 레시피 하나 = 커밋 하나

보고서 뒤에 AskUserQuestion(다중 선택)으로 적용할 레시피를 고르게 한다. 고른 것만, 순서대로, 하나 끝날 때마다 `40-report-template.md` 의 수정 보고 + 커밋 + push. **재발급·삭제·대시보드 값 입력은 레시피에 없다** — 사용자가 한다.

## R1 · `.gitignore` 보강 + 추적 해제 (A1·A5)
```bash
cat >> .gitignore <<'EOF'

# secrets & tool state (selfishclub-security-check R1)
.env
.env.*
!.env.example
.claude/settings.local.json
.vercel
.cursor/mcp.json
EOF
git rm --cached -q .env .env.local .env.production .claude/settings.local.json 2>/dev/null; true
```
`.env.example` 이 없으면 `.env.local` 의 **이름만** 뽑아 만든다: `sed -E 's/=.*/=/' .env.local > .env.example`. 값이 남지 않았는지 `grep -cE '=[^ ]{8,}' .env.example` → 0 확인.
커밋: `보안: .env·도구 설정 파일 gitignore, .env.example 추가`
이력에 키가 있었다면(A3) 이 레시피는 **재발급 뒤에** 의미가 있다. 보고서에 그 순서를 적는다.

## R2 · 코드·문서에 박힌 키 값을 환경변수로 (A2·A6)
해당 줄을 `process.env.<이름>` 으로 바꾸고, 이름을 `.env.example` 에 추가한다. 값은 사용자가 `.env.local` 과 배포 환경변수에 넣는다(AI 는 값을 만지지 않는다). 문서의 값은 `<이름>` 으로 치환.
커밋: `보안: 하드코딩된 <서비스> 키를 환경변수로 이동`
**재발급 없이는 미완**이라고 보고서에 남긴다.

## R3 · RLS 켜기 + 권한 회수 (C1·C3·C5)
마이그레이션 **파일**로 만든다. 실제 DB 실행은 사용자가 SQL Editor 에서(또는 `supabase db push`) — AI 는 파일까지.
```sql
-- supabase/migrations/YYYYMMDD000001_rls_lockdown.sql
alter table public.<표> enable row level security;
revoke all on table public.<표> from anon, authenticated;
-- 이 표에 서버(secret 키)만 쓰면 여기서 끝. 브라우저가 읽어야 하면 최소 정책만:
-- create policy "<표>_read_own" on public.<표> for select to authenticated using (auth.uid() = user_id);
```
표마다 반복. 공개 읽기가 의도된 표(예: 공지)는 `for select to anon using (true)` 로 **읽기만**.
적용 뒤 C5 프로브를 다시 돌려 401/403/`[]` 확인.
커밋: `보안: <표 목록> RLS 활성화·anon 권한 회수 (마이그레이션 파일)`

## R4 · 의존성 업데이트 (E1·E3)
```bash
npm install next@<live.mjs L1 의 고친 버전 중 같은 메이저>     # 프레임워크 먼저 (오프라인이면 13-latest 예비 기준선)
npm install <패키지>@<버전>            # live.mjs L1 「올릴 버전」(알려진 취약점 0 을 확인한 버전). 버전이 고정(^ 없음)된 패키지도 이렇게 올린다
npm audit fix                          # --force 는 쓰지 않는다. 남는 것은 목록으로 보고
npm run build                          # 빌드가 깨지면 되돌리고 보고
```
커밋: `보안: next <구버전> → <신버전>, npm audit fix`

## R5 · 보안 헤더 + 어드민 noindex (B2·B8)
`next.config.(js|ts)`:
```js
async headers() {
  return [
    { source: '/(.*)', headers: [
      { key: 'X-Content-Type-Options', value: 'nosniff' },
      { key: 'X-Frame-Options', value: 'DENY' },
      { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
      { key: 'Strict-Transport-Security', value: 'max-age=63072000; includeSubDomains' },
    ]},
    { source: '/(admin|tools|dashboard)(.*)', headers: [
      { key: 'X-Robots-Tag', value: 'noindex, nofollow' },
    ]},
  ]
}
```
다른 스택: Netlify `_headers`, Cloudflare `_headers`, Express `helmet`.
커밋: `보안: 응답 헤더 4종 + 어드민 noindex`

## R6 · 공개 쓰기 API 입력 검사 + 속도 제한 + 허니팟 (B5)
라우트 맨 앞에: 메서드 검사(405) → 본문 크기 상한(예: 4KB) → 허용 필드만 추출(zod 등, 나머지 버림) → 길이·형식 → 허니팟 필드(`website`)가 채워졌으면 200 으로 조용히 무시 → IP 기준 10분 5회. 참고 구현은 .
커밋: `보안: <라우트> 입력 검사·속도 제한·허니팟`

## R7 · CLAUDE.md 보안 규칙 블록 (G3)
없으면 만들고, 있으면 아래 절을 덧붙인다.
```markdown
## 보안 규칙 (selfishclub-security-check)
- 키·비밀번호·토큰을 코드·문서·커밋 메시지에 쓰지 않는다. 값은 .env.local, 코드는 process.env.<이름>.
- .env*, .claude/settings.local.json, .vercel 은 커밋하지 않는다. 커밋 전 git diff --cached 로 확인.
- 키가 필요하면 값을 묻지 말고 변수 이름만 정한 뒤 사용자에게 .env.local 에 넣으라고 한다.
- Supabase 표는 만들자마자 RLS 를 켜고 anon 권한을 회수한다. 접두사 `<prefix>_` 가 아닌 표는 읽지도 쓰지도 않는다.
- 삭제·결제·이력 정리·키 재발급·배포 설정 변경은 사용자 승인 뒤에만.
- 처음 보는 패키지는 설치 전에 npm 에서 존재·다운로드·저장소를 확인한다.
- 개인정보(이름·연락처)를 로그·GA·LLM API 에 그대로 보내지 않는다.
```
커밋: `CLAUDE.md 보안 규칙 추가`

## R8 · 동의 기록 컬럼 (F2)
마이그레이션 파일:
```sql
alter table public.<신청표>
  add column if not exists privacy_agreed_at timestamptz,
  add column if not exists terms_agreed_at timestamptz,
  add column if not exists marketing_consent boolean default false,
  add column if not exists marketing_consent_at timestamptz,
  add column if not exists marketing_consent_channels text[],
  add column if not exists marketing_consent_version text;
```
폼 제출 라우트에서 채운다. `defaultChecked` 제거.
커밋: `동의 시각·채널·버전 컬럼 추가, 마케팅 체크 기본 해제`

## R9 · 주간 자동 점검 등록 (G5)
`30-weekly-task.md` 절차. 커밋 대상은 `docs/security/.gitkeep` 뿐.

## 레시피에 없는 것 (사용자가 직접)
키 재발급 · 2FA · 저장소 public/private 전환 · Vercel 환경변수 타입·범위 · Deployment Protection · Supabase Auth 설정 · 버킷 공개 여부 · 테스트 데이터 삭제 · OAuth 통합 해제. 보고서 5절에 링크와 화면 이름을 적어 준다. 브라우저를 열어 그 화면까지는 같이 간다(값 입력 직전에 멈춘다).

## R10 · 서버 키를 서버 전용으로 (A4 · A7)
1. 변수 이름에서 `NEXT_PUBLIC_`(`VITE_`·`REACT_APP_`)을 뗀다: `NEXT_PUBLIC_SUPABASE_SERVICE_ROLE_KEY` → `SUPABASE_SERVICE_ROLE_KEY`. 코드 · `.env.example` 의 이름을 바꾸고, 값은 사용자가 `.env.local` 과 배포 환경변수에 새 이름으로 넣는다(이미 샜으면 **재발급한 새 값**으로).
2. 서버 키를 쓰는 파일 맨 위에 `import "server-only";`(없으면 `npm install server-only`). 브라우저 컴포넌트(`"use client"`)는 이 파일을 직접 부르지 않고 API 라우트(`app/api/…/route.ts`)를 `fetch` 한다.
3. 확인: `grep -rnE "NEXT_PUBLIC_[A-Z_]*(SERVICE|SECRET)" --exclude-dir=node_modules .` → 0, `npm run build` 통과(server-only 가 잘못된 import 를 빌드에서 막는다).
커밋: `보안: 서버 키를 서버 전용 변수 · 파일로 분리`
**재발급 없이는 미완** — 예전 값은 이미 브라우저 번들 · 이력에 있다.

## R11 · 요청 내용을 로그에 찍지 않기 (D4 · F7)
`console.log(body)`·`console.log(req.body)` 줄을 지우거나 `console.log("[apply] 받음", { keys: Object.keys(body) })` 처럼 **칸 이름만** 남긴다. 이름 · 연락처 · 토큰 값은 찍지 않는다.
커밋: `보안: 신청 내용 로그 제거`

## R12 · 관리 화면에 로그인 확인 (B3 · B3c)
`middleware.ts`(Next.js 16 은 `proxy.ts`)에서 `/admin`·`/api/admin` 으로 오는 요청에 로그인 세션(또는 관리자 쿠키)이 없으면 401 · 로그인 화면으로 보낸다. 쓰는 인증 도구(Supabase Auth · better-auth · Clerk 등)의 공식 예시를 따른다. 관리 API 라우트 안에도 같은 확인을 한 줄 더 둔다(미들웨어만 믿지 않는다).
확인: 로그아웃 상태로 `/admin` · `/api/admin/*` → 401 또는 로그인 화면.
커밋: `보안: 관리 화면 · API 로그인 확인`

## R13 · 공개 저장소에서 보고서 빼기 (G1 이 public 일 때)
`.gitignore` 에 `docs/security/` 를 더하고, 이미 올라간 보고서는 `git rm --cached -r docs/security`. 보고서는 이 컴퓨터에만 남는다. 이미 공개된 보고서에 적힌 약점은 고친 뒤에야 안전하다.
커밋: `보안: 점검 보고서를 공개 저장소에서 제외`

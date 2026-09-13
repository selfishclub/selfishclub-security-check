# 50 · 수정 레시피 — 승인받은 항목만, 레시피 하나 = 커밋 하나

보고서 뒤에 AskUserQuestion(다중 선택)으로 적용할 레시피를 고르게 한다. 고른 것만, 순서대로, 하나 끝날 때마다 `40-report-template.md` 의 수정 보고 + 커밋 + push. **재발급·삭제·대시보드 값 입력은 레시피에 없다** — 사용자가 한다.

## R1 · `.gitignore` 보강 + 추적 해제 (A1·A5)
```bash
cat >> .gitignore <<'EOF'

# secrets & tool state (sponge-security-check R1)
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
npm install next@<13-latest 기준선>     # 프레임워크 먼저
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
라우트 맨 앞에: 메서드 검사(405) → 본문 크기 상한(예: 4KB) → 허용 필드만 추출(zod 등, 나머지 버림) → 길이·형식 → 허니팟 필드(`website`)가 채워졌으면 200 으로 조용히 무시 → IP 기준 10분 5회. 참고 구현은 admin-kit `references/23-impl-api.md`.
커밋: `보안: <라우트> 입력 검사·속도 제한·허니팟`

## R7 · CLAUDE.md 보안 규칙 블록 (G3)
없으면 만들고, 있으면 아래 절을 덧붙인다.
```markdown
## 보안 규칙 (sponge-security-check)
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

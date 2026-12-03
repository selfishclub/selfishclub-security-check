# 00 · 환경 파악 — 점검 전에 저장소에서 읽는 것

모든 모드는 여기서 시작한다. **값(키·비밀번호·토큰·연락처)은 절대 출력하지 않는다. 이름만 적는다.**
자동 모드에서도 같은 표를 보고서 맨 위에 넣는다.

## 파악 항목 12개

| # | 항목 | 보는 곳 | 적는 법 |
|---|---|---|---|
| 1 | 프레임워크·버전 | package.json 의 next/react/vite/astro/express 버전, lockfile | 이름 + 정확한 버전. Next.js 는 메이저·마이너까지(판정은 `scripts/live.mjs` L1, 오프라인이면 `13-latest.md` 예비 기준선) |
| 2 | 패키지 관리자·lockfile | package-lock.json / pnpm-lock.yaml / yarn.lock / bun.lockb | 있는 것 하나. 없으면 "lockfile 없음"(E 영역 실패 후보) |
| 3 | 호스팅 | vercel.json, .vercel/, netlify.toml, wrangler.toml, Dockerfile, .github/workflows | 파일 존재로 판단. 없으면 "모름"으로 두고 사용자에게 묻는다 |
| 4 | 서버 라우트 | app/api, pages/api, src/app/api, middleware.ts / proxy.ts | 라우트 경로 목록을 적고, 쓰기 핸들러(POST/PATCH/PUT/DELETE)가 있는 것에 ✎ 표시. 신청·문의 라우트는 이름(waitlist/apply/signup/contact/inquiry)으로 추정해 표시. 없으면 "정적 사이트" — B·D 일부 항목은 "해당 없음" |
| 5 | 데이터베이스 | supabase/, @supabase/supabase-js, firebase.json, prisma/, drizzle, DATABASE_URL 변수 이름 | Supabase 면 프로젝트 ref 는 URL 변수 이름만 적는다. 없으면 C 영역 전체 "해당 없음" |
| 6 | 인증·회원 | @supabase/ssr, better-auth, next-auth · @auth/*, @clerk/*, lucia, firebase/auth, 로그인 페이지 경로 | 있음(방식 · 버전)/없음 — 로그인 라이브러리는 live.mjs L1 결과를 꼭 같이 본다 |
| 7 | 개인정보 수집 지점 | 폼 컴포넌트의 input name, 표 컬럼에 name/phone/email/address/birth | 수집 항목 목록. 없으면 F 영역 축소 |
| 8 | 환경변수 이름 | .env.example, 코드의 process.env.* / import.meta.env.* | 이름만. 브라우저 노출 접두사(NEXT_PUBLIC_, VITE_, REACT_APP_) 따로 표시 |
| 9 | 공개 주소 | README, vercel.json, NEXT_PUBLIC_SITE_URL, metadataBase | 없으면 "모름" → 물어본다 |
| 10 | 정책 페이지·동의 | /privacy, /terms 라우트, 푸터 링크, 동의 체크박스(checkbox + consent/agree) | 있음/없음 각각 |
| 11 | AI 도구 설정·규칙 파일 | CLAUDE.md, AGENTS.md, .cursorrules, .claude/, .cursor/, .mcp.json | 있음/없음. 보안 규칙 문장 포함 여부 |
| 12 | 이전 점검 기록 | docs/security/*.md | 가장 최근 파일 이름. 없으면 "첫 점검" |

## 명령 (저장소 루트에서)

```bash
node -e "const p=require('./package.json');console.log(Object.entries({...p.dependencies,...p.devDependencies}).filter(([k])=>/^(next|react|vite|astro|express|@supabase\/|next-auth|@auth\/|@clerk\/|better-auth|lucia|firebase)/.test(k)).map(x=>x.join('@')).join('\n'))" 2>/dev/null
ls package-lock.json pnpm-lock.yaml yarn.lock bun.lockb vercel.json netlify.toml wrangler.toml Dockerfile 2>/dev/null
ls -d app/api pages/api src/app/api supabase prisma 2>/dev/null; ls middleware.ts proxy.ts src/middleware.ts src/proxy.ts 2>/dev/null
grep -rlE 'export (async )?function (GET|POST|PATCH|PUT|DELETE)' --include='route.ts' --include='route.js' --exclude-dir=node_modules app src/app 2>/dev/null \
  | while read f; do printf '%s  %s\n' "$(echo "$f" | sed -E 's#^(src/)?app##; s#/route\.(ts|js)$##')" "$(grep -oE 'function (GET|POST|PATCH|PUT|DELETE)' "$f" | awk '{print $2}' | tr '\n' ' ')"; done
grep -rhoE "process\.env\.[A-Z0-9_]+|import\.meta\.env\.[A-Z0-9_]+" src app pages lib 2>/dev/null | sort -u
grep -rlE "name=[\"'](name|phone|tel|email|address|birth)" src app pages components 2>/dev/null | head
find . -path ./node_modules -prune -o \( -iname "*privacy*" -o -iname "*terms*" \) -print 2>/dev/null | head
ls CLAUDE.md AGENTS.md .cursorrules .mcp.json 2>/dev/null; ls -d .claude .cursor 2>/dev/null
ls docs/security 2>/dev/null | tail -3
```

## 결과 표 양식 (그대로 출력한다)

| 항목 | 파악 결과 | 근거 |
|---|---|---|
| 프레임워크·버전 | | |
| … 12개 … | | |

표 아래에 한 줄: "위 표가 틀린 곳이 있으면 고쳐 주세요. 맞으면 진행합니다." (자동 모드에서는 이 줄을 생략한다.)

## 저장소로는 알 수 없어 물을 것 (수동 모드)

**질문은 두 번까지.** AskUserQuestion 은 한 번에 질문 4개 · 보기 4개까지다. 첫 번째에 모드 + 아래 1·2·4, 두 번째(점검 중)에 3 · 2단계 인증(G2) · 테스트 데이터(F4). 위 「표가 틀리면 고쳐 주세요」는 따로 기다리지 않고 첫 번째 질문 위에 표와 함께 보여 준다.


1. 배포된 공개 주소 (9번이 "모름"일 때만) — 보기에 「아직 배포 전」을 둔다(B 영역이 "해당 없음(배포 전)"이 된다)
2. Supabase·Vercel 대시보드를 지금 브라우저에서 열어 볼 수 있는가 (로그인돼 있는가) — 아니면 C·D 의 대시보드 항목은 "확인 불가"로 남긴다
3. Supabase 첫 화면의 이 프로젝트 하나에 다른 사이트의 표도 같이 들어 있나요? (모르면 표 이름 앞부분이 여러 갈래인지로 추정해 보기로 보여 준다)
4. 마케팅 메시지(문자·카톡·메일)를 보내고 있거나 보낼 계획인가 — F 영역 범위 결정

각 질문의 첫 선택지는 파악 결과에서 나온 추천 답으로 둔다.

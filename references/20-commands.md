# 20 · 실행 명령 — 항목 ID 별

전부 **읽기 전용**이다. 저장소 루트에서 실행한다. 출력에 키 값이 섞이면 앞 6자만 남기고 가린다. `scripts/scan.sh` 가 A·E·G 의 결정적 항목을 한 번에 돌리므로 먼저 그것을 실행하고, 나머지를 여기서 개별로 한다.

## 공통 변수
```bash
# 경계 조건 B: "risk-" 의 sk-, "keyJ" 의 eyJ 같은 오탐을 막는다 (scripts/scan.sh 와 같은 정의)
B='(^|[^A-Za-z0-9_-])'
KEYRE="${B}eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}|${B}sb_(secret|publishable)_[A-Za-z0-9_-]{10,}|${B}sk-(ant-)?[A-Za-z0-9_-]{20,}|${B}sk_(live|test)_[A-Za-z0-9]{10,}|${B}ghp_[A-Za-z0-9]{30,}|${B}github_pat_[A-Za-z0-9_]{40,}|${B}AIza[0-9A-Za-z_-]{30,}|postgres(ql)?://[^ \"']+:[^ \"']+@|-----BEGIN [A-Z ]*PRIVATE KEY-----"
MASK='s/\(eyJ[A-Za-z0-9_-]\{6\}\|sb_[a-z]*_[A-Za-z0-9]\{4\}\|sk-[A-Za-z0-9_-]\{4\}\|ghp_[A-Za-z0-9]\{4\}\|AIza[A-Za-z0-9_-]\{4\}\)[A-Za-z0-9_.-]*/\1…/g'
SITE=https://<공개 주소>      # 00-detect 9번
```

## A. 저장소와 키
```bash
# A1 추적 중인 비밀 파일 · gitignore 항목
git ls-files | grep -E '^\.env|\.claude/settings\.local\.json|^\.vercel/|\.cursor/mcp\.json'
grep -nE '^\.env|settings\.local|^\.vercel|mcp\.json' .gitignore

# A2 소스의 키 값 (node_modules 제외)
grep -rnE "$KEYRE" --include=*.ts --include=*.tsx --include=*.js --include=*.jsx --include=*.mjs --include=*.json --include=*.sql \
  --exclude-dir=node_modules --exclude-dir=.next --exclude-dir=.git . | sed "$MASK" | head -20

# A3 이력 전체 (커밋 해시 + 파일 + 마스킹된 매치)
git log --all -p --diff-filter=A -G "$KEYRE" --format='COMMIT %h %ad %s' --date=short -- . ':!*.lock' \
  | grep -E "^COMMIT|^\+\+\+|$KEYRE" | sed "$MASK" | head -40

# A4 브라우저 노출 변수 이름
grep -rhoE '(NEXT_PUBLIC|VITE|REACT_APP)_[A-Z0-9_]+' --exclude-dir=node_modules --exclude-dir=.next . | sort -u \
  | grep -iE 'secret|service|private|token|password|passcode|admin|database|db_url'

# A5 .env.example 존재와 값
ls .env.example && grep -nE '=[^ ]{8,}' .env.example | sed "$MASK"

# A6 문서·주석
grep -rnE "$KEYRE" --include=*.md --include=*.txt --include=*.mdx --exclude-dir=node_modules . | sed "$MASK" | head

# A7 서버 키를 읽는 파일 → 그 파일을 브라우저 코드가 import 하나
grep -rlE 'SERVICE_ROLE|SUPABASE_SECRET|SB_SECRET' --include=*.ts --include=*.tsx --include=*.js --exclude-dir=node_modules . \
  | while read f; do b=$(basename "${f%.*}"); grep -rlE "from ['\"][^'\"]*$b['\"]" --include=*.tsx --include=*.ts --exclude-dir=node_modules . | xargs -I{} grep -l '"use client"' {} 2>/dev/null; done
```

## B. 배포된 사이트
```bash
# B1 번들에서 서버 키 · service_role 문자열
curl -sL "$SITE" | grep -oE '/_next/static/[^"]+\.js' | sort -u | head -30 \
  | while read p; do curl -s "$SITE$p" | grep -oE "sb_secret_[A-Za-z0-9_-]{6}|service_role|SUPABASE_SERVICE|$KEYRE" | sed "$MASK" | sed "s|^|$p: |"; done | sort -u | head

# B2 보안 헤더
curl -sI "$SITE" | grep -iE '^(x-content-type-options|x-frame-options|content-security-policy|referrer-policy|strict-transport-security|x-robots-tag):'

# B3 어드민 경로 상태 코드 (200 이면 본문 앞 300자 확인)
for p in /admin /tools /dashboard /api/admin /tools/dashboard; do printf "%s " "$p"; curl -s -o /dev/null -w "%{http_code} → %{redirect_url}\n" "$SITE$p"; done

# B4 비밀 파일 서빙
for p in /.env /.env.local /.git/HEAD /.git/config /.env.example; do printf "%s " "$p"; curl -s -o /dev/null -w "%{http_code}\n" "$SITE$p"; done

# B5 공개 쓰기 API — 빈 POST 1회, GET 1회만 (라우트 경로는 00-detect 4번에서)
curl -s -o /dev/null -w "POST empty → %{http_code}\n" -X POST -H 'content-type: application/json' -d '{}' "$SITE/api/<신청라우트>"
curl -s -o /dev/null -w "GET → %{http_code}\n" "$SITE/api/<신청라우트>"

# B6 오픈 리다이렉트 (단축 링크·next 파라미터가 있을 때)
curl -s -o /dev/null -w "%{http_code} → %{redirect_url}\n" "$SITE/l/zzzz?url=https://example.org"
curl -s -o /dev/null -w "%{http_code} → %{redirect_url}\n" "$SITE/?next=//example.org"

# B7 오류 응답 본문
curl -s -X POST -H 'content-type: application/json' -d '{bad json' "$SITE/api/<신청라우트>" | head -c 400
curl -s "$SITE/api/does-not-exist-$(date +%s)" | head -c 400

# B8 robots · noindex
curl -s "$SITE/robots.txt" | head; curl -s "$SITE/admin" | grep -oiE '<meta[^>]*noindex[^>]*>' | head -1
```

## C. Supabase — REST 프로브 (anon/publishable 키만 사용)
```bash
# .env.local 에서 URL 과 공개 키 *이름* 을 찾아 값을 셸 변수로만 읽는다. 화면에 출력하지 않는다.
SB_URL=$(grep -E '^(NEXT_PUBLIC_)?SUPABASE_URL=' .env.local | cut -d= -f2- | tr -d '"')
SB_ANON=$(grep -E '^(NEXT_PUBLIC_)?SUPABASE_(ANON|PUBLISHABLE)_KEY=' .env.local | head -1 | cut -d= -f2- | tr -d '"')
# 표 이름은 코드에서
TABLES=$(grep -rhoE "\.from\(['\"][a-z0-9_]+['\"]\)" --include=*.ts --include=*.tsx --exclude-dir=node_modules . | grep -oE "[a-z0-9_]+" | grep -v from | sort -u)

# C5 표마다 GET 1행, 빈 POST 1회
for t in $TABLES; do
  g=$(curl -s -o /tmp/sb_$t -w "%{http_code}" "$SB_URL/rest/v1/$t?select=*&limit=1" -H "apikey: $SB_ANON" -H "Authorization: Bearer $SB_ANON")
  rows=$(node -e "try{const a=JSON.parse(require('fs').readFileSync('/tmp/sb_$t','utf8'));console.log(Array.isArray(a)?a.length:'err')}catch{console.log('err')}")
  p=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$SB_URL/rest/v1/$t" -H "apikey: $SB_ANON" -H "Authorization: Bearer $SB_ANON" -H 'content-type: application/json' -d '{}')
  echo "$t: GET $g rows=$rows · POST $p"; rm -f /tmp/sb_$t
done
# 판정: GET 200 + rows≥1 → 지금 당장(열린 표). POST 201 → 지금 당장. 401/403/rows=0 → 통과.

# C8 접두사
echo "$TABLES" | sed -E 's/_.*//' | sort | uniq -c
```
C1~C4·C7 의 SQL 은 `21-splinter.sql` — 수동 모드에서 사용자 브라우저의 SQL Editor 에 붙여 실행하고 결과 화면을 읽는다(admin-kit 40 #7 붙여넣기 요령).

## D. Vercel (코드로 볼 수 있는 부분만)
```bash
# D3 cron 라우트의 시크릿 검사
grep -A3 '"crons"' vercel.json 2>/dev/null; grep -rnE 'CRON_SECRET' --include=*.ts --include=*.js --exclude-dir=node_modules . | head
# D4 본문 로깅
grep -rnE 'console\.(log|info)\((req\.body|body|request\.json|data)\b' --include=*.ts --include=*.js --exclude-dir=node_modules . | head
# D6 vercel.app 주소로 B3 반복
```

## E. 의존성
```bash
# E1
npm audit --json 2>/dev/null | node -e "let d='';process.stdin.on('data',c=>d+=c).on('end',()=>{const m=JSON.parse(d).metadata?.vulnerabilities||{};console.log(JSON.stringify(m))})"
# E2
git ls-files package-lock.json pnpm-lock.yaml yarn.lock bun.lockb
# E3
node -p "require('next/package.json').version" 2>/dev/null     # → 13-latest.md 기준선과 비교 + B 절 Advisory 조회
# E4 최근 30일 추가된 패키지 → 레지스트리 확인
git log --since=30.days -p -- package.json | grep -E '^\+\s+"[^"]+":' | grep -oE '"[^"]+"' | head -1 | tr -d '"' | sort -u \
  | while read n; do curl -s "https://registry.npmjs.org/$n" | node -e "let d='';process.stdin.on('data',c=>d+=c).on('end',()=>{const p=JSON.parse(d);console.log('$n',p.error?'NOT FOUND':(p.time?.modified||'')+' repo='+(p.repository?.url||'없음'))})"; done
# E5 설치 스크립트
npm query ':attr(scripts,[postinstall]),:attr(scripts,[preinstall]),:attr(scripts,[install])' 2>/dev/null | node -e "let d='';process.stdin.on('data',c=>d+=c).on('end',()=>{JSON.parse(d).forEach(p=>console.log(p.name+'@'+p.version))})"
# E6 업로드
grep -rnE 'formData\(\)|multipart|upload' --include=*.ts --include=*.tsx --exclude-dir=node_modules app src pages 2>/dev/null | head
```

## F. 개인정보·GA·정책
```bash
# F1 폼 필드 vs 컬럼
grep -rhoE 'name=["'"'"'](name|phone|tel|email|address|birth|gender|age)[a-z_]*' --include=*.tsx --include=*.jsx --exclude-dir=node_modules . | sort | uniq -c
grep -rhoE '\b(name|phone|email|address|birth)[a-z_]*\s+(text|varchar)' supabase prisma 2>/dev/null | sort -u
# F2 동의
grep -rnE 'defaultChecked|checked=\{true\}' --include=*.tsx --exclude-dir=node_modules . | grep -iE 'consent|agree|marketing' | head
grep -rhoE 'consent[a-z_]*|agreed_at' supabase prisma --include=*.sql --include=*.prisma 2>/dev/null | sort -u
# F3 처리방침 키워드
f=$(find . -path ./node_modules -prune -o -iname '*privacy*' -print | head -1); [ -n "$f" ] && for k in 국외 수탁 위탁 보유 파기 책임자 Vercel Supabase 쿠키; do printf "%s:%s " "$k" "$(grep -c "$k" "$f")"; done; echo
# F5 GA 파라미터
grep -rnE 'gtag\(|track\(' --include=*.ts --include=*.tsx --exclude-dir=node_modules . | grep -iE 'name|phone|email|token' | head
# F6 마케팅
grep -rnE '\(광고\)|unsubscribe|수신거부' --include=*.ts --include=*.tsx --include=*.md --exclude-dir=node_modules . | head -5
# F7 = D4 · F8
grep -rnE 'openai|anthropic|@ai-sdk' --include=*.ts --include=*.tsx --exclude-dir=node_modules -l . | head
```

## G. 습관·설정
```bash
# G1
gh repo view --json isPrivate,nameWithOwner -q '"\(.nameWithOwner) private=\(.isPrivate)"' 2>/dev/null || echo "gh 없음 → 사용자에게"
# G3
grep -nE '키|\.env|커밋|접두사|삭제|결제|secret|commit' CLAUDE.md AGENTS.md .cursorrules 2>/dev/null | head
# G4
[ -f .claude/settings.local.json ] && grep -cE "$KEYRE" .claude/settings.local.json
# G5
ls -t docs/security/*.md 2>/dev/null | head -3
# G6
git log --since=60.days --diff-filter=D --format='%h %ad %s' --date=short | head
```

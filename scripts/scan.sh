#!/usr/bin/env bash
# sponge-security-check · 결정적 검사 묶음 (읽기 전용). 프로젝트 루트에서 실행한다.
#   bash ~/.claude/skills/sponge-security-check/scripts/scan.sh [프로젝트 경로]
# 출력: 마크다운 표. 키 값은 앞 6자만 남기고 가린다. 아무것도 바꾸지 않는다.
set -u
cd "${1:-.}" || exit 2
[ -d .git ] || { echo "git 저장소가 아닙니다: $(pwd)"; exit 2; }

# 앞에 영숫자·-·_ 가 붙으면(예: "risk-", "keyJ") 키가 아니다 → 경계 조건을 둔다. git -G 와 grep -E 양쪽에서 도는 POSIX ERE.
B='(^|[^A-Za-z0-9_-])'
KEYRE="${B}eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}|${B}sb_(secret|publishable)_[A-Za-z0-9_-]{10,}|${B}sk-(ant-)?[A-Za-z0-9_-]{20,}|${B}sk_(live|test)_[A-Za-z0-9]{10,}|${B}ghp_[A-Za-z0-9]{30,}|${B}github_pat_[A-Za-z0-9_]{40,}|${B}AIza[0-9A-Za-z_-]{30,}|postgres(ql)?://[^ \"']+:[^ \"']+@|-----BEGIN [A-Z ]*PRIVATE KEY-----"
PLACEHOLDER='your[-_]|xxx|example|placeholder|changeme|<[^>]+>|\.\.\.|…|here$'
mask(){ sed -E 's/(eyJ[A-Za-z0-9_-]{6}|sb_[a-z]+_[A-Za-z0-9]{4}|sk-[A-Za-z0-9_-]{4}|sk_(live|test)_[A-Za-z0-9]{2}|ghp_[A-Za-z0-9]{4}|github_pat_[A-Za-z0-9]{4}|AIza[A-Za-z0-9_-]{4}|postgres(ql)?:\/\/[^:]{2})[A-Za-z0-9_.:@\/-]*/\1…/g'; }
EX='--exclude-dir=node_modules --exclude-dir=.next --exclude-dir=.git --exclude-dir=dist --exclude-dir=build'

row(){ printf '| %s | %s | %s | %s |\n' "$1" "$2" "$3" "$4"; }
echo "# scan.sh · $(date +%F) · $(basename "$(pwd)")"
echo
echo "| ID | 항목 | 결과 | 근거 |"
echo "|---|---|---|---|"

# A1
tracked=$(git ls-files | grep -E '^\.env($|\.)|\.claude/settings\.local\.json|^\.vercel/|\.cursor/mcp\.json' | grep -v '\.env\.example' | tr '\n' ' ')
ign_missing=""
for p in '.env' 'settings.local' '.vercel'; do grep -qE "$p" .gitignore 2>/dev/null || ign_missing="$ign_missing $p"; done
if [ -n "$tracked" ]; then row A1 "비밀 파일 추적 여부" "실패" "추적 중: $tracked"
elif [ -n "$ign_missing" ]; then row A1 "비밀 파일 추적 여부" "실패" ".gitignore 에 없음:$ign_missing"
else row A1 "비밀 파일 추적 여부" "통과" "추적 없음, .gitignore 항목 있음"; fi

# A2
a2=$(grep -rnE "$KEYRE" --include='*.ts' --include='*.tsx' --include='*.js' --include='*.jsx' --include='*.mjs' --include='*.json' --include='*.sql' $EX . 2>/dev/null | grep -vE 'package(-lock)?\.json|sb_publishable_|pk_(live|test)_' | mask | head -5)
[ -n "$a2" ] && row A2 "소스의 키 값" "실패" "$(echo "$a2" | tr '\n' ';' | cut -c1-200)" || row A2 "소스의 키 값" "통과" "정규식 매치 없음"

# A3 (이력) — 시간이 걸릴 수 있다
a3=$(git log --all -p -G "$KEYRE" --format='COMMIT %h %ad' --date=short -- . ':!*.lock' ':!package-lock.json' 2>/dev/null | grep -E "^COMMIT|$KEYRE" | grep -vE 'sb_publishable_' | mask | head -6)
if echo "$a3" | grep -qE 'eyJ|sb_secret|sk-|sk_|ghp_|github_pat|AIza|postgres|PRIVATE KEY'; then row A3 "git 이력의 키" "실패 → 재발급" "$(echo "$a3" | tr '\n' ';' | cut -c1-220)"
else row A3 "git 이력의 키" "통과" "이력에 매치 없음"; fi

# A4
a4=$(grep -rhoE '(NEXT_PUBLIC|VITE|REACT_APP)_[A-Z0-9_]+' $EX . 2>/dev/null | sort -u | grep -iE 'secret|service|private|token|password|passcode|database|db_url' | tr '\n' ' ')
[ -n "$a4" ] && row A4 "브라우저 노출 변수" "실패" "$a4" || row A4 "브라우저 노출 변수" "통과" "비밀값 이름 없음"

# A5
if [ -f .env.example ]; then
  # 실패 조건: 키 모양이거나, 20자 이상의 값인데 자리표시 단어(your-/xxx/example/<…>)가 없다
  v=$(grep -E '=[^ ]{20,}' .env.example | grep -viE "$PLACEHOLDER" | grep -cE "$KEYRE|=[A-Za-z0-9_./+-]{32,}$")
  [ "$v" -gt 0 ] && row A5 ".env.example" "실패" "실제 값처럼 보이는 줄 $v" || row A5 ".env.example" "통과" "이름·자리표시만 있음"
else row A5 ".env.example" "실패" "파일 없음"; fi

# A6
a6=$(grep -rnE "$KEYRE" --include='*.md' --include='*.mdx' --include='*.txt' $EX . 2>/dev/null | grep -v 'sb_publishable_' | mask | head -3)
[ -n "$a6" ] && row A6 "문서의 키 값" "실패" "$(echo "$a6" | tr '\n' ';' | cut -c1-200)" || row A6 "문서의 키 값" "통과" "없음"

# A7
a7=""
for f in $(grep -rlE 'SERVICE_ROLE|SUPABASE_SECRET|SB_SECRET_KEY' --include='*.ts' --include='*.tsx' --include='*.js' $EX . 2>/dev/null); do
  head -5 "$f" | grep -q '"use client"' && a7="$a7 $f"
done
[ -n "$a7" ] && row A7 "서버 키를 읽는 클라이언트 파일" "실패" "$a7" || row A7 "서버 키를 읽는 클라이언트 파일" "통과" "없음"

# E1
if [ -f package.json ]; then
  e1=$(npm audit --json 2>/dev/null | node -e "let d='';process.stdin.on('data',c=>d+=c).on('end',()=>{try{const m=JSON.parse(d).metadata.vulnerabilities;console.log('critical='+m.critical+' high='+m.high+' moderate='+m.moderate)}catch{console.log('err')}})")
  case "$e1" in err*|"") row E1 "npm audit" "확인 불가" "npm audit 실패(오프라인 또는 lockfile 없음)";;
    *) hc=$(echo "$e1" | grep -oE 'critical=[0-9]+ high=[0-9]+' | grep -oE '[0-9]+' | paste -sd+ - | bc 2>/dev/null || echo 0)
       [ "${hc:-0}" -gt 0 ] && row E1 "npm audit" "실패" "$e1" || row E1 "npm audit" "통과" "$e1";;
  esac
  # E2
  lk=$(git ls-files package-lock.json pnpm-lock.yaml yarn.lock bun.lockb | head -1)
  [ -n "$lk" ] && row E2 "lockfile 커밋" "통과" "$lk" || row E2 "lockfile 커밋" "실패" "추적되는 lockfile 없음"
  # E3 — 설치된 next 를 references/13-latest.md 의 기준선(같은 메이저)과 비교
  nv=$(node -p "require('next/package.json').version" 2>/dev/null)
  if [ -n "$nv" ]; then
    maj=${nv%%.*}; LATEST="$(dirname "$0")/../references/13-latest.md"
    base=$(grep -E "^\| Next\.js $maj 계열" "$LATEST" 2>/dev/null | grep -oE '≥ [0-9]+\.[0-9]+\.[0-9]+' | grep -oE '[0-9.]+' | head -1)
    if [ -z "$base" ]; then row E3 "next 버전" "실패" "next@$nv — 지원 종료 메이저(13-latest.md 기준선 없음)"
    elif [ "$(printf '%s\n%s\n' "$base" "$nv" | sort -V | head -1)" = "$base" ]; then row E3 "next 버전" "통과" "next@$nv ≥ 기준선 $base (기준일: $(grep -oE '기준일: [0-9-]+' "$LATEST" | head -1 | cut -d' ' -f2)) — Advisory API 로 재확인"
    else row E3 "next 버전" "실패" "next@$nv < 기준선 $base → R4"; fi
  else row E3 "next 버전" "해당 없음" "next 미사용"; fi
  # E5 — 스크립트로는 정당성을 판단할 수 없어 목록만 (사람이 왜 쓰는지 확인)
  e5=$(npm query ':attr(scripts,[postinstall]),:attr(scripts,[preinstall]),:attr(scripts,[install])' 2>/dev/null | node -e "let d='';process.stdin.on('data',c=>d+=c).on('end',()=>{try{console.log(JSON.parse(d).map(p=>p.name+'@'+p.version).join(' '))}catch{console.log('')}})")
  [ -n "$e5" ] && row E5 "설치 스크립트 있는 의존성" "확인 불가" "목록: $(echo "$e5" | cut -c1-180) — 왜 쓰는지 아는 패키지면 통과로" || row E5 "설치 스크립트 있는 의존성" "통과" "없음"
else
  row E1 "npm audit" "해당 없음" "package.json 없음"
fi

# G3
g3=$(grep -lE '키|\.env|secret|commit|커밋' CLAUDE.md AGENTS.md .cursorrules 2>/dev/null | tr '\n' ' ')
[ -n "$g3" ] && row G3 "AI 규칙 파일의 보안 규칙" "통과" "$g3" || row G3 "AI 규칙 파일의 보안 규칙" "실패" "CLAUDE.md/AGENTS.md 에 보안 규칙 없음"

# G4
if [ -f .claude/settings.local.json ]; then
  c=$(grep -cE "$KEYRE" .claude/settings.local.json); [ "$c" -gt 0 ] && row G4 "settings.local.json 키 값" "실패" "매치 $c (값은 출력 안 함)" || row G4 "settings.local.json 키 값" "통과" "매치 없음"
else row G4 "settings.local.json 키 값" "통과" "파일 없음"; fi

# G5
last=$(ls -t docs/security/*.md 2>/dev/null | head -1)
[ -n "$last" ] && row G5 "최근 점검 보고서" "통과" "$last" || row G5 "최근 점검 보고서" "실패" "첫 점검 — docs/security 없음, 모드 ③ 으로 주간 점검 설정"

# G6 — 삭제 커밋의 정당성은 스크립트가 모른다. 목록만
g6=$(git log --since=60.days --diff-filter=D --format='%h %s' 2>/dev/null | head -3 | tr '\n' ';')
[ -n "$g6" ] && row G6 "최근 삭제 커밋" "확인 불가" "목록: $(echo "$g6" | cut -c1-150) — 설명 있는 커밋이면 통과로" || row G6 "최근 삭제 커밋" "통과" "60일 내 없음"

echo
echo "나머지 항목(B 배포 사이트 · C Supabase REST · D · F)은 references/20-commands.md 로 개별 실행."

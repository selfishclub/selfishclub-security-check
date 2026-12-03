#!/usr/bin/env bash
# selfishclub-security-check 정합성 검사. 실패하면 exit 1.
set -u
cd "$(dirname "$0")/.."
fail=0
say(){ echo "✗ $1"; fail=1; }

# 1. frontmatter
head -1 SKILL.md | grep -q '^---$' || say "SKILL.md frontmatter 없음"
grep -q '^name: selfishclub-security-check$' SKILL.md || say "SKILL.md name 불일치"
grep -q '^description: .\{80,\}' SKILL.md || say "SKILL.md description 80자 미만"
grep -q '^license:' SKILL.md || say "SKILL.md license 없음"
grep -q '^version:' SKILL.md || say "SKILL.md version 없음"

# 2. references 필수 파일 + SKILL.md 언급
for f in 00-detect 10-checklist 11-keys 12-legal 13-latest 20-commands 30-weekly-task 40-report-template 50-fix-recipes; do
  [ -f "references/$f.md" ] || say "references/$f.md 없음"
  grep -q "references/$f.md" SKILL.md || say "SKILL.md가 references/$f.md 를 언급하지 않음"
done
[ -f references/21-splinter.sql ] || say "references/21-splinter.sql 없음"
grep -q "references/21-splinter.sql" SKILL.md || say "SKILL.md가 references/21-splinter.sql 를 언급하지 않음"
for s in scan check; do [ -x "scripts/$s.sh" ] || say "scripts/$s.sh 없거나 실행 권한 없음"; done
bash -n scripts/scan.sh || say "scan.sh 문법 오류"
[ -f scripts/live.mjs ] || say "scripts/live.mjs 없음"
node --check scripts/live.mjs 2>/dev/null || say "live.mjs 문법 오류"
grep -q "scripts/live.mjs" SKILL.md || say "SKILL.md가 scripts/live.mjs 를 언급하지 않음"
# live.mjs 는 정해진 공식 주소만 부른다 — 목록 밖 주소가 들어오면 실패
other=$(grep -oE "https://[a-z0-9.-]+" scripts/live.mjs | sort -u | grep -vE '//(api\.osv\.dev|registry\.npmjs\.org|api\.github\.com|nextjs\.org|vercel\.com|supabase\.com|nodejs\.org|raw\.githubusercontent\.com)$')
[ -z "$other" ] || say "live.mjs 에 허용 목록 밖 주소: $other"

# 3. 개인·브랜드 식별 문자열
BAN='vetd|first100|G-SJH91732LJ|tvrmejtgyjxmklytuzmb|zemma'
if grep -rniE "$BAN" SKILL.md references CHANGELOG.md scripts/scan.sh scripts/live.mjs >/dev/null; then
  grep -rniE "$BAN" SKILL.md references CHANGELOG.md scripts/scan.sh | head -5
  say "금지 문자열 발견 (위)"
fi
grep -niE "$BAN" README.md | grep -v '출처' >/dev/null && say "README.md 금지 문자열 (출처 줄 외)"

# 4. 실제 키 모양 값 (정규식 정의 줄은 제외)
if grep -rnE 'eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}|sk_(live|test)_[A-Za-z0-9]{10,}|AIza[0-9A-Za-z_-]{30,}|sb_secret_[A-Za-z0-9_-]{10,}' . --include=*.md --include=*.sql --include=*.sh | grep -vE "KEYRE=|^\./references/11-keys.md:[0-9]+:.*#" >/dev/null; then
  say "키처럼 보이는 문자열 발견"
fi

# 5. SKILL.md 길이
lines=$(wc -l < SKILL.md); [ "$lines" -le 360 ] || say "SKILL.md ${lines}줄 (360 초과)"

# 6. 플레이스홀더 · 현황 파일 기준일
grep -rnE 'TBD|TODO|작성 중' SKILL.md references README.md >/dev/null && say "플레이스홀더(TBD/TODO/작성 중) 남음"
grep -qE '^\*\*기준일: 20[0-9]{2}-[0-9]{2}-[0-9]{2}\.\*\*' references/13-latest.md || say "13-latest.md 기준일 형식"

[ $fail -eq 0 ] && echo "✓ check passed"
exit $fail

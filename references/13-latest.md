# 13 · 현황 — 기준선·사고·법 개정 (날짜 박힌 파일)

**기준일: 2026-09-13.** 모드 ④(최신화)가 이 파일을 갱신한다. 점검 때는 이 파일의 기준선을 쓰되, 네트워크가 되면 아래 「런타임 조회」로 기준선을 그 자리에서 확인한다. 둘이 다르면 런타임 결과를 쓰고, 보고서에 "현황 파일 갱신 필요"를 적는다.

## A. 버전 기준선

| 대상 | 안전 기준선 | 근거 | 확인 방법 |
|---|---|---|---|
| Next.js 16 계열 | **≥ 16.3.3** | 2026-08-25 보안 릴리스 — AVIF 이미지 최적화 RCE(GHSA-2xp9-vwfh-vxw4, Critical), Windows 경로 RCE(CVE-2026-75604) | `npm ls next` → 기준선과 비교 |
| Next.js 15 계열 | **≥ 15.5.24** | 같은 릴리스 | |
| Next.js 14 이하 | 지원 종료 | 2025-03 middleware 우회(CVE-2025-29927)·2025-12 React2Shell(CVE-2025-55182)·2026-05/07 middleware·proxy 우회 연쇄가 전부 해당 | 메이저 업그레이드 권고("이번 주") |
| Supabase 키 | `sb_publishable_` / `sb_secret_` 신키 | 구 `anon`·`service_role` JWT 는 **2026년 말 폐지 예정**(정확한 날짜 미공개). 둘 다 당분간 동작 | `.env.example`·Vercel 변수 이름으로 확인 |
| `@supabase/supabase-js` | 최신 마이너 | `npm outdated` | |

Next.js 는 **월간 보안 릴리스**(사전 예고 → 1주 뒤 릴리스)로 바뀌었다. 한 달만 지나도 기준선이 오를 수 있으니, 자동 모드에서도 런타임 조회를 먼저 한다.

## B. 런타임 조회 (네트워크 되는 환경에서, 토큰 없이)

```bash
# 1. 설치된 next 버전에 걸린 공개 취약점 (GitHub Advisory DB, 비인증 60회/시)
V=$(node -p "require('next/package.json').version" 2>/dev/null)
curl -s "https://api.github.com/advisories?ecosystem=npm&affects=next@${V}&per_page=20" \
  | node -e "let d='';process.stdin.on('data',c=>d+=c).on('end',()=>{const a=JSON.parse(d);console.log(a.length? a.map(x=>x.severity+' '+x.ghsa_id+' '+x.summary).join('\n'):'해당 없음')})"

# 2. lockfile 전체를 OSV 에 조회 (npm audit 의 대안, 악성 패키지 advisory 포함)
#    package-lock.json 의 packages 를 {name,version} 목록으로 만들어 querybatch 에 보낸다. 1,000개 초과면 나눠 보낸다.
#    POST https://api.osv.dev/v1/querybatch  {"queries":[{"package":{"name":"next","ecosystem":"npm"},"version":"16.3.3"}, …]}

# 3. Next.js 보안 릴리스 공지 (제목만 · 제목이 CDATA 로 감싸여 있다)
curl -s https://nextjs.org/feed.xml | grep -oE "<title><!\[CDATA\[[^]]*Security[^]]*" | sed 's/<title><!\[CDATA\[//' | head -5

# 4. Supabase 변경 로그 (키·RLS 관련 제목만)
curl -s https://supabase.com/changelog-rss.xml | grep -oE "<title>[^<]*(key|RLS|security|Security)[^<]*</title>" | head -5
```

조회 실패(오프라인·429)는 "확인 불가"로 적고 이 파일의 기준선을 쓴다. 실패를 통과로 바꾸지 않는다.

## C. 최근 사고 — 보고서 "왜 위험한가"에 인용할 것

| 언제 | 무엇 | 교훈 → 점검 항목 |
|---|---|---|
| 2025-03 → 05 | Lovable 로 만든 앱 1,645개 중 **170개(10.3%)** 가 공개용 키만으로 DB 전체가 읽힘 (CVE-2025-48757). 교안 17쪽 수치의 출처 | C1·C2 RLS |
| 2025-09 → 2026-08 | npm 자기전파 웜 **Shai-Hulud** 1.0(2025-09) → 2.0(2025-11, 시크릿 3.3만 건 유출) → Mini(2026-04, 2,200개+ 패키지) → keyv/cacheable 웨이브(2026-08, 1,300개+ 버전) | E1·E2 의존성, E4 설치 전 확인 |
| 2025 (USENIX) | **슬롭스쿼팅** — LLM 이 제안한 패키지 이름의 19.7% 가 존재하지 않음(2026 후속: 최신 모델도 4.6~6.1%). 공격자가 그 이름을 선점 | E4 |
| 2026-04 | **Vercel 침해** — 제3자 OAuth 앱 계정 탈취 경유로 Sensitive 아닌 환경변수 값 유출. Vercel 권고: 비밀값 Sensitive 처리·MFA·키 재발급 | D1 Sensitive, G2 2FA |
| 2025-03 · 2025-12 · 2026-05 · 2026-07 · 2026-08 | Next.js 보안 릴리스 연쇄(middleware 우회, RSC RCE, AVIF RCE) | E3 프레임워크 버전 |
| 2026-06 | 쿠팡 3,755만 명 유출에 **과징금 6,246억 원**(PIPC). 2025-08 SKT 1,348억 | F 영역 전체 — 규모와 무관하게 같은 법 |

## D. 법 — 2026년 현재 (F 영역·모드 ② 기준)

| 법 | 현재 상태 | 스킬에 반영 |
|---|---|---|
| 개인정보보호법 | 개정법 **2026-09-11 시행**: 과징금 상한 3% → 최대 10%(반복·대규모), 매출 산정 곤란 시 ≤ 20억, 유출 **개연성** 단계부터 72시간 내 통지, 대표자 최종 책임(§30-3), 안전조치 미이행 과태료 상향 | F1~F4. 처리방침에 조 번호까지만 쓴다(항 배열이 바뀜) |
| 개인정보 처리방침 작성지침 | **2026.4 개정판**(PIPC, 2026-04-23 게시): 생성형 AI 부록, 수탁자 유형화 기재, 변경 안내 이원화 | 12-legal 필수 항목표 |
| 정보통신망법 §50 (광고성 정보) | 핵심 5원칙 유지(사전동의·야간 별도동의·"(광고)" 표기·2년 재확인·수신거부 수단). 2026 개정: 스팸 전송·관리 소홀 **매출 최대 6% 과징금**, 문자 발송 위탁은 **전송자격인증** 사업자만, 시행령 **2026-10-01** | F5 마케팅 동의. 발송 대행사 인증 여부 확인 항목 추가 |
| 공정위 표준약관 | 전자상거래(사이버몰) 표준약관 제10023호 — 재화 판매 전제. SaaS·무료 서비스용은 따로 없음 → 구조만 참고 | 12-legal 이용약관 |

## E. 미검증 항목 (모드 ④에서 확인해 지우거나 확정)

- Supabase 구 키의 정확한 폐지 날짜·단계 (문서는 "by the end of 2026"만 명시)
- 정보통신망법 현행 조문 번호 — 2026-01-06·03-10 두 차례 개정, law.go.kr 에서 시행 중인 조문으로 확인
- 공정위 표준약관 2025~26 개정 여부
- Supabase Management API `GET /v1/projects/{ref}/advisors/security` 존재 여부(PAT 필요, 자동 모드에는 안 쓴다)

## F. 갱신 절차 (모드 ④)

1. B 절 명령 4개를 돌린다. Next.js 보안 릴리스가 새로 있으면 릴리스 글에서 패치 버전을 읽어 A 절 기준선을 올린다.
2. `https://vercel.com/kb/bulletin/` 목록, `https://www.pipc.go.kr/np/cop/bbs/selectBoardList.do?bbsId=BS217&mCode=D010030000` 을 WebFetch 로 열어 새 공지·지침 개정이 있으면 C·D 절에 한 줄 추가.
3. E 절 항목을 하나씩 확인해 확정되면 본문으로 옮기고 E 에서 지운다.
4. 파일 맨 위 기준일을 오늘로 바꾸고, **바뀐 줄만** 사용자에게 보고한다. 바뀐 게 없으면 "기준일만 갱신"이라고 적는다.
5. 커밋 메시지: `sponge-security-check: 현황 갱신 YYYY-MM-DD — <바뀐 것 한 줄>`.

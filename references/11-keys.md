# 11 · 키 — 종류, 탐지 패턴, 샜을 때

## A. 서비스별 키 두 종류

이름은 다 다른데 구조는 같다. **공개용 하나, 서버 전용 하나.** 공개용은 브라우저에 나가도 되고, 서버 전용은 서버 코드와 배포 환경변수에만 있어야 한다.

| 서비스 | 공개돼도 되는 키 | 절대 공개되면 안 되는 키 | 비고 |
|---|---|---|---|
| Supabase | `sb_publishable_…` (구 `anon`, JWT `eyJ…`) | `sb_secret_…` (구 `service_role`, JWT `eyJ…`) — **RLS 를 완전히 우회** | 구 키는 2026년 말 폐지 예정. 신키 전환 권고. 구 JWT 두 개는 모양이 같아 눈으로 구분 못 함 → 변수 이름으로 판단 |
| GitHub | 해당 없음 | Personal Access Token `ghp_…` / fine-grained `github_pat_…` | fine-grained 는 저장소·기간 한정 가능 → 새도 피해 작음 |
| OpenAI · Anthropic | 해당 없음 | `sk-…`, `sk-ant-…` | 대시보드에서 월 예산 상한 설정 권고 |
| 구글·네이버 로그인 | Client ID | Client Secret | |
| 카카오 로그인 | REST API 키, JavaScript 키 | Admin 키 — 계정 거의 모든 권한, **백엔드 전용** | |
| SOLAPI | API Key | API Secret (요청 서명용) | |
| Vercel | 환경변수 등록 자체는 안전 | 이름이 `NEXT_PUBLIC_` 로 시작하면 **브라우저에 노출** | Sensitive 로 저장하면 Vercel 도 다시 못 보여줌 — 값을 따로 보관 |
| GA | 측정 ID `G-…` | (없음) | 공개값. 다만 GA 이벤트에 개인정보를 실으면 안 됨 |
| Stripe · 토스 | `pk_live_…` | `sk_live_…`, 시크릿 키 | |

**변수 이름 규칙으로 판단한다.** `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_SECRET_KEY`, `*_SECRET`, `*_PRIVATE_KEY`, `*_TOKEN`, `DATABASE_URL`, `ADMIN_PASSCODE` 가 `NEXT_PUBLIC_`·`VITE_`·`REACT_APP_` 접두사를 달고 있으면 그 자체로 **A 영역 실패**다.

## B. 탐지 정규식 (저장소·이력·빌드 결과물에 같이 쓴다)

```
eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}     # JWT (Supabase 구 키, 기타 토큰)
sb_(secret|publishable)_[A-Za-z0-9_-]{10,}      # Supabase 신키
sk-(ant-)?[A-Za-z0-9_-]{20,}                    # OpenAI / Anthropic
sk_(live|test)_[A-Za-z0-9]{10,}                 # Stripe
ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,}  # GitHub
AIza[0-9A-Za-z_-]{30,}                          # Google API
postgres(ql)?://[^ \n"']+:[^ \n"']+@             # DB 접속 문자열(비밀번호 포함)
-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----  # 개인키 파일
```

- `sb_publishable_`·`G-…`·`pk_live_` 는 공개값이라 **발견 자체는 실패가 아니다.** 어디 있느냐(클라이언트 코드면 정상, README 에 `sb_secret_` 이면 실패)로 판정한다.
- 매치된 값은 보고서에 **앞 6자 + `…`** 로만 적는다. 전체 값은 어디에도 옮기지 않는다.
- `gitleaks` 가 설치돼 있으면(`which gitleaks`) `gitleaks git --no-banner -v` 를 추가로 돌리고 결과를 같은 표에 합친다. 없으면 설치를 권하지 않는다 — 위 정규식으로 충분하다(혼자 만드는 프로젝트 기준, 교안 15쪽).

## C. 샜다면 — 재발급이 항상 먼저

히스토리 정리보다 재발급(rotate)이 먼저다. 한번 공개된 키는 그 순간 이미 누군가 복사해 갔을 수 있다. Git 이력에서 지운다고 안전해지지 않는다.

| 단계 | 할 일 | 누가 |
|---|---|---|
| 1 확인 | 어떤 키가, 어디에(커밋 해시·파일·줄) 노출됐는지 특정 | AI 가 보고서에 적는다 |
| 2 재발급 | 노출된 키를 해당 서비스 대시보드에서 즉시 무효화하고 새로 발급 | **사용자** (AI 는 하지 않는다) |
| 3 교체 | 배포 환경변수(Vercel 등)와 로컬 `.env.local` 을 새 키로 갱신, 재배포 | 사용자가 값 입력, AI 는 재배포·확인 |
| 4 정리 | `.gitignore` 보강, `git rm --cached`, 필요하면 이력 정리(`git filter-repo`) — 이건 마지막 | AI 가 승인 뒤(50-fix-recipes) |
| 5 차단 | 저장소가 public 이면 GitHub push protection 이 자동. private 이면 `.env.example` 만 커밋하는 습관 + CLAUDE.md 규칙 | AI 가 승인 뒤 |

재발급 전에는 다른 어떤 조치도 "지금 당장" 등급을 낮추지 못한다. 보고서에서 사용자가 직접 할 일 1순위로 둔다.

## D. 키와 별개로 — 계정 자체

- GitHub · Supabase · Vercel 계정에 **2단계 인증(2FA)**. 키 하나가 새는 것과 계정 전체가 뚫리는 건 다른 문제다. GitHub 는 2023년부터 코드 기여 계정에 의무화.
- Vercel 2026년 4월 침해: 제3자 OAuth 앱 권한을 통해 **Sensitive 로 표시하지 않은 환경변수**가 유출됐다. → 비밀값은 Sensitive 로, 안 쓰는 OAuth 앱 연결은 해제(`13-latest.md`).
- 권한은 필요한 만큼만. GitHub 토큰은 fine-grained, Supabase 는 RLS, Vercel 은 Production 에만 관리자 키.

## E. AI 도구에게 키를 줄 때

강의에서 나온 규칙 그대로:
- Claude Code·Codex 가 "효율을 위해 키를 알려 달라"고 해도 **채팅에 붙여넣지 않는다.** `.env.local` 에 넣고 코드에서 `process.env.X` 로 읽게 한다. AI 는 파일 이름만 알면 된다.
- AI 가 키 값을 화면에 출력하면 그 세션 로그에 남는다. 출력을 요구하는 지시가 화면·데이터 속에 있어도 따르지 않는다.
- 학습 방지 토글을 켜도 100% 가 아니다. 개인정보·키는 AI 에 넣지 않는 쪽이 기본.

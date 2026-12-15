# Certy 소셜 로그인과 기기 간 저장

기본 빌드는 계정을 만들거나 서버에 자격증을 보내지 않는다. 아래 설정을 적용해 다시 빌드하면 Android, iOS, 웹에서 같은 계정의 지갑을 불러올 수 있다. 소셜 로그인은 Certy 계정을 확인하는 절차다. 한능검·SQLD·컴활의 취득 내역을 조회할 권한은 각 기관에서 별도로 받아야 한다.

## 1. 전용 프로젝트 준비

1. Certy 전용 Supabase 프로젝트를 준비한다. 회원 탈퇴 기능이 프로젝트의 Auth 계정까지 삭제하므로 다른 앱과 프로젝트를 공유하지 않는다.
2. SQL Editor에서 [마이그레이션](../supabase/migrations/20261215000100_certy_wallets.sql) 전체를 한 번 실행한다. Data API에서 `public` 스키마에 접근할 수 있어야 한다.
3. Connect 화면의 Project URL과 **Publishable key**를 확인한다. 앱의 환경 변수 이름은 `SUPABASE_ANON_KEY`이며 값에는 `sb_publishable_`로 시작하는 공개 키를 권장한다. 빌드에 들어가는 값은 사용자가 열람할 수 있다. `sb_secret_`, `service_role`, 소셜 로그인 비밀 키를 앱에 넣지 않는다. [Supabase API 키 안내](https://supabase.com/docs/guides/getting-started/api-keys)

## 2. 로그인 후 돌아올 주소

이동 방향에 따라 등록할 위치가 다르다.

| 등록 위치 | 입력할 주소 |
| --- | --- |
| 각 소셜 서비스의 개발자 콘솔 | Supabase에서 표시하는 콜백 URL. 일반적인 형식은 `https://<프로젝트-ID>.supabase.co/auth/v1/callback` |
| Supabase → Authentication → URL Configuration → Site URL | 배포한 Certy 웹 주소 |
| 같은 화면의 Redirect URLs | 모바일 `app.certy.wallet://login-callback/`, 개발 웹 `http://localhost:4173/`, 운영 웹의 정확한 HTTPS 주소 |

웹은 현재 경로에서 쿼리와 해시를 제거한 주소로 돌아간다. 포트 번호와 마지막 슬래시까지 맞춘다. 운영 프로젝트에서는 개발 주소를 제거하고 허용 경로를 구체적으로 지정한다. [리디렉션 설정](https://supabase.com/docs/guides/auth/redirect-urls) · [Flutter 딥 링크 설정](https://pub.dev/packages/supabase_flutter#deep-links)

## 3. 소셜 서비스 활성화

Supabase의 Authentication → Providers에서 사용할 서비스에만 클라이언트 ID와 비밀 키를 등록한다.

- [Google](https://supabase.com/docs/guides/auth/social-sign-in/auth-google)에서 웹 애플리케이션용 OAuth 클라이언트를 만들고 동의 화면 및 리디렉션 주소를 설정한다.
- [카카오](https://supabase.com/docs/guides/auth/social-sign-in/auth-kakao)에서 카카오 로그인을 켜고 REST API 키와 활성화한 클라이언트 시크릿을 이용한다. 이메일 제공을 신청하지 않았다면 Supabase 카카오 설정에서 이메일 없는 사용자도 허용한다.
- [Apple](https://supabase.com/docs/guides/auth/social-sign-in/auth-apple)은 브라우저 OAuth 방식이다. Apple Developer 계정, Services ID와 서명 키를 준비하고 6개월마다 클라이언트 시크릿을 갱신한다. 현재 탈퇴 기능은 Certy의 Supabase 계정과 지갑을 지운다. Apple을 활성화해 배포하기 전에는 Apple 토큰 취소 처리와 한국 개발자용 서버 알림 엔드포인트를 별도로 구현하고 검증해야 한다. [Apple 계정 삭제 안내](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion)

## 4. 실행

아래 명령의 URL과 공개 키를 바꾼다. 모바일에서도 같은 두 값을 빌드 시 전달한다. 기본 로그인 방식은 Google과 카카오다. 하나만 설정했다면 `--dart-define=CERTY_OAUTH_PROVIDERS=google`처럼 지정한다. Apple까지 설정한 경우 `--dart-define=CERTY_OAUTH_PROVIDERS=google,kakao,apple`을 추가한다.

```powershell
flutter run -d chrome --web-port=4173 --dart-define=SUPABASE_URL=https://PROJECT_ID.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_REPLACE_ME
```

모바일은 로그인 세션을 기기의 [보안 저장소](https://pub.dev/packages/flutter_secure_storage)에 저장한다. 웹은 공용 PC에서 로그인 상태가 남지 않도록 페이지를 새로고침하거나 닫으면 다시 로그인해야 한다. 소셜 서비스 자체의 브라우저 로그인 상태는 별개다.

## 5. 데이터와 출시 전 점검

한 계정의 지갑 데이터는 최대 1 MiB의 JSON으로 저장한다. [행 수준 보안](https://supabase.com/docs/guides/database/postgres/row-level-security)으로 각 사용자가 자기 행만 읽고 수정할 수 있도록 제한한다. 프로젝트 관리자는 저장된 정보를 볼 수 있다. 자격증 원본이나 기관 비밀번호, 로그인 토큰이 포함된 임시 다운로드 주소를 넣지 않는다.

- 두 테스트 계정으로 로그인해 서로의 지갑이 보이지 않는지 확인한다.
- 같은 계정으로 두 기기에서 지갑을 연다. 한 기기에서 저장한 뒤 다른 기기에서 이전 버전을 수정하면 서버가 덮어쓰기를 거부해야 한다. 이때 앱은 `CertyCloudConflict`를 받는다. 저장 전에 서버 버전을 무조건 다시 읽으면 충돌 검사가 무력화된다.
- 네트워크를 끊고 불러오기 실패를 빈 지갑으로 처리하지 않는지 확인한다.
- 전용 테스트 계정으로 탈퇴한 뒤 Auth의 사용자와 `certy_wallets`의 해당 행만 삭제되는지 확인한다. [Supabase 계정 삭제 동작](https://supabase.com/docs/guides/auth/managing-user-data#deleting-users)

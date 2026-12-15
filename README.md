# Certy

취득한 자격증과 어학 성적을 한곳에 모아 유효기간과 시험 일정을 관리하는 앱이다. Flutter와 Dart를 사용해 **ChatGPT 바이브 코딩**으로 만들었다.

처음에는 빈 지갑이 열린다. **기관 조회 · 일괄 등록**에서 여러 기관의 취득 내역을 모아 원하는 기록만 저장할 수 있다. 자격증명을 직접 입력하거나 사진과 PDF에서 정보를 읽을 수도 있다.

<p align="center">
  <img src="docs/preview/first.png" width="28%" alt="등록 방법을 선택하는 빈 지갑">
  <img src="docs/preview/collect.png" width="28%" alt="외부 자격증 조회와 자료 가져오기">
  <img src="docs/preview/review.png" width="28%" alt="일괄 등록할 기록 선택과 수정">
</p>

[첫 실행](docs/preview/first.png) · [휴대폰 예시](docs/preview/mobile.png) · [PC 첫 실행](docs/preview/empty-desktop.png) · [PC 예시](docs/preview/desktop.png) · [등록 화면](docs/preview/registration.png) · [상세 화면](docs/preview/details.png)

## 여러 기관의 자격증 모으기

1. 홈이나 내 지갑에서 **기관 조회 · 일괄 등록**을 누른다. 기록이 있다면 먼저 **자격증 추가**를 누른다.
2. [네이버 자격증](https://license.nid.naver.com/)에서 본인인증 후 연결한 기관의 자격증을 확인한다. [네이버 안내](https://help.naver.com/service/22027/contents/13378?lang=ko&osType=COMMONOS)에 한국산업인력공단과 대한상공회의소 등이 포함된다. 자격에 따라 추가 인증이 필요하다. [공공 마이데이터](https://www.mydata.go.kr/pc/intro/main.do)에서는 지원하는 확인서를 본인 전자문서지갑으로 받을 수 있다. 한능검이나 SQLD는 **발급기관별로 조회하기**에서 해당 사이트를 연다.
3. Certy로 돌아와 본인 자료를 **사진 · PDF 선택**으로 가져오거나 **목록 붙여넣기**에 넣는다. 다른 기관에서 받은 자료도 **자료 더 가져오기**로 이어 붙인다.
4. 원본과 비교해 잘못 읽은 정보를 수정한다. 일치하는 중복 기록은 제외하고, 같은 이름의 다른 이력은 확인 후 선택한다. 마지막에 선택한 기록을 한 번에 저장한다.

본인인증은 각 외부 서비스에서 진행한다. Certy는 아직 제휴 제출처나 공공 마이데이터 이용기관으로 승인받지 않아 인증 후 자동 전송을 지원하지 않는다. 원본과 전체 텍스트는 지갑에 보관하지 않는다. 저장한 기록은 기관에서 진위를 보증한 전자증명서로 사용할 수 없다. [조회·발급 및 연동 조건](docs/issuers.md) · [인식 범위와 입력 예시](docs/scan.md)

## 갤럭시 등 안드로이드폰에서 테스트하기

1. 휴대폰 브라우저에서 GitHub에 로그인한 뒤 [Certy Android preview](https://github.com/sangpil0104/Certy/actions/workflows/android-preview.yml)에서 성공한 실행을 연다. 하단 **Artifacts**에서 **Certy-Test.apk**를 내려받는다. 다운로드는 빌드 후 7일 동안 제공된다.
2. **내 파일 → 다운로드**에서 APK를 열어 설치하고 **Certy 테스트**를 실행한다. 본인이 확인한 이 저장소의 파일만 사용한다. 기기 정책에 따라 외부 앱 설치가 막힐 수 있다. [삼성전자 안내](https://www.samsungsvc.co.kr/solution/1711930)
3. 테스트용 앱은 PC 웹 지갑과 별개다. **MY → 예시 지갑 둘러보기**로 확인할 수 있다. 테스트 빌드마다 임시 서명 키가 달라져 새 버전 설치 시 이전 빌드를 삭제해야 할 수 있다. 삭제하면 해당 앱의 로컬 지갑도 사라지므로 테스트에는 예시 자료를 권장한다.

저장소 관리자는 만료 후 같은 페이지의 **Run workflow**로 다시 빌드할 수 있다. 워크플로 파일이 바뀌는 경우에도 실행한다. 테스트 앱의 ID는 `app.certy.wallet.preview`이며 별도 서명 키나 클라우드 설정을 요구하지 않는다. 정식 배포용 서명과는 분리한다.

## 웹 앱 빌드하기

GitHub에서 저장소를 복제하거나 소스 ZIP을 받았다면 프로젝트 루트에서 아래 명령을 실행한다. Flutter 3.50.3, Dart 3.14.3으로 검증했으며 웹용 문자 인식 파일을 준비하려면 Python 3.9 이상이 필요하다.

```sh
flutter pub get
python tool/prepare_scan.py
flutter build web --release --no-web-resources-cdn
python -I tool/preview.py --check
```

빌드 결과는 `build/web`에 생성된다. `python tool/package_web.py`를 실행하면 로컬 실행 도구를 포함한 `dist/Certy-Web.zip`을 만들 수 있다. 기존 ZIP을 덮어쓸 수 없을 때는 파일명에 생성 일시를 붙인다.

## 웹 앱 실행하기

위 빌드가 끝났거나 별도의 `Certy-Web.zip` 실행본을 압축 해제한 뒤 진행한다.

1. Windows에서 **Certy.cmd**를 직접 실행한다. Python 3이 필요하다. 다른 환경에서는 프로젝트 루트에서 `python3 -I tool/preview.py`를 실행한다.
2. 원하는 브라우저에서 [내 지갑](http://localhost:4173/) 또는 [예시 지갑](http://localhost:4173/?demo=1)을 연다. 실행 도구는 해당 PC에서만 접속할 수 있고 브라우저를 직접 열지 않는다.
3. 사용을 마치면 실행 창에서 Ctrl+C로 종료한다. 다음에 같은 브라우저와 같은 주소로 접속하면 저장한 기록을 불러온다.

기본 빌드는 이 브라우저의 사이트 데이터에 지갑을 보관한다. 다른 프로필, 다른 포트나 다른 기기에서는 같은 지갑을 볼 수 없다. 공용 PC에서는 개인 자격증을 등록하지 않는 편이 좋다. 시크릿 창을 닫거나 사이트 데이터를 지우면 기록이 사라질 수 있다. 예시 지갑은 메모리에서만 동작하며 실제 지갑을 수정하지 않는다.

## 사용 순서

- **홈**에서 등록된 자격증 수와 만료 예정 수를 누르면 해당 목록이 열린다. 응시 이력은 대표 기록 한 건으로 집계한다. 총 등록 수에는 만료된 기록도 포함된다.
- **빈 지갑**에서는 일괄 등록, 직접 입력, 사진·PDF 인식 중 선택할 수 있다. 예시 지갑은 MY에서 별도로 열 수 있다.
- **직접 입력**은 자격증명만으로 저장할 수 있다. 한능검, SQLD, 컴활 등 지원되는 이름을 입력하거나 파일에서 인식하면 발급기관과 발급 링크가 자동으로 채워진다.
- **사진 · PDF에서 읽기**로 JPG, PNG, 잠기지 않은 PDF를 한 번에 최대 10개 선택할 수 있다. 파일당 최대 15MB이며 PDF는 첫 페이지만 읽는다.
- **내 지갑**에서는 자격증명과 발급기관으로 검색한다. 등급과 번호는 상세 화면에 표시하며 번호는 눈 모양 버튼으로 확인한다. 날짜를 모르면 비워 두고, 기한이 없는 경우에만 ‘만료 없음’을 선택한다.
- **이력 추가**로 같은 시험의 이전 성적과 새 성적을 함께 보관한다. 기존 기록을 선택해 대표 성적을 변경할 수 있다. 삭제는 선택한 한 건에만 적용한다.
- **발급기관에서 확인**을 누르면 각 기관 사이트가 열린다. 로그인이 필요할 수 있다. 직접 등록한 다른 자격증에도 HTTPS 발급 링크를 지정할 수 있다. 개인정보나 로그인 토큰이 들어 있는 임시 주소는 입력하지 않는다. [기관별 조회·발급 경로](docs/issuers.md)
- **시험 일정**에 시험일과 접수 시작일·마감일을 직접 등록한다. 일정을 선택해 ‘준비 중’, ‘응시 완료’, ‘합격’으로 변경한다. 합격 기록을 지갑에 넣으려면 자격증을 별도로 추가한다.
- **알림**에는 90일 이내에 만료되는 대표 기록과 접수 일정이 표시된다. Android와 iOS는 MY에서 기기 알림을 켜면 한국 시간 오전 9시에 맞춰 만료 90·30·7일 전 및 접수 시작일·마감일 알림을 예약한다. 가까운 순으로 최대 60건을 예약하고 앱을 다시 열거나 기록을 수정할 때 갱신한다. Android 기기 설정에 따라 알림이 늦어질 수 있다. 웹은 앱 안에서 확인한다.

## 테스트와 웹 배포

```sh
dart analyze
flutter test
```

웹은 HTTPS 또는 localhost에서 제공한다. `index.html`을 파일로 직접 열면 브라우저 보안 저장소와 워커를 사용할 수 없다. 웹 서버에 배포할 때는 `build/web` 전체를 포함한다. [Flutter 웹 배포 안내](https://docs.flutter.dev/deployment/web) · [기기별 저장소 안내](https://pub.dev/packages/flutter_secure_storage)

```sh
flutter test --dart-define=PREVIEWS=true test/widget_test.dart
flutter test test/render_icons.dart
```

첫 명령은 합성 데이터로 미리보기를 다시 생성한다. 두 번째 명령은 Certy 로고를 앱 아이콘으로 출력한다. 앱에는 [Pretendard 글꼴과 라이선스](assets/fonts/LICENSE)가 포함되어 있다.

## 클라우드와 모바일

[클라우드 설정](docs/cloud.md)에는 Supabase 마이그레이션, Google·카카오·Apple 로그인, 허용할 리디렉션 주소, 기기 간 충돌 처리와 탈퇴 테스트를 정리했다. 연결 설정이 없으면 소셜 로그인 버튼은 숨겨진다. 클라우드는 로그인할 때 최신 지갑을 읽고 수정 시 저장한다. 이미 열어 둔 다른 기기에서는 MY의 ‘최신 지갑 불러오기’로 갱신한다. 기기 지갑을 계정에 복사하려면 로그인 후 직접 가져오기를 선택한다.

- Android는 JDK 21과 SDK 37을 사용한다. Java 17을 대상으로 컴파일하지만 Android 린트 검사에는 JDK 21을 사용한다. [알림 패키지 설정](https://pub.dev/packages/flutter_local_notifications#androidmanifestxml-setup)을 적용했다. 기기 확인용 빌드는 `flutter build apk --debug`로 생성한다. 배포용 `flutter build appbundle --release`는 로컬 `android/key.properties`에 storeFile, storePassword, keyAlias, keyPassword를 구성하고 실행한다. 서명 키가 없는 릴리스는 스토어에 제출할 수 없다. Windows에서 Android 도구가 한글 프로젝트 경로를 거부하면 영문 경로의 작업 사본으로 빌드한다.
- iOS는 16 이상을 대상으로 한다. macOS와 Xcode에서 `flutter build ios --release --no-codesign`으로 먼저 확인하고, 배포할 팀과 서명 설정을 적용해 `flutter build ipa`로 패키징한다.
- 출시 전에는 실제 기기에서 한글 OCR과 PDF, 알림 허용·거부·재부팅, OAuth 로그인 복귀와 탈퇴, 앱 업데이트 후 기록 보존을 확인한다. 계정별 접근 권한 및 기기 간 충돌 테스트에는 테스트 계정을 사용한다. 앱 식별자 `app.certy.wallet`은 임시로 정했으므로 배포 계정에서 사용 가능 여부도 확인한다.

## 현재 검증 범위

웹 릴리스 빌드와 Dart 정적 분석, 날짜·이력·저장·OCR 파싱·알림 예약 및 화면 조작 자동 테스트를 수행했다. 미리보기는 Flutter 테스트 렌더러 출력이다. 실제 브라우저, 모바일 실기기, 실서비스 로그인 및 스토어 제출은 별도 검증이 필요하다. 기관 계정으로 개인 취득 내역을 자동 조회하는 기능은 아직 연결되지 않았다. 시험 일정 역시 등록한 날짜를 기준으로 관리한다. 외부 서비스에 배포하거나 유료 계정을 사용하지 않았다.

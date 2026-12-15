# 사진과 PDF에서 자격증 등록

빈 지갑에서는 홈이나 내 지갑에서 **사진 · PDF에서 읽기**를 바로 누른다. 이미 기록이 있다면 **자격증 추가**를 눌러 같은 기능을 선택한다. JPG, PNG 또는 잠기지 않은 PDF를 선택할 수 있다. 최대 크기는 15MB이며 PDF는 첫 페이지만 처리한다. 한 장에 자격증 하나가 나오도록 잘라서 선택하면 인식에 도움이 된다.

인식 결과는 등록 양식에 임시로 표시한다. 한국사능력검정시험, SQLD, 컴퓨터활용능력은 앱의 자격증 목록에서 발급기관과 발급처 주소를 가져온다. 다른 증명서는 문서에 적힌 자격명, 기관, 번호, 점수, 날짜 등의 표기를 단서로 사용한다. 인식되지 않은 항목은 비워 둔다. 유효기간이 비어 있으면 지갑에 ‘기간 미입력’으로 표시한다. 원본과 대조한 뒤 만료일을 선택하거나 ‘만료 없음’을 누른다. 암호가 걸린 파일이나 복잡한 서식은 선명한 이미지로 다시 선택하거나 직접 입력할 수 있다.

## 기기별 처리 방식

- Android는 [ML Kit 한국어 모델](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)을 앱에 포함한다. PDF는 [PdfRenderer](https://developer.android.com/reference/android/graphics/pdf/PdfRenderer)로 첫 페이지를 이미지로 변환한다.
- iOS는 PDFKit으로 텍스트를 먼저 확인하고 사진과 스캔 문서는 [Vision](https://developer.apple.com/documentation/vision/recognizing-text-in-images)으로 인식한다. 한국어 처리를 위해 iOS 16 이상을 사용한다.
- 웹은 [PDF.js](https://mozilla.github.io/pdf.js/)와 [Tesseract.js](https://github.com/naptha/tesseract.js/blob/master/docs/api.md)를 같은 사이트에서 불러온다. 스캔 시점에 필요한 코드와 한국어·영어 모델만 로드한다.

인식용 외부 서버로 문서를 보내지 않는다. 시스템 파일 선택기가 만든 임시 사본은 운영체제 캐시에 잠시 남을 수 있다. Certy는 원본 파일과 추출된 전문을 지갑에 저장하지 않는다. 사용자가 검토 후 저장한 필드에는 자격번호가 포함될 수 있으며, 클라우드 사용 시 이 필드도 동기화 대상이다.

## 웹 빌드 준비

Python 3.9 이상에서 프로젝트 루트를 기준으로 다음 명령을 실행한다. 외부 Python 패키지나 npm 설치가 필요하지 않다.

```sh
python tool/prepare_scan.py
flutter build web
```

첫 명령은 npm 배포본의 SHA-512를 검사하고 필요한 파일과 라이선스를 `web/scan-assets/`에 준비한다. 약 18MB의 생성 파일은 Git에서 제외되므로 새 체크아웃과 CI 빌드에서도 실행한다. 라이브러리 버전을 갱신할 때는 검증값과 필요한 파일 목록도 함께 검토한다.

배포 시 `build/web/scan.js`와 `build/web/scan-assets/`를 포함한다. 서버는 `.mjs`와 `.js`를 JavaScript로 제공하고 `.wasm`은 `application/wasm`으로 제공해야 한다. 브라우저의 같은 출처 워커와 WebAssembly 실행이 허용되어야 한다.

## 확인 절차

`flutter test test/scan_test.dart`로 필드 추출과 날짜 정규화를 검사한다. 실제 기기에서는 취소, 정상 이미지, 텍스트 PDF, 스캔 PDF, 암호화 PDF, 크기 제한, 잘못 인식된 값 수정 후 저장을 각각 확인한다. 테스트에는 개인 식별 정보가 없는 합성 자료를 사용한다.

# Certy의 자격증 조회·발급과 기관 연동

**2026년 12월 15일 기준, 한 번의 본인인증으로 한능검·SQLD·컴활의 개인별 취득 내역을 Certy에 함께 불러오는 공개 API나 신청 가능한 단일 제휴 상품은 확인하지 못했다.** 공공 마이데이터에는 대한상공회의소와 한국산업인력공단의 확인서가 포함된다. 두 기관의 정보를 함께 제공한 사례도 있다. Certy에서 같은 서비스를 운영하려면 별도 신청과 검토가 필요하다.

## 지금 조회하거나 발급받는 방법

아래 링크는 공식 사이트로 연결된다. 필요한 경우 해당 기관에 직접 로그인한다. Certy의 **기관 조회 · 일괄 등록**에서 [목록 붙여넣기와 사진·PDF 인식](scan.md)으로 여러 기관의 결과를 합칠 수 있다. 외부 서비스는 Certy에 인증 결과를 자동으로 전달하지 않는다.

| 자격증 | 본인 확인 및 발급 경로 |
| --- | --- |
| 한국사능력검정시험 | [국사편찬위원회 한국사능력검정시험](https://www.historyexam.go.kr/)에서 로그인 후 **인증서 출력** 또는 [나의 응시 결과](https://www.historyexam.go.kr/mypage/info/examresult.do)로 이동한다. [시험 안내](https://www.historyexam.go.kr/pageLink.do?link=examSchedule)에 따르면 정부24에서도 인증서를 출력할 수 있다. |
| SQL 개발자(SQLD) | [한국데이터산업진흥원 데이터자격검정](https://www.dataq.or.kr/)에 로그인해 **마이페이지 → 자격증 관리**에서 SQL 개발자를 선택한다. [발급 안내](https://www.dataq.or.kr/www/sub/a_ioci.do)에 따르면 상장형 자격증을 바로 발급받을 수 있다. |
| 컴퓨터활용능력 | [대한상공회의소 자격평가사업단](https://license.korcham.net/)에 로그인해 **마이페이지 → [취득내역](https://license.korcham.net/kor/mypage/licenseinfo.jsp)**에서 자격취득 확인서를 무료로 출력할 수 있다. 실물 자격증은 따로 신청한다. [발급 안내](https://license.korcham.net/mp/licenseIssueGuide02.do) |
| 한국산업인력공단 시행 자격 | [Q-Net 자격증취득조회](https://www.q-net.or.kr/qlf002.do?gId=&gSite=Q.&id=qlf00201)에 로그인한다. 국가기술자격은 [정부24 국가기술자격 취득사항 확인신청](https://www.gov.kr/mw/AA020InfoCappView.do?CappBizCD=14900000451&HighCtgCD=A05004&tp_seq=08)에서도 본인이 온라인으로 무료 신청할 수 있다. |

국사편찬위원회는 [홈페이지 개편 공지](https://www.historyexam.go.kr/pst/view.do?bbs=noti&pst_sno=1000030178)에서 2026년 12월 21일 기존 서비스를 중단하고 12월 28일 새 사이트를 열 예정이라고 밝혔다. 개편 후에는 홈페이지에서 발급 메뉴를 다시 확인한다.

## 공공 마이데이터로 두 기관을 묶는 방법

[공공 마이데이터의 제공 대상 목록](https://www.mydata.go.kr/pc/intro/pvsnTrgtSfif.do)에 한국산업인력공단의 국가기술자격 확인서, 대한상공회의소의 국가기술자격 확인서와 자격취득확인서가 올라 있다. 국사편찬위원회의 한능검 인증서와 한국데이터산업진흥원의 SQLD 취득 내역은 이 목록에서 찾지 못했다.

한국고용정보원은 재정지원 일자리 사업에서 두 기관의 국가기술자격 확인서를 하나의 묶음으로 이용했다. 같은 자료의 한능검 사례는 국사편찬위원회가 응시료 감면과 편의 지원에 필요한 정보를 받은 경우다. [행정안전부 활용 사례집, PDF 115쪽](https://ts.mydata.go.kr/pc/down/2023_woosu.pdf#page=115)

### 개인이 직접 받으려면

[정부24 앱 또는 공공 마이데이터 웹 포털](https://www.mydata.go.kr/pc/intro/serviceIntro.do)에서 필요한 항목을 선택해 본인에게 보내는 방법이 있다. 본인 전자문서지갑에서 내려받은 PDF는 개인 열람용이다. 발급 이후 변경 사항은 새로 요청해야 한다. [공공 마이데이터 이용자 안내서, PDF 25쪽](https://adm.mydata.go.kr/images/user_guide.pdf#page=25)

### Certy 안에서 불러오려면

1. **신청 자격 확인.** 민간 운영자는 [전자정부법 시행령 제51조의2 제2항](https://law.go.kr/LSW/lsLinkCommonInfo.do?chrClsCd=010202&lsJoLnkSeq=1017377135)과 [시행규칙 제2조](https://law.go.kr/lsLinkCommonInfo.do?lspttninfSeq=178621)의 대상인지 확인한다. 신용정보회사, 전기통신사업자, 의료기관 등이 포함된다. 개인 신청 서류도 있지만, 개인 개발자로 앱을 출시했다는 사실만으로는 자격을 판단할 수 없다.
2. **묶음정보와 이용 목적 협의.** [공공 마이데이터 업무포털](https://adm.mydata.go.kr/intro/addHelpPage.do?type=index)에서 신청서, 이용 환경 조사표, 묶음정보 신청서·정의서, 업무 구조도를 확인한다. 이용기관 승인 절차에는 현장실사와 심사가 포함된다. 신청 전에 본인정보 제공 지원센터에 자격증 지갑용 조회와 보관이 가능한지, 종목별 전체 이력·등급·번호·취득일·만료일 중 어떤 항목이 제공되는지 확인한다. 공개 목록만으로는 응답 필드나 과거 이력 범위를 확정할 수 없다.
3. **사용자 요청과 저장 범위 설계.** Certy 소셜 로그인과 별도로 본인 확인과 제공요구 절차를 마련한다. 일회 제공과 정기 제공이 구분되며, 정기 제공에는 주기·종료 시점과 철회 절차가 필요하다. 승인 범위와 보안저장소 요건을 확인한 뒤 저장 방식을 결정한다. [본인에 관한 행정정보의 제공 등에 관한 고시 제13조 및 제22~27조](https://www.law.go.kr/admRulLsInfoP.do?admRulSeq=2100000276662)

## 정부 전자문서지갑과 민간 제휴

- **정부 전자문서지갑**은 [국가(기술)자격증 취득사항 확인서](https://dpaper.kr/bbs/crtfinfo/BbsCrtfInfoList.do?pageIndex=5)를 전자증명서로 지원한다. [표준 API 안내](https://dpaper.kr/ewp/smm/intrcn.do)에 따르면 서버인증서 기반 서버를 보유한 기관·법인이 공문과 신청서를 제출하고 심사 후 개발키를 받는다. 연계 테스트를 거쳐 운영키를 별도로 신청한다. 이 절차로 Certy가 사용자의 미발급 자격증까지 모두 조회할 수 있는지는 확인되지 않았다.
- **Q-Net과 네이버**의 기존 연계 사례가 있다. [Q-Net의 연계 서비스 안내](https://www.q-net.or.kr/crf006.do?gId=&gSite=Q.&id=crf00671)에는 정부24·카카오톡·고용24·네이버가 소개돼 있다. [네이버 자격증 안내](https://help.naver.com/service/22027/contents/13378?lang=ko&osType=COMMONOS)는 한국산업인력공단과 대한상공회의소를 발급기관으로 명시하고 지정된 제출처의 이력서 자동 입력을 지원한다. Certy의 제출처 등록 조건과 별도 저장 권한은 공개 안내에서 확인되지 않았다.
- **공개 데이터와 진위 확인**은 제공 범위가 다르다. [Q-Net 종목별 시험정보 API](https://www.data.go.kr/data/15003029/openapi.do)는 시험 정보를, [발급 관련 API](https://www.data.go.kr/data/15088942/openapi.do)는 배송·반송 정보를 제공한다. [한능검 진위 확인](https://www.historyexam.go.kr/etcPageLink.do?link=trueChk)에는 기존 인증서번호 등이 필요하다. 이들 서비스로 개인별 보유 목록을 가져올 수는 없다.

한능검과 SQLD는 각 발급기관에 개인별 내역 조회 제휴 여부를 별도로 확인한다. Certy는 기관 계정 비밀번호와 로그인 세션을 수집하지 않는다. 연계용 서버 인증서와 비밀 키는 Flutter 앱이나 공개 저장소에 포함하지 않는다.

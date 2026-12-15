# Certy의 자격증 조회·발급 링크

2026년 12월 15일 기준으로 세 기관의 공개 메뉴와 발급 안내를 확인했다. 아래 링크는 사용자가 직접 로그인해 증명서를 발급받는 공식 사이트로 연결된다. 개인별 파일 주소를 제공하거나 로그인 후 발급을 대신 처리하지 않는다.

| 자격증 | 본인 확인 및 발급 경로 |
| --- | --- |
| 한국사능력검정시험 | [국사편찬위원회 한국사능력검정시험](https://www.historyexam.go.kr/)에서 로그인 후 **인증서 출력** 또는 [나의 응시 결과](https://www.historyexam.go.kr/mypage/info/examresult.do)로 이동한다. [시험 안내](https://www.historyexam.go.kr/pageLink.do?link=examSchedule)에 따르면 정부24에서도 인증서를 출력할 수 있다. |
| SQL 개발자(SQLD) | [한국데이터산업진흥원 데이터자격검정](https://www.dataq.or.kr/)에 로그인해 **마이페이지 → 자격증 관리**에서 SQL 개발자를 선택한다. [발급 안내](https://www.dataq.or.kr/www/sub/a_ioci.do)에 따르면 상장형 자격증을 바로 발급받을 수 있다. |
| 컴퓨터활용능력 | [대한상공회의소 자격평가사업단](https://license.korcham.net/)에 로그인해 **마이페이지 → [취득내역](https://license.korcham.net/kor/mypage/licenseinfo.jsp)**에서 자격취득 확인서를 무료로 출력할 수 있다. 실물 자격증은 따로 신청한다. [발급 안내](https://license.korcham.net/mp/licenseIssueGuide02.do) |

국사편찬위원회는 [홈페이지 개편 공지](https://www.historyexam.go.kr/pst/view.do?bbs=noti&pst_sno=1000030178)에서 2026년 12월 21일 기존 서비스를 중단하고 12월 28일 새 사이트를 열 예정이라고 밝혔다. 개편 후에는 홈페이지에서 발급 메뉴를 다시 확인한다.

## 자동으로 가져올 수 있는 정보

세 기관의 공개 안내 및 공공데이터포털에서 개인별 취득 내역을 Certy가 바로 가져올 수 있는 무료 공개 API는 확인하지 못했다. 예를 들어 [국가기술자격 종목별 시험정보 API](https://www.data.go.kr/data/15003029/openapi.do)는 종목 정보를 제공하며 개인의 취득 기록을 제공하지 않는다.

자동 조회를 도입할 때는 각 기관에 제휴 가능 여부와 이용 조건을 확인한다. [공공 마이데이터](https://adm.mydata.go.kr/intro/addHelpPage.do?type=index) 활용을 검토한다면 해당 자격 정보의 제공 여부와 Certy의 신청 자격을 먼저 확인해야 한다. 이용기관 승인 절차에는 신청, 현장실사, 심사가 포함된다. 기관 로그인 정보나 로그인 세션을 Certy에 저장하지 않는다.

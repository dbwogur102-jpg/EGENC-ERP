# EG ERP (이지이엔씨 재고관리)

이지이엔씨 사내 재고관리 프로그램입니다. Windows 데스크톱 앱(Electron)이며 데이터는 Supabase에 저장됩니다.

## 설치
[Releases](https://github.com/dbwogur102-jpg/EGENC-ERP/releases/latest)에서 `EG_ERP_Setup_x.y.z.exe`를 받아 실행합니다.

## 자동 업데이트
- 프로그램을 켤 때마다 이 저장소의 최신 Release를 확인하고, 새 버전이 있으면 자동으로 받아 설치한 뒤 다시 실행됩니다.
- 화면 파일(`app/index.html`)은 `main` 브랜치의 최신본을 불러옵니다. 화면만 바뀌는 수정은 이 파일만 올리면 바로 반영됩니다.

## 구성
| 경로 | 내용 |
|---|---|
| `main.js` | 데스크톱 실행기 (업데이트 확인, 창) |
| `app/index.html` | ERP 화면 전체 (`APP_VERSION`으로 버전 관리) |
| `app/vendor/` | supabase-js, SheetJS, Pretendard 글꼴 |
| `installer.nsi` | 설치파일 (NSIS) |
| `sql/` | Supabase 설정 SQL (01 → 02 순서로 실행) |

## 새 버전 배포
1. `app/index.html`의 `APP_VERSION`, `package.json`의 `version`을 올립니다.
2. 커밋 후 `v버전` 태그(예: `v1.0.4`)를 push 하면 GitHub Actions가 Windows에서 설치파일을 만들어 Release에 올립니다.
3. 직원 PC의 프로그램은 다음 실행 때 자동으로 업데이트됩니다.

화면만 바꾸는 경우에는 `app/index.html`(APP_VERSION 증가)만 `main`에 push 해도 다음 실행 때 반영됩니다.

## 보안
- 공개 키(`sb_publishable_…`)만 코드에 있습니다. 관리자 키는 넣지 마세요.
- 데이터는 Supabase 보안 규칙(RLS)으로 **관리자가 승인한 사용자만** 읽고 쓸 수 있습니다.

# TeeQ

AI 캐릭터에게 실제 전화하듯 전화를 걸고, 대화를 거듭하며 관계를 쌓는 AI 페르소나 기반 실시간 음성 동행 서비스입니다.
평소에는 재미로 통화하고, 늦은 귀갓길에는 원할 때 지인에게 위치와 상태를 공유할 수 있습니다.

## IDE 열기

저장소 루트에서 실행합니다.

```bash
# Xcode (iOS)
open frontend/ios/Runner.xcworkspace

# Android Studio (Android)
open -a "Android Studio" frontend
```

## 소개 사이트 (web/)

- Next.js와 SCSS Modules로 만든 `https://teeq.co.kr` 사이트다. 블로그 글은 BE의 `GET /api/blog-posts`에서 가져오고 60초마다 갱신한다.
- 로컬 실행: `cd web && npm install && API_BASE_URL=http://localhost:8080 npm run dev`. `API_BASE_URL`을 비우면 운영 API를 쓴다.
- 배포: `web/**`가 `main`에 올라가면 `PROJECT-NEXT-SIMPLE-CICD`가 서버의 3003 포트에 컨테이너를 띄운다. 서버 nginx가 `teeq.co.kr`과 `www.teeq.co.kr`을 이 포트로 넘겨야 한다.

## 블로그 글 관리

- 관리자 화면의 `블로그` 메뉴에서 ADMIN이 작성·발행한다. 임시저장 글만 자동 저장되고, 발행한 글은 저장 버튼을 눌러야 사이트에 반영된다.
- 이미지는 10MB, 동영상(MP4, WebM)은 50MB까지 올릴 수 있다. 서버 nginx의 `client_max_body_size`가 이보다 커야 한다.
- 에디터 소스는 `backend/blog-editor/`다. 고친 뒤 `npm install && npm run build`를 실행해 만들어진 `blog-editor.min.js`를 함께 커밋한다.

## 관리자 계정 설정

- 설정 키: `admin.accounts[].{username,password,name}`
- 값은 `application-{dev,prod}.yml`에 직접 채운다.
- 서버 기동 시 계정을 만들며, 이미 있는 username은 건너뛴다.

## AI 서버 임시 캐릭터 설정

- 설정 키: `ai-server.stub-character-enabled` (선택, 기본값 `false`)
- AI 서버가 캐릭터 결정 API를 제공하기 전까지만 `application-{dev,prod}.yml`(운영은 시크릿 `APPLICATION_PROD_YML`)에 `true`로 둔다.
- 켜면 AI 서버를 호출하지 않고 온보딩 답변과 무관하게 항상 같은 캐릭터를 돌려준다. 통화 시작과 홈 한마디는 영향이 없다.
- `ai-server.{base-url,auth-header-name,auth-header-value}`는 통화와 홈 한마디가 계속 쓰므로 그대로 필요하다.
- 이 기간에 가입한 회원의 `personaId`는 `stub-persona`로 저장되어 통화 요청과 통화 기록에도 그대로 남는다. 내부 테스트 후 DB를 초기화한다.
- `true`나 `false`가 아닌 값을 넣으면 기동에 실패한다. AI 서버가 완성되면 이 설정과 임시 구현을 삭제한다.

## 버그 제보 Discord 알림 설정

- 설정 키: `bug-report.discord.webhook-url`, `bug-report.admin-base-url` (둘 다 필수)
- 값은 `application-{dev,prod}.yml`(운영은 시크릿 `APPLICATION_PROD_YML`)에 직접 채운다. 웹훅 URL은 시크릿이므로 문서·로그·PR에 적지 않는다.
- 하나라도 비어 있으면 기동에 실패한다.

## 볼륨 경로 설정

- 설정 키: `volume.base-directory` (필수). 로그·미디어 파일을 저장하는 기준 경로이며 컨테이너에 마운트한 경로와 같아야 한다.
- 로컬은 `dev` 프로파일로 띄우며 `application-dev.yml`에 직접 채운다. 비어 있거나 없으면 기동에 실패한다. `dev`는 로그 파일을 쓰지 않고 콘솔에만 출력한다. `application.yml`의 기본 프로파일이 `prod`라서 프로파일 없이 띄우면 `prod`로 떠서 로그 파일이 생기고 로컬 `application-prod.yml`에도 이 키가 필요하다.
- 운영은 시크릿 `APPLICATION_PROD_YML`(= `application-prod.yml` 내용)에 이 키를 직접 넣는다. 값은 컨테이너에 마운트한 경로(워크플로우의 `VOLUME_CONTAINER_PATH`)와 같아야 하며, 마운트 경로를 바꾸면 시크릿 값도 함께 바꾼다. 키가 없으면 운영 기동이 실패한다.

## 로그 파일 적재와 관리자 로그 조회

- 저장 위치: 볼륨 기준 경로 아래 `logs/backend`(BE), `logs/ai`(AI 서버). 일자별 파일이며 지난 일자는 gzip으로 압축된다.
- 보관 기간은 90일이며 이후 자동 삭제한다.
- 관리자 화면의 `로그` 메뉴에서 ADMIN이 조회·다운로드한다.

## Firebase 로그인 설정 (Apple, Google, 이메일/비밀번호)

- Firebase 콘솔: Apple, Google, 이메일/비밀번호 제공자를 켠다. **이메일/비밀번호 제공자를 켜기 전에** "Create multiple accounts for each identity provider"(제공자별 별도 계정)가 켜져 있는지 확인한다. 비밀번호 정책은 최소 8자와 숫자 포함까지만 걸고(영문 포함 여부는 앱 검증이 맡는다), 앱의 비밀번호 검증보다 엄격하지 않게 둔다.
- 필요한 GitHub Secret(값은 사용자가 GitHub Settings에 직접 등록하고 문서·로그·PR에 적지 않는다):
  - `FIREBASE_ADMIN_SERVICE_ACCOUNT_JSON`: BE 배포 시 `backend/src/main/resources/firebase-service-account.json`으로 생성된다.
  - `GOOGLE_SERVICES_JSON`: Android 빌드 시 `frontend/android/app/google-services.json`으로 생성된다.
  - `GOOGLE_SERVICE_INFO_PLIST`: iOS 빌드 시 `frontend/ios/Runner/GoogleService-Info.plist`로 생성된다.
- Flutter CI(`PROJECT-FLUTTER-CI`)도 이 Secret이 필요하므로, 비어 있거나 Secret을 쓸 수 없는 fork PR에서는 빌드가 실패한다.

---

<!-- AUTO-VERSION-SECTION: DO NOT EDIT MANUALLY -->
## 최신 버전 : v0.55.0 (2026-12-29)

[전체 버전 기록 보기](CHANGELOG.md)

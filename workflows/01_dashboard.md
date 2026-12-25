# Workflow 01 — 서버 대시보드

## 목표

미니서버의 `check_temperature.sh`가 10분마다 생성하는 HTML 조각들을 읽어서,
브라우저에서 바로 볼 수 있는 대시보드 페이지를 만든다.

## 입력값

서버의 `/var/www/home/ROOT/` 안에 두 파일이 있다:

| 파일 | 내용 |
|------|------|
| `data.html` | 날짜, 업타임, CPU%, 온도, 메모리, 디스크 — 맨 위에 최신 데이터가 쌓임 |
| `dockerstats.html` | Docker 컨테이너 5개의 현재 상태 (CPU, 메모리, 네트워크, 시작시간) |

## 출력물

`/var/www/home/ROOT/index.html` — 아래 두 섹션을 가진 단일 페이지:

1. **현황 패널** — 최신 시스템 지표 (항상 맨 위, 카드 형태)
2. **Docker 패널** — 컨테이너 5개의 상태 (테이블)
3. **히스토리 로그** — data.html의 과거 데이터 목록

## 기술 스택

- HTML + Tailwind CSS (CDN)
- 순수 JavaScript (fetch로 data.html / dockerstats.html 로드)
- 별도 빌드 없음 — 파일 하나로 동작

## 단계

1. `tools/check_temperature.sh` 출력 구조 분석 → 파싱 방법 확정
2. `tools/build_dashboard.sh` 작성 — index.html 생성 스크립트
3. 서버의 cron에 등록 (check_temperature.sh 직후 실행)
4. 브라우저에서 확인

## 로그인과 민감정보 가리기

- 아이디/비번은 도커 환경변수 `HOME_ID`, `HOME_PW`로만 넣는다. 둘 중 하나라도 없으면 로그인 버튼이 안 보이고 항상 가려진 상태다.
- 가리는 일은 브라우저가 아니라 서버(`stats.jsp`)가 한다. 로그인 전에는 원본 값이 브라우저로 나가지 않는다.
- 로그인 전에 보이는 값: 측정 시각, CPU, 온도, 각 사용률(%). 나머지는 모두 `****`. 새 항목이 추가되면 자동으로 가려지며, 공개하려면 `stats.jsp`의 허용 목록에 넣는다.
- System Log는 로그인해야 보인다. 로그인 전에는 최신 값 1건과 그래프용 24시간치(시각, CPU, 메모리 %)만 서버가 보낸다.
- `data.html`, `dockerstats.html`은 `WEB-INF/web.xml`에서 직접 접속을 막는다(403).
- 배포할 때 `index.jsp`, `stats.jsp`, `auth.jsp`, `WEB-INF/`를 함께 올리고 톰캣을 재시작한다.
- 배포 후 확인: `/data.html`과 `/dockerstats.html`이 403이어야 한다. 열리면 `WEB-INF/`가 빠졌거나 재시작이 안 된 것이다.
- 로그인은 30분 동안 요청이 없으면 풀린다. 같은 IP에서 5번 틀릴 때마다 5분 → 30분 → 2시간 잠긴다.
- 접속자 IP는 nginx가 넘겨주는 `X-Real-IP`로 구분한다. nginx 설정에서 `proxy_set_header X-Real-IP $remote_addr;`를 지우면 모든 접속자가 함께 잠긴다. 톰캣 8080 포트는 외부에 직접 열지 않는다(IP를 속일 수 있음).
- 로그인 실패는 `docker logs 컨테이너이름 | grep "LOGIN FAIL"`로 확인한다.

## 문제가 생겼을 때

- **파싱 깨짐**: `data.html` 샘플을 `.tmp/`에 복사한 뒤 파싱 로직 검증
- **Docker 컨테이너 수 변동**: 스크립트가 고정 컬럼(14개씩)으로 파싱 중 — 컨테이너 수 바뀌면 `check_temperature.sh` 수정 필요
- **cron 등록 오류**: 미니서버에서 `crontab -l`로 현재 등록 상태 확인

## 현재 상태

- [ ] check_temperature.sh 출력 구조 분석 완료
- [ ] dashboard HTML 설계
- [ ] build_dashboard.sh 작성
- [ ] 서버 배포 및 cron 등록

# AI 에이전트의 지침

아띠 스튜디오 패키지입니다. 만들고 배포하는 규칙은 아띠 스튜디오 저장소(`SaAkSin/arti-studio`)의 `docs/package-authoring.md`를 따릅니다.

- 고친 뒤에 `ARTI_STUDIO=<아띠 스튜디오의 폴더> tests/run.sh`를 실행합니다. 라이브러리가 없으면 먼저 `scripts/build-ffmpeg.sh linux64`를 실행합니다.
- 유닛을 더하면 `.dpk`의 `contains`에도 적습니다.
- FFmpeg의 빌드에 `--enable-gpl`, `--enable-nonfree`나 x264, x265를 넣지 않습니다.
- 운영체제의 디코더와 인코더를 먼저 씁니다.
- FFmpeg의 레코드에 필드를 더하면 `tests/Layout.dpr`에도 더합니다. 여기서 헤더와 비교합니다.
- FFmpeg을 부르는 동안에는 `MaskFloatErrors`를 쓰고, 그 사이에서 예외가 밖으로 나가지 않게 합니다.
- 소스의 주석은 영어로, 문서와 커밋 메시지는 한국어로 씁니다.
- 릴리스와 버전 태그는 사용자가 정합니다.

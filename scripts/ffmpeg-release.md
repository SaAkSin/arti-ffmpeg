arti-ffmpeg이 앱에 함께 넣는 FFmpeg 9.1의 라이브러리입니다. 패키지의 버전이 아니라 라이브러리 파일을 보관하는 릴리스입니다. 아띠 스튜디오와 `arti`가 필요한 파일을 자동으로 받으므로 직접 내려받지 않아도 됩니다.

| 파일 | 플랫폼 | 운영체제의 코덱 | 필요한 것 |
| --- | --- | --- | --- |
| `macos-arm64.tar.gz` | macOS Apple Silicon | VideoToolbox, AudioToolbox | macOS 11.0 이상 |
| `macos-x64.tar.gz` | macOS Intel | VideoToolbox, AudioToolbox | macOS 11.0 이상 |
| `linux64.tar.gz` | 리눅스 x86-64 | VA-API, NVIDIA(NVDEC, NVENC). 없어도 열립니다 | glibc 2.28 이상, zlib |
| `win64.tar.gz` | 윈도우즈 x86-64 | D3D11VA, DXVA2, Media Foundation | 윈도우즈 10 이상 |
| `ffmpeg-9.1-source.tar.gz` | | | 위의 파일을 만든 소스 전체와 빌드 스크립트 |

- **라이선스:** FFmpeg은 FFmpeg 프로젝트의 소프트웨어이고 LGPL 2.1 이상입니다. GPL인 부분과 x264, x265는 넣지 않았습니다. 압축 파일마다 라이선스와 빌드 옵션(`NOTICE.txt`)이 들어 있습니다.
- **소스:** 고치지 않은 FFmpeg의 태그 `n9.1`입니다. `arti-ffmpeg/scripts/build-ffmpeg.sh`로 똑같이 만들 수 있습니다.
- **주의:** `arti.json`이 이 릴리스의 주소와 해시를 가리킵니다. 파일을 바꾸거나 지우지 마세요. 소스도 라이브러리를 배포하는 동안 함께 두어야 합니다.

`arti.json`에 적을 해시:

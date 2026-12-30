# 아띠 FFmpeg
> 동영상과 음악 파일의 정보를 읽고 썸네일을 만드는 아띠 스튜디오 컴포넌트

[FFmpeg](https://ffmpeg.org) 9.1을 씁니다. 영상은 **운영체제의 디코더**로 풀고, 운영체제가 못 하는 파일만 FFmpeg의 디코더로 풉니다. 찾는 말: 동영상, 비디오, 미디어 정보, 썸네일, 미리 보기 그림, 앨범 표지, video, media info, thumbnail, ffprobe, `TFFMediaInfo`, `TFFThumbnailer`.

## 설치

프로젝트 폴더에서 `arti add saaksin/arti-ffmpeg`을 실행합니다. 저장소를 직접 받았다면 아띠 스튜디오의 **Component > Install Packages...**에서 **Add File...**을 누르고 `packages/ArtiFFmpegComponents.dpk`를 고릅니다.

FFmpeg은 따로 설치하지 않습니다. 아띠 스튜디오 0.2.2 이상에서 이 컴포넌트를 쓰는 프로그램을 빌드하면 라이브러리가 함께 들어갑니다. IDE 밖에서 컴파일했으면 `arti bundle <프로그램>`을 실행합니다. 받는 크기는 9~11MB, 앱에서 차지하는 크기는 25MB쯤입니다.

## 사용 예

팔레트의 **Media** 쪽에서 `TFFMediaInfo`와 `TFFThumbnailer`를 폼에 놓습니다.

```pascal
procedure TForm1.OpenButtonClick(Sender: TObject);
var
  Picture: TBitmap;
begin
  if not OpenDialog1.Execute then Exit;
  FFMediaInfo1.FileName := OpenDialog1.FileName;
  Memo1.Text := FFMediaInfo1.Description;
  if not FFMediaInfo1.HasVideo then Exit;
  Picture := FFThumbnailer1.Grab(OpenDialog1.FileName, 5.0);
  try
    Image1.Picture.Assign(Picture);
  finally
    Picture.Free;
  end;
end;
```

`Description`은 이렇게 나옵니다.

```text
QuickTime / MOV, 0:00:03
Video: h264 (High), 320 x 180, 10 fps
Audio: aac (LC), 48000 Hz, stereo, kor
```

## TFFMediaInfo

| 속성, 메서드 | 뜻 |
| --- | --- |
| `FileName` | 이 컴퓨터에 있는 파일. 처음 물을 때 엽니다 |
| `Duration` | 길이(초) |
| `HasVideo`, `HasAudio` | 영상과 소리가 있는지. 앨범 표지는 영상으로 치지 않습니다 |
| `Video`, `Audio` | 가장 알맞은 스트림(`TMediaStream`): 코덱, 크기, 회전, 초당 그림 수, HDR, 표본 수, 채널, 언어 |
| `Tags` | 제목, 만든 사람 같은 태그. `Tags.Values['title']` |
| `Description` | 위의 내용을 글로 |
| `Media` | 연 파일(`TMediaFile`). 모든 스트림(`Streams`)과 챕터(`Chapters`)가 있습니다 |
| `Open`, `Close`, `IsOpen` | 미리 열기와 닫기 |

## TFFThumbnailer

| 속성, 메서드 | 뜻 |
| --- | --- |
| `Grab(FileName, Seconds)` | 그 시각에 보이는 그림을 `TBitmap`으로. 받은 쪽이 `Free`합니다 |
| `Grab(FileName)` | 표지가 있으면 표지, 없으면 길이의 10% 자리의 그림 |
| `MaxWidth`, `MaxHeight` | 이 크기에 맞게 줄입니다(320). 비율은 그대로이고 원본보다 키우지 않습니다. 0이면 제한이 없습니다 |
| `Exact` | `False`이면 그 시각보다 조금 앞의 그림을 빨리 찾습니다 |
| `Decoder` | `mdAuto`(운영체제 먼저, 안 되면 FFmpeg), `mdSystem`(운영체제만, 안 되면 오류), `mdBuiltIn`(FFmpeg만) |
| `Position`, `SystemDecoder` | 마지막 그림의 시각과, 그것을 푼 운영체제의 디코더. FFmpeg이 풀었으면 비어 있습니다 |

휴대 전화로 세워 찍은 영상은 바로 세우고, 픽셀이 정사각형이 아닌 영상은 보이는 비율로 만듭니다.

## 코드에서만 쓰기

유닛 `ArtiFFmpeg.Media`는 VCL을 쓰지 않아 서버 프로그램에서도 됩니다. 그림은 `TMediaPicture`의 `Pixels`(파랑, 초록, 빨강, 알파)로 받습니다.

```pascal
Media := TMediaFile.Create('holiday.mp4');
try
  WriteLn(Media.Duration:0:1, '초');
  Picture := Media.Grab(5.0, 320, 320);
finally
  Media.Free;
end;
```

파일 하나는 한 번에 한 스레드에서만 씁니다. 파일을 따로 열면 여러 스레드에서 함께 써도 됩니다. 오래 걸리는 파일이 있으니 화면이 있는 앱에서는 스레드에서 부르는 것이 좋습니다.

## 플랫폼

| 플랫폼 | 운영체제의 디코더 | 라이브러리에 들어 있는 인코더(다음 단계에서 씁니다) |
| --- | --- | --- |
| macOS 11 이상 | VideoToolbox | VideoToolbox, AudioToolbox |
| 윈도우즈 10 이상 | D3D11VA, DXVA2 | Media Foundation |
| 리눅스 x86-64(glibc 2.28 이상) | VA-API, NVIDIA의 NVDEC | VA-API, NVENC |

리눅스에는 모든 컴퓨터에 있는 디코더와 인코더가 없습니다. 그래픽 카드와 드라이버에 따라 되고, 서버에는 대개 없습니다. 디코딩은 FFmpeg이 대신하지만, H.264로 저장하는 일은 대신할 것이 없습니다. libva가 없는 컴퓨터에서도 라이브러리는 열립니다.

## 아직 안 되는 것

- **AV1**: FFmpeg에 자체 디코더가 없어, 운영체제나 그래픽 카드가 AV1을 풀 수 있을 때만 됩니다.
- **HDR**: 그림은 나오지만 밝기를 일반 화면에 맞게 바꾸지 않아 흐리게 보입니다.
- 변환, 자르기, 재생, 인터넷 주소의 영상
- 소리는 정보만 읽습니다.

## 라이브러리

FFmpeg의 `avutil`, `swresample`, `swscale`, `avcodec`, `avformat`입니다. 프로그램에 링크하지 않고 처음 쓸 때 엽니다. 라이브러리가 없어도 프로그램은 시작되고, 파일을 열 때 `EFFmpeg`이 납니다. 직접 빌드한 9.1을 쓰려면 환경 변수 `ARTI_FFMPEG`에 폴더를 적습니다.

### 새로 만들기

1. `scripts/build-ffmpeg.sh`의 태그와 커밋을 고치고, 큰 버전이 바뀌면 `src/ArtiFFmpeg.Lib.pas`의 버전과 레코드도 고칩니다. `tests/run-media.sh`가 레코드를 헤더와 비교합니다.
2. `scripts/publish-ffmpeg.sh`의 `RELEASE`를 새 이름으로 바꿉니다.
3. `main`에 병합하면 GitHub Actions의 **Libraries**가 네 플랫폼에서 빌드하고 시험한 뒤 릴리스를 만듭니다. 릴리스에는 라이브러리와 그 소스가 함께 들어갑니다.
4. 작업의 요약에 나온 해시와 릴리스의 주소를 `arti.json`의 `libraries`에 적습니다.
5. 패키지의 새 버전 태그를 올립니다.

## 시험

```sh
scripts/build-ffmpeg.sh linux64    # 처음 한 번. 몇 분 걸립니다
ARTI_STUDIO=../arti-studio tests/run.sh
```

`tests/run-media.sh`는 Free Pascal만 있으면 되고, 컴포넌트와 팔레트의 시험은 뺍니다.

## 라이선스

이 패키지는 [MIT](LICENSE)입니다. FFmpeg은 [LGPL 2.1 이상](https://www.ffmpeg.org/legal.html)이고, 소스가 공개되지 않은 앱에도 함께 넣을 수 있습니다. 앱을 배포할 때는 이것을 지킵니다.

- 빌드할 때 함께 들어간 `licenses` 폴더(Mac의 앱은 `Contents/Resources/Licenses`)를 빼지 않습니다.
- 앱의 정보 창이나 설명서에 FFmpeg을 LGPL 2.1로 쓴다고 적습니다.
- 쓴 라이브러리의 소스를 앱을 내려받는 곳에서 함께 받을 수 있게 합니다. 릴리스의 `ffmpeg-9.1-source.tar.gz`입니다.
- 사용자가 라이브러리를 바꾸거나 그러려고 분석하는 것을 이용 약관으로 막지 않습니다.

특허는 별개입니다. H.264, H.265, AAC 같은 형식은 앱을 파는 회사에 특허료가 생길 수 있고, 디코더도 해당됩니다. H.264의 조건은 [Via LA](https://www.via-la.com/licensing-2/avc-h-264/avc-h-264-license-fees)에 있습니다.

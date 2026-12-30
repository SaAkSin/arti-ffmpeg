unit ComponentsTest;

interface

uses
  SysUtils, Classes, TestFramework, Vcl.Graphics, ArtiFFmpeg.Lib, ArtiFFmpeg.Media, ArtiFFmpeg.Components;

type
  TComponentsTest = class(TTestCase)
  private
    function Media(const Name: string): string;
  published
    procedure TestInfo;
    procedure TestInfoOfAnotherFile;
    procedure TestInfoErrors;
    procedure TestThumbnail;
    procedure TestThumbnailOfCover;
    procedure TestDefaults;
  end;

implementation

const
  Main = '세 가지 색.mp4';

function TComponentsTest.Media(const Name: string): string;
begin
  Result := IncludeTrailingPathDelimiter(GetEnvironmentVariable('ARTI_FFMPEG_MEDIA')) + Name;
end;

procedure TComponentsTest.TestInfo;
var
  Info: TFFMediaInfo;
begin
  Info := TFFMediaInfo.Create(nil);
  try
    Info.FileName := Media(Main);
    CheckFalse(Info.IsOpen);
    CheckTrue(Info.HasVideo);
    CheckTrue(Info.IsOpen);
    CheckTrue(Info.HasAudio);
    CheckEquals(320, Info.Video.Width);
    CheckEquals('aac', Info.Audio.Codec);
    CheckEquals('세 가지 색', Info.Tags.Values['title']);
    CheckTrue(Pos('QuickTime / MOV, 0:00:03', Info.Description) = 1, Info.Description);
    CheckTrue(Pos('Video: h264 (High), 320 x 180, 10 fps', Info.Description) > 0, Info.Description);
    CheckTrue(Pos('Audio: aac (LC), 48000 Hz, stereo, kor', Info.Description) > 0, Info.Description);
  finally
    Info.Free;
  end;
end;

procedure TComponentsTest.TestInfoOfAnotherFile;
var
  Info: TFFMediaInfo;
begin
  Info := TFFMediaInfo.Create(nil);
  try
    Info.FileName := Media(Main);
    Info.Open;
    Info.FileName := Media('cover.mp3');
    CheckFalse(Info.IsOpen);
    CheckFalse(Info.HasVideo);
    CheckEquals('mp3', Info.Audio.Codec);
    CheckTrue(Pos('Cover: png, 64 x 48', Info.Description) > 0, Info.Description);
  finally
    Info.Free;
  end;
end;

procedure TComponentsTest.TestInfoErrors;
var
  Info: TFFMediaInfo;
begin
  Info := TFFMediaInfo.Create(nil);
  try
    try
      Info.Open;
      Fail('No file name');
    except
      on EFFmpeg do;
    end;
    Info.FileName := Media('cover.mp3');
    try
      Info.Video;
      Fail('No video');
    except
      on EFFmpeg do;
    end;
  finally
    Info.Free;
  end;
end;

procedure TComponentsTest.TestThumbnail;
var
  Thumbnailer: TFFThumbnailer;
  Bitmap: TBitmap;
  Pixel: PByte;
begin
  Thumbnailer := TFFThumbnailer.Create(nil);
  try
    Thumbnailer.MaxWidth := 100;
    Bitmap := Thumbnailer.Grab(Media(Main), 2.5);
    try
      CheckEquals(100, Bitmap.Width);
      CheckEquals(56, Bitmap.Height);
      CheckEquals(2.5, Thumbnailer.Position, 0.001);
      Pixel := Bitmap.ScanLine[50];
      Inc(Pixel, 90 * 4);
      CheckTrue((Pixel[0] > 230) and (Pixel[1] < 25) and (Pixel[2] < 25), 'blue');
      CheckEquals(255, Pixel[3]);
    finally
      Bitmap.Free;
    end;
    { A tenth of three seconds, in the red one }
    Thumbnailer.Decoder := mdBuiltIn;
    Bitmap := Thumbnailer.Grab(Media(Main));
    try
      CheckEquals(0.3, Thumbnailer.Position, 0.11);
      CheckEquals('', Thumbnailer.SystemDecoder);
      Pixel := Bitmap.ScanLine[50];
      Inc(Pixel, 90 * 4);
      CheckTrue((Pixel[0] < 25) and (Pixel[2] > 230), 'red');
    finally
      Bitmap.Free;
    end;
  finally
    Thumbnailer.Free;
  end;
end;

procedure TComponentsTest.TestThumbnailOfCover;
var
  Thumbnailer: TFFThumbnailer;
  Bitmap: TBitmap;
begin
  Thumbnailer := TFFThumbnailer.Create(nil);
  try
    Bitmap := Thumbnailer.Grab(Media('cover.mp3'));
    try
      CheckEquals(64, Bitmap.Width);
      CheckEquals(48, Bitmap.Height);
    finally
      Bitmap.Free;
    end;
  finally
    Thumbnailer.Free;
  end;
end;

procedure TComponentsTest.TestDefaults;
var
  Thumbnailer: TFFThumbnailer;
begin
  Thumbnailer := TFFThumbnailer.Create(nil);
  try
    CheckEquals(320, Thumbnailer.MaxWidth);
    CheckEquals(320, Thumbnailer.MaxHeight);
    CheckTrue(Thumbnailer.Exact);
    CheckTrue(Thumbnailer.Decoder = mdAuto);
    Thumbnailer.MaxWidth := -1;
    CheckEquals(0, Thumbnailer.MaxWidth);
  finally
    Thumbnailer.Free;
  end;
end;

initialization
  RegisterTest(TComponentsTest.Suite);
end.

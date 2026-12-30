{ Tests ArtiFFmpeg.Media with the files of tests/media, whose directory it is given. It needs only Free Pascal and the
  libraries, which ARTI_FFMPEG names.

  The videos show red, green and blue for a second each, with ten pictures in a second. The upper left quarter is white.
  With --system the decoder of the operating system has to work for H.264. }
program MediaTests;

{$mode delphi}{$H+}
{$ifdef MSWINDOWS}{$APPTYPE CONSOLE}{$endif}

uses
  {$ifdef UNIX}cthreads, cwstring,{$endif}
  SysUtils, Classes, Math, ArtiFFmpeg.Lib, ArtiFFmpeg.Media;

const
  Colors: array[0..2] of Cardinal = ($FF0000, $00FF00, $0000FF);
  { "Three colors" in Korean }
  Main = #$EC#$84#$B8' '#$EA#$B0#$80#$EC#$A7#$80' '#$EC#$83#$89;

var
  Failures: Integer = 0;
  Dir, DivisionAtStart: string;

{ Which exception a division by zero raises, or its result }
function Division: string;
var
  Zero: Double;
begin
  Zero := 0;
  try
    Result := FloatToStr(1 / Zero);
  except
    on E: Exception do
      Result := E.ClassName;
  end;
end;

procedure Check(const Name: string; Good: Boolean; const Found: string = '');
begin
  if Good then
    WriteLn('ok   ', Name)
  else
  begin
    WriteLn('FAIL ', Name, ' ', Found);
    Inc(Failures);
  end;
end;

procedure CheckText(const Name, Wanted, Found: string);
begin
  Check(Name, Wanted = Found, '"' + Found + '" instead of "' + Wanted + '"');
end;

procedure CheckNumber(const Name: string; Wanted, Found, Room: Double);
begin
  Check(Name, Abs(Wanted - Found) <= Room, Format('%g instead of %g', [Found, Wanted]));
end;

{ Red, green and blue at a place from 0 to 1 }
function ColorAt(const Picture: TMediaPicture; X, Y: Double): Cardinal;
var
  Place: Integer;
begin
  Place := (Trunc(Y * Picture.Height) * Picture.Width + Trunc(X * Picture.Width)) * 4;
  Result := Picture.Pixels[Place + 2] shl 16 or Picture.Pixels[Place + 1] shl 8 or Picture.Pixels[Place];
end;

procedure CheckColor(const Name: string; const Picture: TMediaPicture; X, Y: Double; Wanted: Cardinal);
var
  Found: Cardinal;
  I: Integer;
  Good: Boolean;
begin
  Found := ColorAt(Picture, X, Y);
  Good := True;
  for I := 0 to 2 do
    Good := Good and (Abs(Integer(Found shr (I * 8) and 255) - Integer(Wanted shr (I * 8) and 255)) <= 24);
  Check(Name, Good, Format('%.6x instead of %.6x', [Found, Wanted]));
end;

procedure CheckSize(const Name: string; const Picture: TMediaPicture; Width, Height: Integer);
begin
  Check(Name, (Picture.Width = Width) and (Picture.Height = Height) and
    (Length(Picture.Pixels) = Width * Height * 4), Format('%d x %d', [Picture.Width, Picture.Height]));
end;

function Open(const Name: string): TMediaFile;
begin
  Result := TMediaFile.Create(Dir + Name);
end;

procedure TestInfo;
var
  Media: TMediaFile;
  Item: TMediaStream;
begin
  Media := Open(Main + '.mp4');
  try
    CheckText('format', 'QuickTime / MOV', Media.FormatName);
    CheckNumber('duration', 3, Media.Duration, 0.1);
    Check('bits in a second', Media.BitRate > 1000);
    CheckText('tag', Main, Media.Tags.Values['title']);
    CheckNumber('chapters', 2, Length(Media.Chapters), 0);
    CheckNumber('second chapter', 1, Media.Chapters[1].StartTime, 0.001);
    Check('its title', Media.Chapters[1].Title <> '');
    Item := Media.Streams[Media.Video];
    CheckText('codec', 'h264', Item.Codec);
    CheckText('profile', 'High', Item.Profile);
    CheckText('pixels', 'yuv420p', Item.PixelFormat);
    CheckNumber('width', 320, Item.Width, 0);
    CheckNumber('height', 180, Item.ShownHeight, 0);
    CheckNumber('pictures in a second', 10, Item.FrameRate, 0.001);
    CheckNumber('not turned', 0, Item.Rotation, 0);
    Check('not HDR', not Item.IsHdr);
    Item := Media.Streams[Media.Audio];
    CheckText('sound', 'aac', Item.Codec);
    CheckText('language', 'kor', Item.Language);
    CheckText('layout', 'stereo', Item.ChannelLayout);
    CheckNumber('channels', 2, Item.Channels, 0);
    CheckNumber('samples', 48000, Item.SampleRate, 0);
    CheckNumber('no cover', -1, Media.Cover, 0);
  finally
    Media.Free;
  end;

  Media := Open('hdr.mp4');
  try
    Check('HDR', Media.Streams[Media.Video].IsHdr);
  finally
    Media.Free;
  end;
end;

procedure TestGrab(Decoder: TMediaDecoder; const Name: string);
var
  Media: TMediaFile;
  Picture: TMediaPicture;
  I: Integer;
begin
  Media := Open(Main + '.mp4');
  try
    { Backwards, so that it has to go back in the file }
    for I := 2 downto 0 do
    begin
      Picture := Media.Grab(I + 0.5, 0, 0, Decoder);
      CheckColor(Format('%s: color of second %d', [Name, I]), Picture, 0.75, 0.75, Colors[I]);
      CheckColor(Name + ': white corner', Picture, 0.2, 0.2, $FFFFFF);
      CheckNumber(Name + ': time', I + 0.5, Picture.Position, 0.001);
    end;
    WriteLn('     ', Name, ' was decoded by ', Picture.SystemDecoder, ' (empty: FFmpeg)');
    if Decoder = mdBuiltIn then
      CheckText(Name + ': by FFmpeg', '', Picture.SystemDecoder);
    if Decoder = mdSystem then
      Check(Name + ': by the system', Picture.SystemDecoder <> '');
    CheckSize(Name + ': size', Picture, 320, 180);
    CheckSize(Name + ': smaller', Media.Grab(0, 160, 160, Decoder), 160, 90);
    CheckSize(Name + ': odd size', Media.Grab(0, 0, 77, Decoder), 137, 77);
    CheckSize(Name + ': never larger', Media.Grab(0, 5000, 5000, Decoder), 320, 180);
    CheckNumber(Name + ': between two pictures', 1.2, Media.Grab(1.27, 0, 0, Decoder).Position, 0.001);
    CheckNumber(Name + ': after the end', 2.9, Media.Grab(100, 0, 0, Decoder).Position, 0.001);
    CheckNumber(Name + ': before the start', 0, Media.Grab(-5, 0, 0, Decoder).Position, 0.001);
    CheckNumber(Name + ': without Exact', 0, Media.Grab(0.9, 0, 0, Decoder, False).Position, 0.001);
  finally
    Media.Free;
  end;
end;

procedure TestKinds;
var
  Media: TMediaFile;
  Picture: TMediaPicture;
  Problem: string;
begin
  { It has to be turned by 90 degrees clockwise, so the white quarter gets to the upper right. }
  Media := Open('turned.mp4');
  try
    CheckNumber('turned by', 90, Media.Streams[Media.Video].Rotation, 0);
    CheckNumber('width of the turned one', 180, Media.Streams[Media.Video].ShownWidth, 0);
    Picture := Media.Grab(1.5, 0, 160);
    CheckSize('turned size', Picture, 90, 160);
    CheckColor('turned corner', Picture, 0.75, 0.25, $FFFFFF);
    CheckColor('turned color', Picture, 0.25, 0.25, Colors[1]);
  finally
    Media.Free;
  end;

  Media := Open('wide-hevc.mp4');
  try
    CheckText('HEVC', 'hevc', Media.Streams[Media.Video].Codec);
    Picture := Media.Grab(2.5);
    CheckSize('pixels that are not square', Picture, 640, 180);
    CheckColor('HEVC color', Picture, 0.75, 0.75, Colors[2]);
    WriteLn('     HEVC was decoded by ', Picture.SystemDecoder, ' (empty: FFmpeg)');
  finally
    Media.Free;
  end;

  Media := Open('vp9.webm');
  try
    Picture := Media.Grab(1.5);
    CheckColor('VP9 color', Picture, 0.75, 0.75, Colors[1]);
  finally
    Media.Free;
  end;

  { FFmpeg has no AV1 decoder of its own. Either the system can do it, or there is an error. }
  Media := Open('av1.mp4');
  try
    Problem := '';
    try
      Picture := Media.Grab(1.5);
      CheckColor('AV1 color', Picture, 0.75, 0.75, Colors[1]);
    except
      on E: EFFmpeg do
        Problem := E.Message;
    end;
    Check('AV1 by the system, or an error that says why', (Problem = '') or (Pos('AV1 needs', Problem) = 1), Problem);
  finally
    Media.Free;
  end;

  Media := Open('cover.mp3');
  try
    CheckNumber('no video next to a cover', -1, Media.Video, 0);
    CheckText('title of the song', 'Song', Media.Tags.Values['title']);
    Picture := Media.GrabCover(32, 32);
    CheckSize('cover', Picture, 32, 24);
    CheckColor('cover corner', Picture, 0.2, 0.2, $FFFFFF);
    CheckColor('cover color', Picture, 0.75, 0.75, Colors[1]);
  finally
    Media.Free;
  end;
end;

procedure TestErrors;

  function ErrorOf(const Name: string; Grab: Boolean): string;
  var
    Media: TMediaFile;
  begin
    Result := '';
    Media := nil;
    try
      try
        Media := Open(Name);
        if Grab then
          Media.Grab(0);
      except
        on E: EFFmpeg do
          Result := E.Message;
      end;
    finally
      Media.Free;
    end;
  end;

var
  Text: string;
begin
  Check('no such file', Pos('is not there', ErrorOf('nothing.mp4', False)) > 0);
  Text := ErrorOf('broken.mp4', False);
  Check('no media', Pos('cannot be opened: Invalid data', Text) > 0, Text);
  Check('a song has no picture', Pos('There is no video', ErrorOf('cover.mp3', True)) > 0);
  { The program still notices its own mistakes, in the way of this system. }
  CheckText('division by zero', DivisionAtStart, Division);
end;

var
  Problem, Name: string;
  NeedsSystem: Boolean;
  I: Integer;
begin
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  DivisionAtStart := Division;
  if not HasFFmpeg(Problem) then
  begin
    WriteLn('FAIL ', Problem);
    Halt(1);
  end;
  WriteLn('FFmpeg ', FFmpegVersion, ', ', FFmpegLicense);
  Check('LGPL', FFmpegLicense = 'LGPL version 2.1 or later');
  Check('nothing under the GPL', (Pos('--enable-gpl', FFmpegConfiguration) = 0) and
    (Pos('--enable-nonfree', FFmpegConfiguration) = 0));
  Dir := IncludeTrailingPathDelimiter(ExpandFileName(ParamStr(1)));
  NeedsSystem := False;
  for I := 2 to ParamCount do
    NeedsSystem := NeedsSystem or (ParamStr(I) = '--system');
  Write('     Decoders of the system:');
  for Name in SystemDecoders do
    Write(' ', Name);
  WriteLn;
  try
    TestInfo;
    TestGrab(mdBuiltIn, 'built in');
    TestGrab(mdAuto, 'auto');
    if NeedsSystem then
      TestGrab(mdSystem, 'system')
    else if Length(SystemDecoders) = 0 then
    begin
      Problem := '';
      try
        TestGrab(mdSystem, 'system');
      except
        on E: EFFmpeg do
          Problem := E.Message;
      end;
      Check('mdSystem without one', Pos('decoder of the system', Problem) > 0, Problem);
    end;
    TestKinds;
    TestErrors;
  except
    on E: Exception do
      Check(E.ClassName, False, E.Message);
  end;
  if Failures > 0 then
  begin
    WriteLn(Failures, ' failed.');
    Halt(1);
  end;
  WriteLn('All passed.');
end.

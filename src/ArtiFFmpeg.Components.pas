{ Components that say what a file with video or sound contains, and that take thumbnails out of it. ArtiFFmpeg.Media does
  the work. }
unit ArtiFFmpeg.Components;

{$mode delphi}{$H+}

interface

uses
  SysUtils, Classes, Vcl.Graphics, ArtiFFmpeg.Media;

type
  TMediaDecoder = ArtiFFmpeg.Media.TMediaDecoder;

  { What a file contains. It opens the file with the first question. }
  TFFMediaInfo = class(TComponent)
  private
    FFileName: string;
    FMedia: TMediaFile;
    procedure SetFileName(const Value: string);
    function GetIsOpen: Boolean;
    function GetMedia: TMediaFile;
    function GetDuration: Double;
    function GetHasVideo: Boolean;
    function GetHasAudio: Boolean;
    function GetVideo: TMediaStream;
    function GetAudio: TMediaStream;
    function GetTags: TStrings;
  public
    destructor Destroy; override;
    procedure Open;
    procedure Close;
    { All in lines, such as "Video: h264 (High), 1920 x 1080, 29.97 fps" }
    function Description: string;
    property IsOpen: Boolean read GetIsOpen;
    { The open file. It belongs to the component. }
    property Media: TMediaFile read GetMedia;
    { Seconds }
    property Duration: Double read GetDuration;
    property HasVideo: Boolean read GetHasVideo;
    property HasAudio: Boolean read GetHasAudio;
    { The best streams of their kind. An error when there is none }
    property Video: TMediaStream read GetVideo;
    property Audio: TMediaStream read GetAudio;
    property Tags: TStrings read GetTags;
  published
    property FileName: string read FFileName write SetFileName;
  end;

  { Takes small pictures out of videos }
  TFFThumbnailer = class(TComponent)
  private
    FMaxWidth, FMaxHeight: Integer;
    FDecoder: TMediaDecoder;
    FExact: Boolean;
    FPosition: Double;
    FSystemDecoder: string;
    procedure SetMaxWidth(Value: Integer);
    procedure SetMaxHeight(Value: Integer);
    function BitmapOf(const Picture: TMediaPicture): TBitmap;
  public
    constructor Create(AOwner: TComponent); override;
    { The picture at a time in seconds. The caller frees it. }
    function Grab(const FileName: string; Seconds: Double): TBitmap; overload;
    { One that says something about the file: the cover, or else the picture after a tenth of the video }
    function Grab(const FileName: string): TBitmap; overload;
    { The time of the last picture, and what of the system decoded it. Empty when FFmpeg did it itself }
    property Position: Double read FPosition;
    property SystemDecoder: string read FSystemDecoder;
  published
    { The picture fits into this size and keeps its proportions. It never gets larger than the video. 0 is no limit. }
    property MaxWidth: Integer read FMaxWidth write SetMaxWidth default 320;
    property MaxHeight: Integer read FMaxHeight write SetMaxHeight default 320;
    { mdAuto takes the decoder of the operating system, and that of FFmpeg when the system has none for the file. }
    property Decoder: TMediaDecoder read FDecoder write FDecoder default mdAuto;
    { False takes a picture shortly before the time, which is faster. }
    property Exact: Boolean read FExact write FExact default True;
  end;

{ 0:05:07 }
function TextOfTime(Seconds: Double): string;

implementation

uses
  ArtiFFmpeg.Lib;

function TextOfTime(Seconds: Double): string;
var
  Whole: Int64;
begin
  Whole := Trunc(Seconds);
  Result := Format('%d:%.2d:%.2d', [Whole div 3600, Whole div 60 mod 60, Whole mod 60]);
end;

{ TFFMediaInfo }

destructor TFFMediaInfo.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TFFMediaInfo.SetFileName(const Value: string);
begin
  if FFileName = Value then Exit;
  Close;
  FFileName := Value;
end;

procedure TFFMediaInfo.Open;
begin
  if FMedia <> nil then Exit;
  if FFileName = '' then
    raise EFFmpeg.Create('FileName is empty.');
  FMedia := TMediaFile.Create(FFileName);
end;

procedure TFFMediaInfo.Close;
begin
  FreeAndNil(FMedia);
end;

function TFFMediaInfo.GetIsOpen: Boolean;
begin
  Result := FMedia <> nil;
end;

function TFFMediaInfo.GetMedia: TMediaFile;
begin
  Open;
  Result := FMedia;
end;

function TFFMediaInfo.GetDuration: Double;
begin
  Result := Media.Duration;
end;

function TFFMediaInfo.GetHasVideo: Boolean;
begin
  Result := Media.Video >= 0;
end;

function TFFMediaInfo.GetHasAudio: Boolean;
begin
  Result := Media.Audio >= 0;
end;

function TFFMediaInfo.GetVideo: TMediaStream;
begin
  if not HasVideo then
    raise EFFmpeg.CreateFmt('There is no video in %s.', [FFileName]);
  Result := FMedia.Streams[FMedia.Video];
end;

function TFFMediaInfo.GetAudio: TMediaStream;
begin
  if not HasAudio then
    raise EFFmpeg.CreateFmt('There is no sound in %s.', [FFileName]);
  Result := FMedia.Streams[FMedia.Audio];
end;

function TFFMediaInfo.GetTags: TStrings;
begin
  Result := Media.Tags;
end;

function TFFMediaInfo.Description: string;
var
  Lines: TStringList;
  Item: TMediaStream;
  Line, Codec: string;
  Settings: TFormatSettings;
begin
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Lines := TStringList.Create;
  try
    Lines.Add(Media.FormatName + ', ' + TextOfTime(Media.Duration));
    for Item in Media.Streams do
    begin
      Codec := Item.Codec;
      if Item.Profile <> '' then
        Codec := Codec + ' (' + Item.Profile + ')';
      case Item.Kind of
        mkVideo:
          if Item.IsCover then
            Line := Format('Cover: %s, %d x %d', [Codec, Item.ShownWidth, Item.ShownHeight])
          else
            Line := Format('Video: %s, %d x %d, %s fps', [Codec, Item.ShownWidth, Item.ShownHeight,
              FormatFloat('0.##', Item.FrameRate, Settings)]);
        mkAudio: Line := Format('Audio: %s, %d Hz, %s', [Codec, Item.SampleRate, Item.ChannelLayout]);
        mkSubtitle: Line := 'Subtitle: ' + Codec;
      else
        Line := 'Other: ' + Codec;
      end;
      if (Item.Language <> '') and (Item.Language <> 'und') then
        Line := Line + ', ' + Item.Language;
      Lines.Add(Line);
    end;
    Result := TrimRight(Lines.Text);
  finally
    Lines.Free;
  end;
end;

{ TFFThumbnailer }

constructor TFFThumbnailer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMaxWidth := 320;
  FMaxHeight := 320;
  FExact := True;
end;

procedure TFFThumbnailer.SetMaxWidth(Value: Integer);
begin
  if Value < 0 then
    Value := 0;
  FMaxWidth := Value;
end;

procedure TFFThumbnailer.SetMaxHeight(Value: Integer);
begin
  if Value < 0 then
    Value := 0;
  FMaxHeight := Value;
end;

function TFFThumbnailer.BitmapOf(const Picture: TMediaPicture): TBitmap;
var
  Y: Integer;
begin
  FPosition := Picture.Position;
  FSystemDecoder := Picture.SystemDecoder;
  Result := TBitmap.Create;
  try
    Result.PixelFormat := pf32bit;
    Result.SetSize(Picture.Width, Picture.Height);
    for Y := 0 to Picture.Height - 1 do
      Move(Picture.Pixels[Y * Picture.Width * 4], Result.ScanLine[Y]^, Picture.Width * 4);
  except
    Result.Free;
    raise;
  end;
end;

function TFFThumbnailer.Grab(const FileName: string; Seconds: Double): TBitmap;
var
  Media: TMediaFile;
begin
  Media := TMediaFile.Create(FileName);
  try
    Result := BitmapOf(Media.Grab(Seconds, FMaxWidth, FMaxHeight, FDecoder, FExact));
  finally
    Media.Free;
  end;
end;

function TFFThumbnailer.Grab(const FileName: string): TBitmap;
var
  Media: TMediaFile;
begin
  Media := TMediaFile.Create(FileName);
  try
    if Media.Cover >= 0 then
      Result := BitmapOf(Media.GrabCover(FMaxWidth, FMaxHeight))
    else
      Result := BitmapOf(Media.Grab(Media.Duration / 10, FMaxWidth, FMaxHeight, FDecoder, FExact));
  finally
    Media.Free;
  end;
end;

end.

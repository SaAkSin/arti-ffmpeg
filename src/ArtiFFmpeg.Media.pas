{ Reads what a file with video or sound contains, and takes pictures out of it. It needs no form, so servers can use it.
  ArtiFFmpeg.Components has the same as components. }
unit ArtiFFmpeg.Media;

{$mode delphi}{$H+}{$POINTERMATH ON}

interface

uses
  SysUtils, Classes, ArtiFFmpeg.Lib;

type
  { Who decodes the video.
    mdAuto     the operating system, and FFmpeg itself when the system cannot
    mdSystem   only the operating system. An error when it cannot
    mdBuiltIn  only FFmpeg }
  TMediaDecoder = (mdAuto, mdSystem, mdBuiltIn);

  TMediaKind = (mkVideo, mkAudio, mkSubtitle, mkOther);

  TMediaStream = record
    { From 0, in the order of the file }
    Index: Integer;
    Kind: TMediaKind;
    { Such as "h264", "H.264 / AVC / MPEG-4 AVC / MPEG-4 part 10" and "High" }
    Codec, CodecName, Profile: string;
    { Bits in a second, or 0 when the file does not say }
    BitRate: Int64;
    { Seconds, or 0 when the file does not say }
    Duration: Double;
    { Such as "kor" }
    Language, Title: string;
    IsDefault: Boolean;
    { A picture that belongs to the file, such as the cover of an album. Its kind is mkVideo. }
    IsCover: Boolean;
    { Video: the pixels in the file }
    Width, Height: Integer;
    { Video: the size in which it is shown, after turning it and with pixels that are not square }
    ShownWidth, ShownHeight: Integer;
    { Video: by how much it is turned clockwise to be shown: 0, 90, 180 or 270 }
    Rotation: Integer;
    { Video: pictures in a second. 0 for covers }
    FrameRate: Double;
    { Video: such as "yuv420p" }
    PixelFormat: string;
    { Video: PQ or HLG }
    IsHdr: Boolean;
    { Sound }
    SampleRate, Channels: Integer;
    { Sound: such as "stereo" and "fltp" }
    ChannelLayout, SampleFormat: string;
  end;
  TMediaStreams = array of TMediaStream;

  TMediaChapter = record
    { Seconds }
    StartTime, EndTime: Double;
    Title: string;
  end;
  TMediaChapters = array of TMediaChapter;

  TMediaPicture = record
    Width, Height: Integer;
    { From the top, without gaps: blue, green, red, alpha }
    Pixels: TBytes;
    { The time of the picture in seconds }
    Position: Double;
    { What of the system decoded it: "videotoolbox", "d3d11va", "dxva2", "vaapi" or "cuda". Empty when FFmpeg did. }
    SystemDecoder: string;
  end;

  { An open file. Only one thread may use it at a time. }
  TMediaFile = class
  private
    FContext: PAVFormatContext;
    FFileName, FFormat, FFormatName: string;
    FDuration: Double;
    FBitRate: Int64;
    FStreams: TMediaStreams;
    FChapters: TMediaChapters;
    FTags: TStringList;
    procedure Close;
    procedure Describe;
    function DescribeStream(Stream: PAVStream): TMediaStream;
    function StreamAt(Index: Integer): PAVStream;
    function GetTags: TStrings;
    function GetVideo: Integer;
    function GetAudio: Integer;
    function GetCover: Integer;
    function Decode(Stream: PAVStream; const Info: TMediaStream; Seconds: Double; Exact: Boolean; Device: PAVBufferRef;
      const DeviceName: string; MaxWidth, MaxHeight: Integer): TMediaPicture;
    function TryDecoders(Index: Integer; Seconds: Double; Exact: Boolean; MaxWidth, MaxHeight: Integer;
      Decoder: TMediaDecoder): TMediaPicture;
    function Take(Index: Integer; Seconds: Double; Exact: Boolean; MaxWidth, MaxHeight: Integer;
      Decoder: TMediaDecoder): TMediaPicture;
  public
    { Only files of this computer. A list of addresses, such as .m3u8, does not lead anywhere else. }
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    { The picture that is shown at this time. It keeps its proportions, fits into the size, and never gets larger than
      it is. A size of 0 is no limit. Without Exact it is the last one before that needs no others, which is faster. }
    function Grab(Seconds: Double; MaxWidth: Integer = 0; MaxHeight: Integer = 0; Decoder: TMediaDecoder = mdAuto;
      Exact: Boolean = True): TMediaPicture;
    { The cover that is in the file. Raises EFFmpeg when there is none. }
    function GrabCover(MaxWidth: Integer = 0; MaxHeight: Integer = 0): TMediaPicture;
    property FileName: string read FFileName;
    { Such as "mov,mp4,m4a,3gp,3g2,mj2" and "QuickTime / MOV" }
    property Format: string read FFormat;
    property FormatName: string read FFormatName;
    { Seconds, or 0 when it is not known }
    property Duration: Double read FDuration;
    property BitRate: Int64 read FBitRate;
    property Streams: TMediaStreams read FStreams;
    property Chapters: TMediaChapters read FChapters;
    { What the file says about itself, such as title=Holiday }
    property Tags: TStrings read GetTags;
    { The indexes of the best streams of their kind, or -1 }
    property Video: Integer read GetVideo;
    property Audio: Integer read GetAudio;
    property Cover: Integer read GetCover;
  end;

{ The decoders of the operating system that work on this computer, in the order in which they are tried. A device can be
  there and not know the format of a file. }
function SystemDecoders: TStringArray;

implementation

uses
  Math;

type
  EUseBuiltIn = class(EFFmpeg);

const
  { What each system has, the usual one first }
  {$if defined(DARWIN)}
  DeviceNames: array[0..0] of string = ('videotoolbox');
  {$elseif defined(MSWINDOWS)}
  DeviceNames: array[0..1] of string = ('d3d11va', 'dxva2');
  {$else}
  DeviceNames: array[0..1] of string = ('vaapi', 'cuda');
  {$endif}

function Text(Value: PAnsiChar): string;
begin
  if Value = nil then
    Result := ''
  else
    Result := Value;
end;

function Ratio(const Value: TAVRational): Double;
begin
  if (Value.Num <= 0) or (Value.Den <= 0) then
    Result := 0
  else
    Result := Value.Num / Value.Den;
end;

function Tag(Metadata: Pointer; const Name: string): string;
var
  Entry: PAVDictionaryEntry;
begin
  Entry := av_dict_iterate(Metadata, nil);
  while Entry <> nil do
  begin
    if SameText(Text(Entry.Key), Name) then
      Exit(Text(Entry.Value));
    Entry := av_dict_iterate(Metadata, Entry);
  end;
  Result := '';
end;

{ nil when the device does not open }
function OpenDevice(const Name: string): PAVBufferRef;
begin
  Result := nil;
  if av_hwdevice_ctx_create(Result, av_hwdevice_find_type_by_name(PAnsiChar(Name)), nil, nil, 0) < 0 then
    Result := nil;
end;

function SystemDecoders: TStringArray;
var
  Name: string;
  Device: PAVBufferRef;
  Mask: Integer;
begin
  NeedFFmpeg;
  Result := nil;
  Mask := MaskFloatErrors;
  try
    for Name in DeviceNames do
    begin
      Device := OpenDevice(Name);
      if Device = nil then Continue;
      av_buffer_unref(Device);
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Name;
    end;
  finally
    RestoreFloatErrors(Mask);
  end;
end;

{ The largest size with these proportions that fits, but not a larger one }
procedure Fit(var Width, Height: Integer; MaxWidth, MaxHeight: Integer);
var
  Scale: Double;
begin
  Scale := 1;
  if MaxWidth > 0 then
    Scale := Min(Scale, MaxWidth / Width);
  if MaxHeight > 0 then
    Scale := Min(Scale, MaxHeight / Height);
  Width := Max(1, Round(Width * Scale));
  Height := Max(1, Round(Height * Scale));
end;

{ Turns the pixels clockwise by 90, 180 or 270 degrees }
procedure Turn(var Picture: TMediaPicture; Rotation: Integer);
var
  Source, Target: PCardinal;
  Turned: TBytes;
  X, Y, W, H, Place: Integer;
begin
  W := Picture.Width;
  H := Picture.Height;
  SetLength(Turned, Length(Picture.Pixels));
  Source := PCardinal(Picture.Pixels);
  Target := PCardinal(Turned);
  for Y := 0 to H - 1 do
    for X := 0 to W - 1 do
    begin
      case Rotation of
        90: Place := X * H + (H - 1 - Y);
        180: Place := (H - 1 - Y) * W + (W - 1 - X);
      else
        Place := (W - 1 - X) * H + Y;
      end;
      Target[Place] := Source^;
      Inc(Source);
    end;
  Picture.Pixels := Turned;
  if Rotation <> 180 then
  begin
    Picture.Width := H;
    Picture.Height := W;
  end;
end;

{ The picture of a frame in the memory of the program }
function PictureOf(Frame: PAVFrame; const Info: TMediaStream; MaxWidth, MaxHeight: Integer): TMediaPicture;
const
  { The scaler writes a few bytes more than a row needs. }
  Room = 64;
var
  Context: Pointer;
  Width, Height, Stride, Y, Space, FullRange: Integer;
  Buffer: TBytes;
  Target: array[0..3] of PByte;
  Strides: array[0..3] of Integer;
begin
  Result := Default(TMediaPicture);
  if (Frame.Width <= 0) or (Frame.Height <= 0) then
    raise EFFmpeg.Create('The picture is empty.');
  { The size as it is shown }
  Width := Info.ShownWidth;
  Height := Info.ShownHeight;
  if (Width <= 0) or (Height <= 0) then
  begin
    Width := Frame.Width;
    Height := Frame.Height;
    if (Info.Rotation = 90) or (Info.Rotation = 270) then
    begin
      Width := Frame.Height;
      Height := Frame.Width;
    end;
  end;
  Fit(Width, Height, MaxWidth, MaxHeight);
  { It is turned after it got its size. }
  if (Info.Rotation = 90) or (Info.Rotation = 270) then
  begin
    Y := Width;
    Width := Height;
    Height := Y;
  end;

  Context := sws_getContext(Frame.Width, Frame.Height, Frame.Format, Width, Height, AV_PIX_FMT_BGRA,
    SWS_AREA or SWS_FULL_CHR_H_INT or SWS_ACCURATE_RND, nil, nil, nil);
  if Context = nil then
    raise EFFmpeg.CreateFmt('Pictures with the format %s cannot be read.', [Text(av_get_pix_fmt_name(Frame.Format))]);
  try
    Space := Frame.ColorSpace;
    { Most programs take it like this when the file does not say. }
    if Space = AVCOL_SPC_UNSPECIFIED then
      if Frame.Height >= 720 then
        Space := AVCOL_SPC_BT709
      else
        Space := 5;
    FullRange := Ord(Frame.ColorRange = AVCOL_RANGE_JPEG);
    { It fails for pictures in RGB, which need no table. }
    sws_setColorspaceDetails(Context, sws_getCoefficients(Space), FullRange, sws_getCoefficients(AVCOL_SPC_BT709), 1, 0,
      1 shl 16, 1 shl 16);
    Stride := (Width * 4 + 63) and not 63;
    SetLength(Buffer, Stride * Height + 2 * Room);
    FillChar(Target, SizeOf(Target), 0);
    FillChar(Strides, SizeOf(Strides), 0);
    Target[0] := PByte((PtrUInt(@Buffer[0]) + Room - 1) and not PtrUInt(Room - 1));
    Strides[0] := Stride;
    CheckFFmpeg(sws_scale(Context, @Frame.Data[0], @Frame.LineSize[0], 0, Frame.Height, @Target[0], @Strides[0]),
      'The picture cannot be scaled');
    Result.Width := Width;
    Result.Height := Height;
    SetLength(Result.Pixels, Width * Height * 4);
    for Y := 0 to Height - 1 do
      Move(Target[0][Y * Stride], Result.Pixels[Y * Width * 4], Width * 4);
  finally
    sws_freeContext(Context);
  end;
  if Info.Rotation <> 0 then
    Turn(Result, Info.Rotation);
end;

{ TMediaFile }

constructor TMediaFile.Create(const AFileName: string);
var
  Options: Pointer;
  Mask, Code: Integer;
  Failure: TObject;
begin
  inherited Create;
  FTags := TStringList.Create;
  FFileName := ExpandFileName(AFileName);
  if not FileExists(FFileName) then
    raise EFFmpeg.CreateFmt('%s is not there.', [FFileName]);
  NeedFFmpeg;
  Failure := nil;
  Mask := MaskFloatErrors;
  try
    Options := nil;
    av_dict_set(Options, 'protocol_whitelist', 'file', 0);
    { "file:" keeps FFmpeg from taking the beginning of a name for a protocol. }
    Code := avformat_open_input(FContext, PAnsiChar('file:' + FFileName), nil, @Options);
    av_dict_free(Options);
    CheckFFmpeg(Code, FFileName + ' cannot be opened');
    CheckFFmpeg(avformat_find_stream_info(FContext, nil), FFileName + ' cannot be read');
    Describe;
  except
    Failure := TObject(AcquireExceptionObject);
  end;
  RestoreFloatErrors(Mask);
  if Failure <> nil then
    raise Failure;
end;

destructor TMediaFile.Destroy;
begin
  Close;
  FTags.Free;
  inherited Destroy;
end;

procedure TMediaFile.Close;
begin
  if FContext <> nil then
    avformat_close_input(FContext);
end;

function TMediaFile.GetTags: TStrings;
begin
  Result := FTags;
end;

function TMediaFile.StreamAt(Index: Integer): PAVStream;
begin
  Result := FContext.Streams[Index];
end;

procedure TMediaFile.Describe;
var
  I: Integer;
  Entry: PAVDictionaryEntry;
  Chapter: PAVChapter;
begin
  FFormat := Text(FContext.InputFormat.Name);
  FFormatName := Text(FContext.InputFormat.LongName);
  if FContext.Duration > 0 then
    FDuration := FContext.Duration / AV_TIME_BASE;
  FBitRate := Max(0, FContext.BitRate);
  Entry := av_dict_iterate(FContext.Metadata, nil);
  while Entry <> nil do
  begin
    FTags.Add(Text(Entry.Key) + '=' + Text(Entry.Value));
    Entry := av_dict_iterate(FContext.Metadata, Entry);
  end;
  SetLength(FStreams, FContext.StreamCount);
  for I := 0 to High(FStreams) do
    FStreams[I] := DescribeStream(StreamAt(I));
  SetLength(FChapters, FContext.ChapterCount);
  for I := 0 to High(FChapters) do
  begin
    Chapter := FContext.Chapters[I];
    FChapters[I].StartTime := Chapter.StartTime * Ratio(Chapter.TimeBase);
    FChapters[I].EndTime := Chapter.EndTime * Ratio(Chapter.TimeBase);
    FChapters[I].Title := Tag(Chapter.Metadata, 'title');
  end;
end;

function TMediaFile.DescribeStream(Stream: PAVStream): TMediaStream;
var
  Parameters: PAVCodecParameters;
  Descriptor: PAVCodecDescriptor;
  Layout: array[0..127] of AnsiChar;
  Aspect: Double;
  I: Integer;
begin
  Result := Default(TMediaStream);
  Parameters := Stream.CodecPar;
  Result.Index := Stream.Index;
  Descriptor := avcodec_descriptor_get(Parameters.CodecId);
  if Descriptor <> nil then
  begin
    Result.Codec := Text(Descriptor.Name);
    Result.CodecName := Text(Descriptor.LongName);
  end;
  Result.Profile := Text(avcodec_profile_name(Parameters.CodecId, Parameters.Profile));
  Result.BitRate := Max(0, Parameters.BitRate);
  if (Stream.Duration <> AV_NOPTS_VALUE) and (Stream.Duration > 0) then
    Result.Duration := Stream.Duration * Ratio(Stream.TimeBase);
  Result.Language := Tag(Stream.Metadata, 'language');
  Result.Title := Tag(Stream.Metadata, 'title');
  Result.IsDefault := Stream.Disposition and AV_DISPOSITION_DEFAULT <> 0;
  case Parameters.CodecType of
    AVMEDIA_TYPE_VIDEO:
      begin
        Result.Kind := mkVideo;
        Result.IsCover := Stream.Disposition and AV_DISPOSITION_ATTACHED_PIC <> 0;
        Result.Width := Parameters.Width;
        Result.Height := Parameters.Height;
        Result.PixelFormat := Text(av_get_pix_fmt_name(Parameters.Format));
        Result.IsHdr := (Parameters.ColorTrc = AVCOL_TRC_SMPTE2084) or (Parameters.ColorTrc = AVCOL_TRC_ARIB_STD_B67);
        if not Result.IsCover then
          Result.FrameRate := Ratio(av_guess_frame_rate(FContext, Stream, nil));
        for I := 0 to Parameters.SideDataCount - 1 do
          if (Parameters.SideData[I].Kind = AV_PKT_DATA_DISPLAYMATRIX) and (Parameters.SideData[I].Size >= 36) then
          begin
            { FFmpeg counts the other way around. A matrix that says nothing is no number. }
            Aspect := av_display_rotation_get(PInteger(Parameters.SideData[I].Data));
            if not IsNan(Aspect) then
              Result.Rotation := ((-Round(Aspect / 90) * 90) mod 360 + 360) mod 360;
          end;
        Result.ShownWidth := Result.Width;
        Result.ShownHeight := Result.Height;
        Aspect := Ratio(av_guess_sample_aspect_ratio(FContext, Stream, nil));
        { Wider pixels make the picture wider, and narrower ones make it higher, so nothing of it gets lost. }
        if (Aspect > 1) and (Aspect < 100) then
          Result.ShownWidth := Round(Result.Width * Aspect)
        else if (Aspect > 0.01) and (Aspect < 1) then
          Result.ShownHeight := Round(Result.Height / Aspect);
        if (Result.Rotation = 90) or (Result.Rotation = 270) then
        begin
          I := Result.ShownWidth;
          Result.ShownWidth := Result.ShownHeight;
          Result.ShownHeight := I;
        end;
      end;
    AVMEDIA_TYPE_AUDIO:
      begin
        Result.Kind := mkAudio;
        Result.SampleRate := Parameters.SampleRate;
        Result.Channels := Parameters.ChannelLayout.Channels;
        Result.SampleFormat := Text(av_get_sample_fmt_name(Parameters.Format));
        FillChar(Layout, SizeOf(Layout), 0);
        if av_channel_layout_describe(Parameters.ChannelLayout, Layout, SizeOf(Layout)) > 0 then
          Result.ChannelLayout := Text(Layout);
      end;
    AVMEDIA_TYPE_SUBTITLE:
      Result.Kind := mkSubtitle;
  else
    Result.Kind := mkOther;
  end;
end;

function TMediaFile.GetVideo: Integer;
begin
  Result := av_find_best_stream(FContext, AVMEDIA_TYPE_VIDEO, -1, -1, nil, 0);
  if (Result < 0) or FStreams[Result].IsCover then
    Result := -1;
end;

function TMediaFile.GetAudio: Integer;
begin
  Result := Max(-1, av_find_best_stream(FContext, AVMEDIA_TYPE_AUDIO, -1, -1, nil, 0));
end;

function TMediaFile.GetCover: Integer;
var
  I: Integer;
begin
  for I := 0 to High(FStreams) do
    if FStreams[I].IsCover then
      Exit(I);
  Result := -1;
end;

{ Decodes until the time. Device is nil for the decoder in FFmpeg. Otherwise it raises EUseBuiltIn when the device did not
  do it. }
function TMediaFile.Decode(Stream: PAVStream; const Info: TMediaStream; Seconds: Double; Exact: Boolean;
  Device: PAVBufferRef; const DeviceName: string; MaxWidth, MaxHeight: Integer): TMediaPicture;
var
  Codec: PAVCodec;
  Context: PAVCodecContext;
  Packet: PAVPacket;
  Frame, Best, Copied: PAVFrame;
  Options: Pointer;
  Target, Time: Int64;
  Code: Integer;
  Found, Ended: Boolean;

  { Takes what the decoder has. True when the picture is there. }
  function Receive: Boolean;
  begin
    Result := False;
    repeat
      Code := avcodec_receive_frame(Context, Frame);
      if (Code = AVERROR_EAGAIN) or (Code = AVERROR_EOF) then Exit;
      if Code < 0 then
      begin
        { A damaged picture is no reason to stop, unless the device cannot do any. }
        if Device <> nil then
          raise EUseBuiltIn.Create(DeviceName + ' cannot decode this video.');
        Exit;
      end;
      Time := Frame.BestEffortTimestamp;
      { The first one after the time comes only into question when there is none before. }
      if Exact and (Time <> AV_NOPTS_VALUE) and (Time > Target) and Found then
        Exit(True);
      av_frame_unref(Best);
      av_frame_move_ref(Best, Frame);
      Found := True;
      if not Exact or (Time = AV_NOPTS_VALUE) or (Time >= Target) then
        Exit(True);
    until False;
  end;

begin
  Codec := avcodec_find_decoder(Stream.CodecPar.CodecId);
  if Codec = nil then
    raise EFFmpeg.CreateFmt('There is no decoder for %s.', [Info.Codec]);
  Context := nil;
  Packet := nil;
  Frame := nil;
  Best := nil;
  Copied := nil;
  try
    Context := avcodec_alloc_context3(Codec);
    Packet := av_packet_alloc();
    Frame := av_frame_alloc();
    Best := av_frame_alloc();
    if (Context = nil) or (Packet = nil) or (Frame = nil) or (Best = nil) then
      raise EOutOfMemory.Create('FFmpeg got no memory.');
    CheckFFmpeg(avcodec_parameters_to_context(Context, Stream.CodecPar), 'The video cannot be decoded');
    if Device <> nil then
      { The decoder gives it back. }
      PPointer(PByte(Context) + CodecContextHwDevice)^ := av_buffer_ref(Device);
    Options := nil;
    { A device does the work itself, and several threads would only wait for it. }
    if Device = nil then
      av_dict_set(Options, 'threads', 'auto', 0);
    Code := avcodec_open2(Context, Codec, @Options);
    av_dict_free(Options);
    CheckFFmpeg(Code, 'The decoder for ' + Info.Codec + ' cannot be opened');

    Found := False;
    Target := 0;
    if Info.IsCover then
    begin
      Exact := False;
      Code := avcodec_send_packet(Context, @Stream.AttachedPic);
      if Code >= 0 then
      begin
        avcodec_send_packet(Context, nil);
        Receive;
      end;
    end
    else
    begin
      Target := Round(Max(0, Seconds) / Ratio(Stream.TimeBase));
      if Stream.StartTime <> AV_NOPTS_VALUE then
        Inc(Target, Stream.StartTime);
      { Some formats cannot go anywhere. Then what comes is from where the file is. }
      avformat_seek_file(FContext, Stream.Index, Low(Int64), Target, Target, AVSEEK_FLAG_BACKWARD);
      Ended := False;
      repeat
        Code := av_read_frame(FContext, Packet);
        if Code < 0 then
        begin
          { The end. The decoder still has some. }
          Ended := True;
          avcodec_send_packet(Context, nil);
        end
        else if Packet.StreamIndex <> Stream.Index then
        begin
          av_packet_unref(Packet);
          Continue;
        end
        else
        begin
          Code := avcodec_send_packet(Context, Packet);
          av_packet_unref(Packet);
          if (Code < 0) and (Device <> nil) then
            raise EUseBuiltIn.Create(DeviceName + ' cannot decode this video.');
        end;
        if Receive then Break;
      until Ended;
    end;
    if not Found then
      if Device <> nil then
        raise EUseBuiltIn.Create(DeviceName + ' cannot decode this video.')
      else if Info.Codec = 'av1' then
        raise EFFmpeg.Create('AV1 needs a decoder in the operating system or the graphics card. FFmpeg has none of its own.')
      else
        raise EFFmpeg.CreateFmt('There is no picture that can be decoded (%s) in %s.', [Info.Codec, FFileName]);

    { The decoder takes over from a device that does not know the format, without an error. }
    if (Device <> nil) and (Best.HwFramesCtx = nil) then
      raise EUseBuiltIn.CreateFmt('%s does not know this kind of %s.', [DeviceName, Info.Codec]);
    Time := Best.BestEffortTimestamp;
    if Best.HwFramesCtx <> nil then
    begin
      Copied := av_frame_alloc();
      if (Copied = nil) or (av_hwframe_transfer_data(Copied, Best, 0) < 0) or (av_frame_copy_props(Copied, Best) < 0) then
        raise EUseBuiltIn.CreateFmt('The picture cannot be taken from %s.', [DeviceName]);
      Result := PictureOf(Copied, Info, MaxWidth, MaxHeight);
      Result.SystemDecoder := DeviceName;
    end
    else
      Result := PictureOf(Best, Info, MaxWidth, MaxHeight);
    if not Info.IsCover and (Time <> AV_NOPTS_VALUE) then
    begin
      if Stream.StartTime <> AV_NOPTS_VALUE then
        Dec(Time, Stream.StartTime);
      Result.Position := Time * Ratio(Stream.TimeBase);
    end;
  finally
    if Copied <> nil then
      av_frame_free(Copied);
    if Best <> nil then
      av_frame_free(Best);
    if Frame <> nil then
      av_frame_free(Frame);
    if Packet <> nil then
      av_packet_free(Packet);
    if Context <> nil then
      avcodec_free_context(Context);
  end;
end;

function TMediaFile.TryDecoders(Index: Integer; Seconds: Double; Exact: Boolean; MaxWidth, MaxHeight: Integer;
  Decoder: TMediaDecoder): TMediaPicture;
var
  Name, Problem: string;
  Device: PAVBufferRef;
  Stream: PAVStream;
begin
  Stream := StreamAt(Index);
  Problem := '';
  if Decoder <> mdBuiltIn then
    for Name in DeviceNames do
    begin
      Device := OpenDevice(Name);
      if Device = nil then Continue;
      try
        try
          Exit(Decode(Stream, FStreams[Index], Seconds, Exact, Device, Name, MaxWidth, MaxHeight));
        except
          on E: EUseBuiltIn do
            Problem := E.Message;
          on E: EFFmpegCode do
            Problem := E.Message;
        end;
      finally
        av_buffer_unref(Device);
      end;
    end;
  if Decoder = mdSystem then
  begin
    if Problem = '' then
      Problem := 'This computer has none that works.';
    raise EFFmpeg.Create('The decoder of the system cannot be used: ' + Problem);
  end;
  Result := Decode(Stream, FStreams[Index], Seconds, Exact, nil, '', MaxWidth, MaxHeight);
end;

function TMediaFile.Take(Index: Integer; Seconds: Double; Exact: Boolean; MaxWidth, MaxHeight: Integer;
  Decoder: TMediaDecoder): TMediaPicture;
var
  Mask: Integer;
  Failure: TObject;
begin
  Failure := nil;
  Mask := MaskFloatErrors;
  try
    Result := TryDecoders(Index, Seconds, Exact, MaxWidth, MaxHeight, Decoder);
  except
    Failure := TObject(AcquireExceptionObject);
  end;
  RestoreFloatErrors(Mask);
  if Failure <> nil then
    raise Failure;
end;

function TMediaFile.Grab(Seconds: Double; MaxWidth, MaxHeight: Integer; Decoder: TMediaDecoder;
  Exact: Boolean): TMediaPicture;
var
  Index: Integer;
begin
  Index := Video;
  if Index < 0 then
    raise EFFmpeg.CreateFmt('There is no video in %s.', [FFileName]);
  Result := Take(Index, Seconds, Exact, MaxWidth, MaxHeight, Decoder);
end;

function TMediaFile.GrabCover(MaxWidth, MaxHeight: Integer): TMediaPicture;
var
  Index: Integer;
begin
  Index := Cover;
  if Index < 0 then
    raise EFFmpeg.CreateFmt('There is no cover in %s.', [FFileName]);
  { Single pictures are not what the decoders of the system are for. }
  Result := Take(Index, 0, False, MaxWidth, MaxHeight, mdBuiltIn);
end;

end.

{ The part of FFmpeg 9.1 that the package uses. arti and Arti Studio put its libraries into a program that uses this
  unit. They are opened when they are first needed, so a program without them starts, and only the media do not work.
  The records belong to these versions of the libraries and to no others. tests/run.sh compares them with the headers. }
unit ArtiFFmpeg.Lib;

{$mode delphi}{$H+}{$POINTERMATH ON}
{$PACKRECORDS C}

interface

uses
  SysUtils;

type
  { Something is wrong with the file, with what was asked for, or with the libraries }
  EFFmpeg = class(Exception);

  { FFmpeg returned an error }
  EFFmpegCode = class(EFFmpeg)
  private
    FCode: Integer;
  public
    constructor Create(ACode: Integer; const What: string);
    property Code: Integer read FCode;
  end;

  TAVRational = record
    Num, Den: Integer;
  end;

  PAVBufferRef = ^TAVBufferRef;
  TAVBufferRef = record
    Buffer: Pointer;
    Data: PByte;
    Size: NativeUInt;
  end;

  PAVDictionaryEntry = ^TAVDictionaryEntry;
  TAVDictionaryEntry = record
    Key, Value: PAnsiChar;
  end;

  TAVChannelLayout = record
    Order: Integer;
    Channels: Integer;
    Mask: QWord;
    Opaque: Pointer;
  end;

  PAVPacketSideData = ^TAVPacketSideData;
  TAVPacketSideData = record
    Data: PByte;
    Size: NativeUInt;
    Kind: Integer;
  end;

  PAVPacket = ^TAVPacket;
  TAVPacket = record
    Buf: PAVBufferRef;
    Pts, Dts: Int64;
    Data: PByte;
    Size: Integer;
    StreamIndex: Integer;
    Flags: Integer;
    SideData: PAVPacketSideData;
    SideDataCount: Integer;
    Duration, Pos: Int64;
    Opaque: Pointer;
    OpaqueRef: PAVBufferRef;
    TimeBase: TAVRational;
  end;

  PAVCodecParameters = ^TAVCodecParameters;
  TAVCodecParameters = record
    CodecType, CodecId: Integer;
    CodecTag: Cardinal;
    ExtraData: PByte;
    ExtraDataSize: Integer;
    SideData: PAVPacketSideData;
    SideDataCount: Integer;
    Format: Integer;
    BitRate: Int64;
    BitsPerCodedSample, BitsPerRawSample: Integer;
    Profile, Level: Integer;
    Width, Height: Integer;
    SampleAspectRatio, FrameRate: TAVRational;
    FieldOrder, ColorRange, ColorPrimaries, ColorTrc, ColorSpace, ChromaLocation: Integer;
    VideoDelay: Integer;
    ChannelLayout: TAVChannelLayout;
    SampleRate: Integer;
    BlockAlign, FrameSize, InitialPadding, TrailingPadding, SeekPreroll, AlphaMode: Integer;
  end;

  PAVStream = ^TAVStream;
  PPAVStream = ^PAVStream;
  TAVStream = record
    AvClass: Pointer;
    Index, Id: Integer;
    CodecPar: PAVCodecParameters;
    PrivData: Pointer;
    TimeBase: TAVRational;
    StartTime, Duration, Frames: Int64;
    Disposition: Integer;
    Discard: Integer;
    SampleAspectRatio: TAVRational;
    Metadata: Pointer;
    AvgFrameRate: TAVRational;
    AttachedPic: TAVPacket;
    EventFlags: Integer;
    RFrameRate: TAVRational;
    PtsWrapBits: Integer;
  end;

  PAVInputFormat = ^TAVInputFormat;
  { Only the beginning. FFmpeg makes it. }
  TAVInputFormat = record
    Name, LongName: PAnsiChar;
  end;

  PAVChapter = ^TAVChapter;
  PPAVChapter = ^PAVChapter;
  TAVChapter = record
    Id: Int64;
    TimeBase: TAVRational;
    StartTime, EndTime: Int64;
    Metadata: Pointer;
  end;

  PAVFormatContext = ^TAVFormatContext;
  { Only the beginning. FFmpeg makes it. }
  TAVFormatContext = record
    AvClass: Pointer;
    InputFormat: PAVInputFormat;
    OutputFormat, PrivData, Pb: Pointer;
    CtxFlags: Integer;
    StreamCount: Cardinal;
    Streams: PPAVStream;
    StreamGroupCount: Cardinal;
    StreamGroups: Pointer;
    ChapterCount: Cardinal;
    Chapters: PPAVChapter;
    Url: PAnsiChar;
    StartTime, Duration, BitRate: Int64;
    PacketSize: Cardinal;
    MaxDelay, Flags: Integer;
    ProbeSize, MaxAnalyzeDuration: Int64;
    Key: PByte;
    KeyLen: Integer;
    ProgramCount: Cardinal;
    Programs: Pointer;
    VideoCodecId, AudioCodecId, SubtitleCodecId, DataCodecId: Integer;
    Metadata: Pointer;
  end;

  PAVFrame = ^TAVFrame;
  { Only the beginning. FFmpeg makes it. }
  TAVFrame = record
    Data: array[0..7] of PByte;
    LineSize: array[0..7] of Integer;
    ExtendedData: Pointer;
    Width, Height: Integer;
    Samples: Integer;
    Format: Integer;
    PictType: Integer;
    SampleAspectRatio: TAVRational;
    Pts, PktDts: Int64;
    TimeBase: TAVRational;
    Quality: Integer;
    Opaque: Pointer;
    RepeatPict, SampleRate: Integer;
    Buf: array[0..7] of PAVBufferRef;
    ExtendedBuf: Pointer;
    ExtendedBufCount: Integer;
    SideData: Pointer;
    SideDataCount: Integer;
    Flags: Integer;
    ColorRange, ColorPrimaries, ColorTrc, ColorSpace, ChromaLocation: Integer;
    BestEffortTimestamp: Int64;
    Metadata: Pointer;
    DecodeErrorFlags: Integer;
    HwFramesCtx: PAVBufferRef;
  end;

  PAVCodec = Pointer;
  PAVCodecContext = Pointer;

  PAVCodecHWConfig = ^TAVCodecHWConfig;
  TAVCodecHWConfig = record
    PixFmt, Methods, DeviceType: Integer;
  end;

  PAVCodecDescriptor = ^TAVCodecDescriptor;
  { Only the beginning. FFmpeg makes it. }
  TAVCodecDescriptor = record
    Id, Kind: Integer;
    Name, LongName: PAnsiChar;
  end;

const
  { The versions that the records fit }
  AvutilMajor = 61;
  SwresampleMajor = 7;
  SwscaleMajor = 10;
  AvcodecMajor = 63;
  AvformatMajor = 63;

  { The place of hw_device_ctx in AVCodecContext, the only field that has no other way in }
  CodecContextHwDevice = 560;

  AV_NOPTS_VALUE = Int64($8000000000000000);
  AV_TIME_BASE = 1000000;
  AVMEDIA_TYPE_VIDEO = 0;
  AVMEDIA_TYPE_AUDIO = 1;
  AVMEDIA_TYPE_DATA = 2;
  AVMEDIA_TYPE_SUBTITLE = 3;
  AVMEDIA_TYPE_ATTACHMENT = 4;
  AVSEEK_FLAG_BACKWARD = 1;
  AV_DISPOSITION_DEFAULT = 1;
  AV_DISPOSITION_ATTACHED_PIC = 1 shl 10;
  AV_PKT_DATA_DISPLAYMATRIX = 5;
  AV_CODEC_HW_CONFIG_METHOD_HW_DEVICE_CTX = 1;
  AV_PIX_FMT_BGRA = 28;
  AV_LOG_QUIET = -8;
  AVCOL_RANGE_JPEG = 2;
  AVCOL_SPC_BT709 = 1;
  AVCOL_SPC_UNSPECIFIED = 2;
  AVCOL_TRC_SMPTE2084 = 16;
  AVCOL_TRC_ARIB_STD_B67 = 18;
  AVERROR_EOF = -$20464F45;
  {$ifdef DARWIN}
  AVERROR_EAGAIN = -35;
  {$else}
  AVERROR_EAGAIN = -11;
  {$endif}
  SWS_BILINEAR = 2;
  SWS_AREA = 32;
  SWS_FULL_CHR_H_INT = 1 shl 13;
  SWS_ACCURATE_RND = 1 shl 18;

  { A variable with the full name of another folder that has the libraries }
  FFmpegVariable = 'ARTI_FFMPEG';

var
  avutil_version, avcodec_version, avformat_version, swscale_version, swresample_version: function: Cardinal; cdecl;
  avutil_configuration, avutil_license, av_version_info: function: PAnsiChar; cdecl;
  av_log_set_level: procedure(Level: Integer); cdecl;
  av_strerror: function(Code: Integer; Text: PAnsiChar; Size: NativeUInt): Integer; cdecl;
  av_dict_set: function(var Dict: Pointer; Key, Value: PAnsiChar; Flags: Integer): Integer; cdecl;
  av_dict_iterate: function(Dict: Pointer; Previous: PAVDictionaryEntry): PAVDictionaryEntry; cdecl;
  av_dict_free: procedure(var Dict: Pointer); cdecl;
  av_get_pix_fmt_name: function(Format: Integer): PAnsiChar; cdecl;
  av_get_sample_fmt_name: function(Format: Integer): PAnsiChar; cdecl;
  av_channel_layout_describe: function(var Layout: TAVChannelLayout; Text: PAnsiChar; Size: NativeUInt): Integer; cdecl;
  av_display_rotation_get: function(Matrix: PInteger): Double; cdecl;
  av_frame_alloc: function: PAVFrame; cdecl;
  av_frame_free: procedure(var Frame: PAVFrame); cdecl;
  av_frame_unref: procedure(Frame: PAVFrame); cdecl;
  av_frame_move_ref: procedure(Target, Source: PAVFrame); cdecl;
  av_frame_copy_props: function(Target, Source: PAVFrame): Integer; cdecl;
  av_buffer_ref: function(Buffer: PAVBufferRef): PAVBufferRef; cdecl;
  av_buffer_unref: procedure(var Buffer: PAVBufferRef); cdecl;
  av_hwdevice_ctx_create: function(var Device: PAVBufferRef; Kind: Integer; Name: PAnsiChar; Options: Pointer;
    Flags: Integer): Integer; cdecl;
  av_hwdevice_get_type_name: function(Kind: Integer): PAnsiChar; cdecl;
  av_hwdevice_find_type_by_name: function(Name: PAnsiChar): Integer; cdecl;
  av_hwframe_transfer_data: function(Target, Source: PAVFrame; Flags: Integer): Integer; cdecl;

  sws_getContext: function(SourceWidth, SourceHeight, SourceFormat, Width, Height, Format, Flags: Integer;
    SourceFilter, Filter: Pointer; Param: PDouble): Pointer; cdecl;
  sws_freeContext: procedure(Context: Pointer); cdecl;
  sws_getCoefficients: function(ColorSpace: Integer): PInteger; cdecl;
  sws_setColorspaceDetails: function(Context: Pointer; SourceTable: PInteger; SourceRange: Integer; Table: PInteger;
    Range, Brightness, Contrast, Saturation: Integer): Integer; cdecl;
  sws_scale: function(Context: Pointer; Source: PPByte; SourceStride: PInteger; Y, Height: Integer; Target: PPByte;
    TargetStride: PInteger): Integer; cdecl;

  avcodec_descriptor_get: function(CodecId: Integer): PAVCodecDescriptor; cdecl;
  avcodec_profile_name: function(CodecId, Profile: Integer): PAnsiChar; cdecl;
  avcodec_find_decoder: function(CodecId: Integer): PAVCodec; cdecl;
  avcodec_get_hw_config: function(Codec: PAVCodec; Index: Integer): PAVCodecHWConfig; cdecl;
  avcodec_alloc_context3: function(Codec: PAVCodec): PAVCodecContext; cdecl;
  avcodec_free_context: procedure(var Context: PAVCodecContext); cdecl;
  avcodec_parameters_to_context: function(Context: PAVCodecContext; Parameters: PAVCodecParameters): Integer; cdecl;
  avcodec_open2: function(Context: PAVCodecContext; Codec: PAVCodec; Options: PPointer): Integer; cdecl;
  avcodec_send_packet: function(Context: PAVCodecContext; Packet: PAVPacket): Integer; cdecl;
  avcodec_receive_frame: function(Context: PAVCodecContext; Frame: PAVFrame): Integer; cdecl;
  av_packet_alloc: function: PAVPacket; cdecl;
  av_packet_free: procedure(var Packet: PAVPacket); cdecl;
  av_packet_unref: procedure(Packet: PAVPacket); cdecl;

  avformat_open_input: function(var Context: PAVFormatContext; Url: PAnsiChar; Format: PAVInputFormat;
    Options: PPointer): Integer; cdecl;
  avformat_close_input: procedure(var Context: PAVFormatContext); cdecl;
  avformat_find_stream_info: function(Context: PAVFormatContext; Options: PPointer): Integer; cdecl;
  avformat_seek_file: function(Context: PAVFormatContext; Stream: Integer; Least, Time, Most: Int64;
    Flags: Integer): Integer; cdecl;
  av_read_frame: function(Context: PAVFormatContext; Packet: PAVPacket): Integer; cdecl;
  av_guess_frame_rate: function(Context: PAVFormatContext; Stream: PAVStream; Frame: PAVFrame): TAVRational; cdecl;
  av_guess_sample_aspect_ratio: function(Context: PAVFormatContext; Stream: PAVStream;
    Frame: PAVFrame): TAVRational; cdecl;
  av_find_best_stream: function(Context: PAVFormatContext; Kind, Wanted, Related: Integer; Codec: PPointer;
    Flags: Integer): Integer; cdecl;

{ Opens the libraries. Raises EFFmpeg when they are not there. Everything above is nil before. }
procedure NeedFFmpeg;
{ False when there are no libraries that work, and Problem says why }
function HasFFmpeg(out Problem: string): Boolean;
{ Such as "9.1" }
function FFmpegVersion: string;
{ What the libraries are under, such as "LGPL version 2.1 or later" }
function FFmpegLicense: string;
{ The options with which the libraries were built }
function FFmpegConfiguration: string;

{ Raises EFFmpegCode when Code is an error }
function CheckFFmpeg(Code: Integer; const What: string): Integer;
{ FFmpeg calculates with infinity and with what is no number, which raises exceptions in Pascal. Call this before FFmpeg
  decodes or scales, and RestoreFloatErrors with the result afterwards. No exception may leave the code in between: on
  Windows it brings back the settings that were there when it was raised. }
function MaskFloatErrors: Integer;
procedure RestoreFloatErrors(Mask: Integer);

implementation

uses
  Math, dynlibs, SyncObjs;

type
  TLibrary = (lbUtil, lbResample, lbScale, lbCodec, lbFormat);

const
  Majors: array[TLibrary] of Integer = (AvutilMajor, SwresampleMajor, SwscaleMajor, AvcodecMajor, AvformatMajor);
  { Each needs only those before it. So they find each other without the search path of the system. }
  Names: array[TLibrary] of string = ('avutil', 'swresample', 'swscale', 'avcodec', 'avformat');

var
  Lock: TCriticalSection;
  { They stay open until the program ends, because their threads may still be there. }
  Loaded: Boolean = False;

{ EFFmpegCode }

constructor EFFmpegCode.Create(ACode: Integer; const What: string);
var
  Text: array[0..255] of AnsiChar;
begin
  FillChar(Text, SizeOf(Text), 0);
  av_strerror(ACode, Text, SizeOf(Text));
  inherited Create(What + ': ' + string(PAnsiChar(@Text[0])));
  FCode := ACode;
end;

function CheckFFmpeg(Code: Integer; const What: string): Integer;
begin
  if Code < 0 then
    raise EFFmpegCode.Create(Code, What);
  Result := Code;
end;

function MaskFloatErrors: Integer;
var
  Mask: TFPUExceptionMask;
  Item: TFPUException;
begin
  Mask := GetExceptionMask;
  Result := 0;
  for Item in Mask do
    Result := Result or (1 shl Ord(Item));
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision]);
end;

procedure RestoreFloatErrors(Mask: Integer);
var
  Restored: TFPUExceptionMask;
  Item: TFPUException;
begin
  Restored := [];
  for Item := Low(TFPUException) to High(TFPUException) do
    if Mask and (1 shl Ord(Item)) <> 0 then
      Include(Restored, Item);
  { What FFmpeg left behind would otherwise count for the next calculation of the program. }
  ClearExceptions(False);
  {$ifdef CPUX86_64}
  { ClearExceptions leaves these on Windows. }
  SetMXCSR(GetMXCSR and not $3F);
  {$endif}
  SetExceptionMask(Restored);
end;

function FileNameOf(Item: TLibrary): string;
begin
  {$if defined(DARWIN)}
  Result := Format('lib%s.%d.dylib', [Names[Item], Majors[Item]]);
  {$elseif defined(MSWINDOWS)}
  Result := Format('%s-%d.dll', [Names[Item], Majors[Item]]);
  {$else}
  Result := Format('lib%s.so.%d', [Names[Item], Majors[Item]]);
  {$endif}
end;

{ The libraries in the bundle of a Mac, or next to the program }
function FindFolder: string;
begin
  Result := GetEnvironmentVariable(FFmpegVariable);
  if Result <> '' then Exit(IncludeTrailingPathDelimiter(Result));
  Result := ExtractFilePath(ExpandFileName(ParamStr(0)));
  {$ifdef DARWIN}
  if FileExists(ExpandFileName(Result + '../Frameworks/' + FileNameOf(lbUtil))) then
    Result := ExpandFileName(Result + '../Frameworks/');
  {$endif}
end;

procedure OpenLibraries;
var
  Handles: array[TLibrary] of TLibHandle;
  Folder, FileName: string;
  Item, Other: TLibrary;

  procedure Get(Owner: TLibrary; out Target; const Name: string);
  begin
    Pointer(Target) := GetProcAddress(Handles[Owner], Name);
    if Pointer(Target) = nil then
      raise EFFmpeg.CreateFmt('%s has no %s.', [Folder + FileNameOf(Owner), Name]);
  end;

  procedure CheckMajor(Owner: TLibrary; Version: Cardinal);
  begin
    if Integer(Version shr 16) <> Majors[Owner] then
      raise EFFmpeg.CreateFmt('%s has the version %d, and %d is needed.', [Folder + FileNameOf(Owner), Version shr 16,
        Majors[Owner]]);
  end;

begin
  Folder := FindFolder;
  for Item := Low(TLibrary) to High(TLibrary) do
    Handles[Item] := NilHandle;
  try
    for Item := Low(TLibrary) to High(TLibrary) do
    begin
      FileName := Folder + FileNameOf(Item);
      if not FileExists(FileName) then
        raise EFFmpeg.CreateFmt('FFmpeg is not there: %s. Arti Studio puts it next to the program when it builds it, ' +
          'and so does "arti bundle <program>".', [FileName]);
      {$ifdef MSWINDOWS}
      Handles[Item] := LoadLibrary(UTF8Decode(FileName));
      {$else}
      Handles[Item] := LoadLibrary(FileName);
      {$endif}
      if Handles[Item] = NilHandle then
        raise EFFmpeg.CreateFmt('%s cannot be opened: %s', [FileName, GetLoadErrorStr]);
    end;

    Get(lbUtil, avutil_version, 'avutil_version');
    Get(lbResample, swresample_version, 'swresample_version');
    Get(lbScale, swscale_version, 'swscale_version');
    Get(lbCodec, avcodec_version, 'avcodec_version');
    Get(lbFormat, avformat_version, 'avformat_version');
    CheckMajor(lbUtil, avutil_version());
    CheckMajor(lbResample, swresample_version());
    CheckMajor(lbScale, swscale_version());
    CheckMajor(lbCodec, avcodec_version());
    CheckMajor(lbFormat, avformat_version());

    Get(lbUtil, avutil_configuration, 'avutil_configuration');
    Get(lbUtil, avutil_license, 'avutil_license');
    Get(lbUtil, av_version_info, 'av_version_info');
    Get(lbUtil, av_log_set_level, 'av_log_set_level');
    Get(lbUtil, av_strerror, 'av_strerror');
    Get(lbUtil, av_dict_set, 'av_dict_set');
    Get(lbUtil, av_dict_iterate, 'av_dict_iterate');
    Get(lbUtil, av_dict_free, 'av_dict_free');
    Get(lbUtil, av_get_pix_fmt_name, 'av_get_pix_fmt_name');
    Get(lbUtil, av_get_sample_fmt_name, 'av_get_sample_fmt_name');
    Get(lbUtil, av_channel_layout_describe, 'av_channel_layout_describe');
    Get(lbUtil, av_display_rotation_get, 'av_display_rotation_get');
    Get(lbUtil, av_frame_alloc, 'av_frame_alloc');
    Get(lbUtil, av_frame_free, 'av_frame_free');
    Get(lbUtil, av_frame_unref, 'av_frame_unref');
    Get(lbUtil, av_frame_move_ref, 'av_frame_move_ref');
    Get(lbUtil, av_frame_copy_props, 'av_frame_copy_props');
    Get(lbUtil, av_buffer_ref, 'av_buffer_ref');
    Get(lbUtil, av_buffer_unref, 'av_buffer_unref');
    Get(lbUtil, av_hwdevice_ctx_create, 'av_hwdevice_ctx_create');
    Get(lbUtil, av_hwdevice_get_type_name, 'av_hwdevice_get_type_name');
    Get(lbUtil, av_hwdevice_find_type_by_name, 'av_hwdevice_find_type_by_name');
    Get(lbUtil, av_hwframe_transfer_data, 'av_hwframe_transfer_data');

    Get(lbScale, sws_getContext, 'sws_getContext');
    Get(lbScale, sws_freeContext, 'sws_freeContext');
    Get(lbScale, sws_getCoefficients, 'sws_getCoefficients');
    Get(lbScale, sws_setColorspaceDetails, 'sws_setColorspaceDetails');
    Get(lbScale, sws_scale, 'sws_scale');

    Get(lbCodec, avcodec_descriptor_get, 'avcodec_descriptor_get');
    Get(lbCodec, avcodec_profile_name, 'avcodec_profile_name');
    Get(lbCodec, avcodec_find_decoder, 'avcodec_find_decoder');
    Get(lbCodec, avcodec_get_hw_config, 'avcodec_get_hw_config');
    Get(lbCodec, avcodec_alloc_context3, 'avcodec_alloc_context3');
    Get(lbCodec, avcodec_free_context, 'avcodec_free_context');
    Get(lbCodec, avcodec_parameters_to_context, 'avcodec_parameters_to_context');
    Get(lbCodec, avcodec_open2, 'avcodec_open2');
    Get(lbCodec, avcodec_send_packet, 'avcodec_send_packet');
    Get(lbCodec, avcodec_receive_frame, 'avcodec_receive_frame');
    Get(lbCodec, av_packet_alloc, 'av_packet_alloc');
    Get(lbCodec, av_packet_free, 'av_packet_free');
    Get(lbCodec, av_packet_unref, 'av_packet_unref');

    Get(lbFormat, avformat_open_input, 'avformat_open_input');
    Get(lbFormat, avformat_close_input, 'avformat_close_input');
    Get(lbFormat, avformat_find_stream_info, 'avformat_find_stream_info');
    Get(lbFormat, avformat_seek_file, 'avformat_seek_file');
    Get(lbFormat, av_read_frame, 'av_read_frame');
    Get(lbFormat, av_guess_frame_rate, 'av_guess_frame_rate');
    Get(lbFormat, av_guess_sample_aspect_ratio, 'av_guess_sample_aspect_ratio');
    Get(lbFormat, av_find_best_stream, 'av_find_best_stream');
  except
    for Other := High(TLibrary) downto Low(TLibrary) do
      if Handles[Other] <> NilHandle then
        UnloadLibrary(Handles[Other]);
    raise;
  end;
  { The errors come as exceptions. A program with windows has no console for the rest. }
  av_log_set_level(AV_LOG_QUIET);
end;

procedure NeedFFmpeg;
var
  Mask: Integer;
  Failure: TObject;
begin
  if Loaded then Exit;
  Failure := nil;
  Lock.Enter;
  Mask := MaskFloatErrors;
  try
    if not Loaded then
      OpenLibraries;
    Loaded := True;
  except
    Failure := TObject(AcquireExceptionObject);
  end;
  RestoreFloatErrors(Mask);
  Lock.Leave;
  if Failure <> nil then
    raise Failure;
end;

function HasFFmpeg(out Problem: string): Boolean;
begin
  Problem := '';
  try
    NeedFFmpeg;
  except
    on E: EFFmpeg do
      Problem := E.Message;
  end;
  Result := Problem = '';
end;

function FFmpegVersion: string;
begin
  NeedFFmpeg;
  Result := av_version_info();
  if Copy(Result, 1, 1) = 'n' then
    Delete(Result, 1, 1);
end;

function FFmpegLicense: string;
begin
  NeedFFmpeg;
  Result := avutil_license();
end;

function FFmpegConfiguration: string;
begin
  NeedFFmpeg;
  Result := avutil_configuration();
end;

initialization
  Lock := TCriticalSection.Create;

finalization
  Lock.Free;

end.

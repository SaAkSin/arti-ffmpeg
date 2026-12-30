{ Writes a program in C that only compiles when the records of ArtiFFmpeg.Lib are like those in the headers of FFmpeg. }
program Layout;

{$mode delphi}{$H+}
{$APPTYPE CONSOLE}

uses
  ArtiFFmpeg.Lib;

procedure Size(const Name: string; Value: PtrUInt);
begin
  WriteLn('_Static_assert(sizeof(', Name, ') == ', Value, ', "', Name, '");');
end;

procedure Field(const Name, Member: string; Value: Pointer);
begin
  WriteLn('_Static_assert(offsetof(', Name, ', ', Member, ') == ', PtrUInt(Value), ', "', Name, '.', Member, '");');
end;

procedure Number(const Name: string; Value: Int64);
begin
  WriteLn('_Static_assert(', Name, ' == ', Value, 'LL, "', Name, '");');
end;

begin
  WriteLn('#include <stddef.h>');
  WriteLn('#include <libavformat/avformat.h>');
  WriteLn('#include <libavcodec/avcodec.h>');
  WriteLn('#include <libavutil/hwcontext.h>');
  WriteLn('#include <libavutil/pixdesc.h>');
  WriteLn('#include <libswscale/swscale.h>');
  WriteLn('#include <libswresample/swresample.h>');
  Number('LIBAVUTIL_VERSION_MAJOR', AvutilMajor);
  Number('LIBSWRESAMPLE_VERSION_MAJOR', SwresampleMajor);
  Number('LIBSWSCALE_VERSION_MAJOR', SwscaleMajor);
  Number('LIBAVCODEC_VERSION_MAJOR', AvcodecMajor);
  Number('LIBAVFORMAT_VERSION_MAJOR', AvformatMajor);

  Size('AVBufferRef', SizeOf(TAVBufferRef));
  Size('AVDictionaryEntry', SizeOf(TAVDictionaryEntry));
  Size('AVChannelLayout', SizeOf(TAVChannelLayout));
  Field('AVChannelLayout', 'nb_channels', @TAVChannelLayout(nil^).Channels);
  Size('AVPacketSideData', SizeOf(TAVPacketSideData));
  Field('AVPacketSideData', 'type', @TAVPacketSideData(nil^).Kind);
  Size('AVPacket', SizeOf(TAVPacket));
  Field('AVPacket', 'stream_index', @TAVPacket(nil^).StreamIndex);
  Field('AVPacket', 'time_base', @TAVPacket(nil^).TimeBase);

  Size('AVCodecParameters', SizeOf(TAVCodecParameters));
  Field('AVCodecParameters', 'codec_id', @TAVCodecParameters(nil^).CodecId);
  Field('AVCodecParameters', 'coded_side_data', @TAVCodecParameters(nil^).SideData);
  Field('AVCodecParameters', 'nb_coded_side_data', @TAVCodecParameters(nil^).SideDataCount);
  Field('AVCodecParameters', 'format', @TAVCodecParameters(nil^).Format);
  Field('AVCodecParameters', 'bit_rate', @TAVCodecParameters(nil^).BitRate);
  Field('AVCodecParameters', 'profile', @TAVCodecParameters(nil^).Profile);
  Field('AVCodecParameters', 'width', @TAVCodecParameters(nil^).Width);
  Field('AVCodecParameters', 'height', @TAVCodecParameters(nil^).Height);
  Field('AVCodecParameters', 'color_trc', @TAVCodecParameters(nil^).ColorTrc);
  Field('AVCodecParameters', 'ch_layout', @TAVCodecParameters(nil^).ChannelLayout);
  Field('AVCodecParameters', 'sample_rate', @TAVCodecParameters(nil^).SampleRate);

  Size('AVStream', SizeOf(TAVStream));
  Field('AVStream', 'index', @TAVStream(nil^).Index);
  Field('AVStream', 'codecpar', @TAVStream(nil^).CodecPar);
  Field('AVStream', 'time_base', @TAVStream(nil^).TimeBase);
  Field('AVStream', 'start_time', @TAVStream(nil^).StartTime);
  Field('AVStream', 'duration', @TAVStream(nil^).Duration);
  Field('AVStream', 'disposition', @TAVStream(nil^).Disposition);
  Field('AVStream', 'metadata', @TAVStream(nil^).Metadata);
  Field('AVStream', 'attached_pic', @TAVStream(nil^).AttachedPic);

  Field('AVInputFormat', 'long_name', @TAVInputFormat(nil^).LongName);
  Size('AVChapter', SizeOf(TAVChapter));
  Field('AVChapter', 'metadata', @TAVChapter(nil^).Metadata);
  Field('AVFormatContext', 'iformat', @TAVFormatContext(nil^).InputFormat);
  Field('AVFormatContext', 'nb_streams', @TAVFormatContext(nil^).StreamCount);
  Field('AVFormatContext', 'streams', @TAVFormatContext(nil^).Streams);
  Field('AVFormatContext', 'nb_chapters', @TAVFormatContext(nil^).ChapterCount);
  Field('AVFormatContext', 'chapters', @TAVFormatContext(nil^).Chapters);
  Field('AVFormatContext', 'duration', @TAVFormatContext(nil^).Duration);
  Field('AVFormatContext', 'bit_rate', @TAVFormatContext(nil^).BitRate);
  Field('AVFormatContext', 'metadata', @TAVFormatContext(nil^).Metadata);

  Field('AVFrame', 'linesize', @TAVFrame(nil^).LineSize);
  Field('AVFrame', 'width', @TAVFrame(nil^).Width);
  Field('AVFrame', 'height', @TAVFrame(nil^).Height);
  Field('AVFrame', 'format', @TAVFrame(nil^).Format);
  Field('AVFrame', 'pts', @TAVFrame(nil^).Pts);
  Field('AVFrame', 'color_range', @TAVFrame(nil^).ColorRange);
  Field('AVFrame', 'colorspace', @TAVFrame(nil^).ColorSpace);
  Field('AVFrame', 'best_effort_timestamp', @TAVFrame(nil^).BestEffortTimestamp);
  Field('AVFrame', 'hw_frames_ctx', @TAVFrame(nil^).HwFramesCtx);

  Size('AVCodecHWConfig', SizeOf(TAVCodecHWConfig));
  Field('AVCodecHWConfig', 'device_type', @TAVCodecHWConfig(nil^).DeviceType);
  Field('AVCodecDescriptor', 'long_name', @TAVCodecDescriptor(nil^).LongName);
  Field('AVCodecContext', 'hw_device_ctx', Pointer(CodecContextHwDevice));

  Number('AVMEDIA_TYPE_VIDEO', AVMEDIA_TYPE_VIDEO);
  Number('AVMEDIA_TYPE_AUDIO', AVMEDIA_TYPE_AUDIO);
  Number('AVMEDIA_TYPE_SUBTITLE', AVMEDIA_TYPE_SUBTITLE);
  Number('AVSEEK_FLAG_BACKWARD', AVSEEK_FLAG_BACKWARD);
  Number('AV_DISPOSITION_DEFAULT', AV_DISPOSITION_DEFAULT);
  Number('AV_DISPOSITION_ATTACHED_PIC', AV_DISPOSITION_ATTACHED_PIC);
  Number('AV_PKT_DATA_DISPLAYMATRIX', AV_PKT_DATA_DISPLAYMATRIX);
  Number('AV_PIX_FMT_BGRA', AV_PIX_FMT_BGRA);
  Number('AV_LOG_QUIET', AV_LOG_QUIET);
  Number('AVCOL_RANGE_JPEG', AVCOL_RANGE_JPEG);
  Number('AVCOL_SPC_BT709', AVCOL_SPC_BT709);
  Number('AVCOL_SPC_UNSPECIFIED', AVCOL_SPC_UNSPECIFIED);
  Number('AVCOL_TRC_SMPTE2084', AVCOL_TRC_SMPTE2084);
  Number('AVCOL_TRC_ARIB_STD_B67', AVCOL_TRC_ARIB_STD_B67);
  Number('AVERROR_EOF', AVERROR_EOF);
  Number('AVERROR(EAGAIN)', AVERROR_EAGAIN);
  Number('SWS_AREA', SWS_AREA);
  Number('SWS_FULL_CHR_H_INT', SWS_FULL_CHR_H_INT);
  Number('SWS_ACCURATE_RND', SWS_ACCURATE_RND);
end.

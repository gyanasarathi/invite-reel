import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../models.dart';
import 'invite_renderer.dart';
import 'util.dart';

/// Export resolution. 720x1280 is what WhatsApp keeps anyway, and it keeps
/// rendering fast on budget phones.
const int kExportW = 720;
const int kExportH = 1280;
const int kFps = 30;

class ExportCancelled implements Exception {}

/// Renders every frame on the device with the same painter as the preview,
/// then encodes them with FFmpeg (hardware H.264 when available). No server.
class VideoExporter {
  VideoExporter(this.input, this.music);

  final RenderInput input;
  final MusicChoice music;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    FFmpegKit.cancel();
  }

  /// Returns the path of the finished MP4. [onProgress] gets 0..1.
  Future<String> export(void Function(double progress, String stage) onProgress) async {
    final tmp = await getTemporaryDirectory();
    final work = Directory('${tmp.path}/invite_${DateTime.now().millisecondsSinceEpoch}');
    await work.create(recursive: true);
    final framesDir = Directory('${work.path}/frames')..createSync();

    final renderer = InviteRenderer(input);
    final total = (kDuration * kFps).round();
    final pending = <Future<void>>[];
    try {
      for (var i = 0; i < total; i++) {
        if (_cancelled) throw ExportCancelled();
        final png = await renderFramePng(renderer, i / kFps, kExportW, kExportH);
        final name = '${framesDir.path}/f_${i.toString().padLeft(4, '0')}.png';
        pending.add(File(name).writeAsBytes(png, flush: false));
        if (pending.length > 8) {
          await Future.wait(pending);
          pending.clear();
        }
        if (i % 5 == 0) onProgress(0.8 * i / total, 'Drawing frames');
      }
      await Future.wait(pending);
    } finally {
      renderer.dispose();
    }

    onProgress(0.82, 'Adding music');
    String? audioPath;
    if (!music.isNone) {
      if (music.isAsset) {
        final bytes = await rootBundle.load(music.path);
        audioPath = '${work.path}/music.m4a';
        await File(audioPath).writeAsBytes(bytes.buffer.asUint8List());
      } else {
        audioPath = music.path;
      }
    }

    final docs = await getApplicationDocumentsDirectory();
    final outDir = Directory('${docs.path}/exports')..createSync(recursive: true);
    final out = '${outDir.path}/invite_${DateTime.now().millisecondsSinceEpoch}.mp4';

    onProgress(0.85, 'Making video');
    final encoders = Platform.isIOS || Platform.isMacOS
        ? [['-c:v', 'h264_videotoolbox', '-b:v', '5M'], ['-c:v', 'mpeg4', '-q:v', '3']]
        : [['-c:v', 'h264_mediacodec', '-b:v', '5M', '-g', '60'], ['-c:v', 'mpeg4', '-q:v', '3']];
    String? lastLog;
    for (final enc in encoders) {
      if (_cancelled) throw ExportCancelled();
      final args = buildFfmpegArgs(
        framesPattern: '${framesDir.path}/f_%04d.png',
        audioPath: audioPath,
        encoder: enc,
        output: out,
      );
      final session = await FFmpegKit.executeWithArguments(args);
      final rc = await session.getReturnCode();
      if (ReturnCode.isSuccess(rc)) {
        onProgress(1, 'Done');
        unawaited(work.delete(recursive: true).catchError((_) => work));
        return out;
      }
      if (ReturnCode.isCancel(rc)) throw ExportCancelled();
      lastLog = await session.getAllLogsAsString();
      debugPrint('Encoder ${enc[1]} failed, trying next. ${lastLog?.split('\n').reversed.take(5).join(' | ')}');
    }
    unawaited(work.delete(recursive: true).catchError((_) => work));
    throw Exception('Video encoding failed');
  }
}

/// FFmpeg arguments shared by the app and the desktop test script.
List<String> buildFfmpegArgs({
  required String framesPattern,
  required String? audioPath,
  required List<String> encoder,
  required String output,
}) {
  return [
    '-y',
    '-framerate', '$kFps',
    '-i', framesPattern,
    if (audioPath != null) ...['-stream_loop', '-1', '-i', audioPath],
    '-map', '0:v:0',
    if (audioPath != null) ...['-map', '1:a:0'],
    ...encoder,
    '-pix_fmt', encoder.contains('h264_mediacodec') ? 'nv12' : 'yuv420p',
    if (audioPath != null) ...[
      '-c:a', 'aac', '-b:a', '128k',
      '-af', 'afade=t=in:st=0:d=0.5,afade=t=out:st=${kDuration - 2}:d=2',
    ],
    '-t', kDuration.toStringAsFixed(2),
    '-movflags', '+faststart',
    output,
  ];
}

Future<Uint8List> renderFramePng(InviteRenderer r, double t, int w, int h) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  r.paint(canvas, ui.Size(w.toDouble(), h.toDouble()), t);
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return data!.buffer.asUint8List();
}

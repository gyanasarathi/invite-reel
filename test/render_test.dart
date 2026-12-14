import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_reel/models.dart';
import 'package:invite_reel/render/invite_renderer.dart';
import 'package:invite_reel/render/video_exporter.dart';
import 'package:invite_reel/templates.dart';

Future<void> _loadFonts() async {
  const fonts = {
    'GreatVibes': ['assets/fonts/GreatVibes-Regular.ttf'],
    'Cinzel': ['assets/fonts/Cinzel-Variable.ttf'],
    'Poppins': ['assets/fonts/Poppins-Regular.ttf', 'assets/fonts/Poppins-SemiBold.ttf'],
    'Pacifico': ['assets/fonts/Pacifico-Regular.ttf'],
    'YatraOne': ['assets/fonts/YatraOne-Regular.ttf'],
  };
  for (final e in fonts.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }
}

/// A stand-in "photo": a warm gradient with a silhouette-ish circle.
Future<ui.Image> _fakePhoto() async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  const s = ui.Size(800, 1000);
  c.drawRect(
    ui.Offset.zero & s,
    ui.Paint()
      ..shader = ui.Gradient.linear(ui.Offset.zero, ui.Offset(s.width, s.height),
          [const ui.Color(0xFFFFB199), const ui.Color(0xFF7B4397)]),
  );
  c.drawCircle(const ui.Offset(400, 420), 170, ui.Paint()..color = const ui.Color(0x66FFFFFF));
  c.drawOval(const ui.Rect.fromLTWH(170, 640, 460, 420), ui.Paint()..color = const ui.Color(0x66FFFFFF));
  return rec.endRecording().toImage(800, 1000);
}

void main() {
  final outDir = Platform.environment['RENDER_OUT'];

  testWidgets('every template renders each scene without errors', (tester) async {
    await tester.runAsync(() async {
      await _loadFonts();
      final photo = await _fakePhoto();
      for (final tpl in templates) {
        final r = InviteRenderer(RenderInput(
          template: tpl,
          data: tpl.defaults,
          photos: tpl.premium ? [] : [photo],
        ));
        for (final t in [1.8, 6.0, 10.5, 14.0]) {
          final png = await renderFramePng(r, t, 360, 640);
          expect(png.length, greaterThan(1000));
          if (outDir != null) {
            File('$outDir/${tpl.id}_${t.toStringAsFixed(1)}.png').writeAsBytesSync(png);
          }
        }
        r.dispose();
      }
    });
  });

  final videoTpl = Platform.environment['RENDER_VIDEO'];
  if (videoTpl != null && outDir != null) {
    testWidgets('render full frame sequence for $videoTpl', (tester) async {
      await tester.runAsync(() async {
        await _loadFonts();
        final tpl = templates.firstWhere((t) => t.id == videoTpl);
        final photos = Platform.environment['RENDER_PHOTOS'] == '1' ? [await _fakePhoto()] : <ui.Image>[];
        final r = InviteRenderer(RenderInput(template: tpl, data: tpl.defaults, photos: photos));
        final dir = Directory('$outDir/$videoTpl')..createSync(recursive: true);
        for (var i = 0; i < 450; i++) {
          final png = await renderFramePng(r, i / kFps, kExportW, kExportH);
          File('${dir.path}/f_${i.toString().padLeft(4, '0')}.png').writeAsBytesSync(png);
        }
      });
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}

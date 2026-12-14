import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../render/invite_renderer.dart';
import '../render/util.dart';

/// Static thumbnail of a template at a fixed moment.
class InviteThumbnail extends StatefulWidget {
  const InviteThumbnail({super.key, required this.input, this.time = 1.8});
  final RenderInput input;
  final double time;

  @override
  State<InviteThumbnail> createState() => _InviteThumbnailState();
}

class _InviteThumbnailState extends State<InviteThumbnail> {
  late InviteRenderer _r = InviteRenderer(widget.input);

  @override
  void didUpdateWidget(InviteThumbnail old) {
    super.didUpdateWidget(old);
    if (old.input != widget.input) {
      _r.dispose();
      _r = InviteRenderer(widget.input);
    }
  }

  @override
  void dispose() {
    _r.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: kW / kH,
      child: RepaintBoundary(child: CustomPaint(painter: _FramePainter(_r, widget.time))),
    );
  }
}

/// Live, looping preview with play/pause and a scrubber.
class InvitePlayer extends StatefulWidget {
  const InvitePlayer({super.key, required this.input, required this.revision});
  final RenderInput input;

  /// Bump to tell the player the invite data changed.
  final int revision;

  @override
  State<InvitePlayer> createState() => _InvitePlayerState();
}

class _InvitePlayerState extends State<InvitePlayer> with SingleTickerProviderStateMixin {
  late InviteRenderer _r = InviteRenderer(widget.input);
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(0);
  Duration _last = Duration.zero;
  bool _playing = true;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
      _time.value = (_time.value + dt) % kDuration;
    })
      ..start();
  }

  @override
  void didUpdateWidget(InvitePlayer old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision || old.input != widget.input) {
      _r.dispose();
      _r = InviteRenderer(widget.input);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _r.dispose();
    _time.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _playing = !_playing);
    if (_playing) {
      _last = Duration.zero;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: GestureDetector(
            onTap: _toggle,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: kW / kH,
                child: RepaintBoundary(
                  child: ValueListenableBuilder<double>(
                    valueListenable: _time,
                    builder: (_, t, _) => CustomPaint(painter: _FramePainter(_r, t)),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle),
              onPressed: _toggle,
            ),
            SizedBox(
              width: 200,
              child: ValueListenableBuilder<double>(
                valueListenable: _time,
                builder: (_, t, _) => Slider(
                  value: t.clamp(0, kDuration),
                  max: kDuration,
                  onChanged: (v) {
                    if (_playing) _toggle();
                    _time.value = v;
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.r, this.t);
  final InviteRenderer r;
  final double t;

  @override
  void paint(Canvas canvas, Size size) => r.paint(canvas, size, t);

  @override
  bool shouldRepaint(_FramePainter old) => old.t != t || old.r != r;
}

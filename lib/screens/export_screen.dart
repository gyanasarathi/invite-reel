import 'dart:io';

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../models.dart';
import '../render/video_exporter.dart';
import '../services/ad_service.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key, required this.input, required this.music});
  final RenderInput input;
  final MusicChoice music;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  late final VideoExporter _exporter = VideoExporter(widget.input, widget.music);
  double _progress = 0;
  String _stage = 'Starting';
  String? _output;
  String? _error;
  VideoPlayerController? _player;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    try {
      final out = await _exporter.export((p, s) {
        if (mounted) {
          setState(() {
            _progress = p;
            _stage = s;
          });
        }
      });
      if (!mounted) return;
      final player = VideoPlayerController.file(File(out));
      await player.initialize();
      await player.setLooping(true);
      await player.play();
      if (!mounted) {
        player.dispose();
        return;
      }
      setState(() {
        _output = out;
        _player = player;
      });
    } on ExportCancelled {
      // User left the screen.
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not create the video. Please try again.\n$e');
    }
  }

  @override
  void dispose() {
    if (_output == null) _exporter.cancel();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(
      files: [XFile(_output!, mimeType: 'video/mp4')],
      text: "You're invited!",
    ));
  }

  Future<void> _save() async {
    try {
      if (!await Gal.hasPermission()) await Gal.requestPermission();
      await Gal.putVideo(_output!, album: 'InviteReel');
      setState(() => _saved = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to your gallery')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    }
  }

  Future<void> _done() async {
    await AdService.instance.maybeShowInterstitial();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_output == null ? 'Creating your video' : 'Your invite is ready')),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }
    final player = _player;
    if (player == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CircularProgressIndicator(value: _progress, strokeWidth: 8),
              ),
              const SizedBox(height: 24),
              Text('${(_progress * 100).round()}%', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(_stage),
              const SizedBox(height: 24),
              const Text(
                'Everything is made on your phone, so this works even with weak internet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(aspectRatio: player.value.aspectRatio, child: VideoPlayer(player)),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.share),
                  label: const Text('Share on WhatsApp & more'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saved ? null : _save,
                      icon: Icon(_saved ? Icons.check : Icons.download),
                      label: Text(_saved ? 'Saved' : 'Save to gallery'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _done,
                      icon: const Icon(Icons.home_outlined),
                      label: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

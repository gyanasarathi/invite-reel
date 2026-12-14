import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../services/ad_service.dart';
import '../services/unlocks.dart';
import 'export_screen.dart';
import 'invite_preview.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.template});
  final InviteTemplate template;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final InviteData _data = widget.template.defaults.copy();
  final List<ui.Image> _photos = [];
  late MusicChoice _music =
      bundledMusic.firstWhere((m) => m.path == widget.template.music, orElse: () => bundledMusic.first);
  MusicChoice? _customMusic;
  bool _watermark = true;
  bool _unlocked = false;
  int _revision = 0;
  late RenderInput _input = _buildInput();

  @override
  void initState() {
    super.initState();
    if (widget.template.premium) {
      Unlocks.isUnlocked(widget.template.id).then((v) {
        if (mounted) setState(() => _unlocked = v);
      });
    }
  }

  @override
  void dispose() {
    for (final p in _photos) {
      p.dispose();
    }
    super.dispose();
  }

  RenderInput _buildInput() => RenderInput(
        template: widget.template,
        data: _data,
        photos: List.of(_photos),
        watermark: _watermark,
      );

  void _changed() => setState(() {
        _revision++;
        _input = _buildInput();
      });

  Future<void> _addPhotos() async {
    final left = 3 - _photos.length;
    if (left <= 0) return;
    final files = await ImagePicker().pickMultiImage(maxWidth: 1440, imageQuality: 90, limit: left);
    for (final f in files.take(left)) {
      final bytes = await f.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1080);
      final frame = await codec.getNextFrame();
      _photos.add(frame.image);
    }
    _changed();
  }

  Future<void> _pickMusic() async {
    final files = await FilePicker.pickFiles(type: FileType.audio);
    final f = files.isEmpty ? null : files.first;
    if (f?.path == null) return;
    setState(() {
      _customMusic = MusicChoice.file(f!.path!, f.name);
      _music = _customMusic!;
    });
  }

  Future<void> _toggleWatermark(bool keep) async {
    if (!keep) {
      final ok = await _confirmAd('Remove the watermark?', 'Watch a short ad to remove "Made with InviteReel" from this video.');
      if (!ok) return;
      if (!await AdService.instance.showRewarded()) return;
    }
    _watermark = keep;
    _changed();
  }

  Future<bool> _confirmAd(String title, String body) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Watch ad'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _export() async {
    FocusScope.of(context).unfocus();
    if (widget.template.premium && !_unlocked) {
      final ok = await _confirmAd(
          'Unlock ${widget.template.name}', 'Watch a short ad to unlock this premium template for 24 hours.');
      if (!ok || !await AdService.instance.showRewarded()) return;
      await Unlocks.unlock(widget.template.id);
      if (!mounted) return;
      setState(() => _unlocked = true);
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ExportScreen(input: _buildInput(), music: _music),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.template.premium && !_unlocked;
    final screenH = MediaQuery.of(context).size.height;
    return Scaffold(
      appBar: AppBar(title: Text(widget.template.name)),
      body: Column(
        children: [
          SizedBox(
            height: screenH * 0.42,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: InvitePlayer(input: _input, revision: _revision),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _section('Text'),
                _field('Heading', _data.headline, (v) => _data.headline = v),
                _field(widget.template.titleLabel, _data.title, (v) => _data.title = v),
                _field('Invitation line', _data.subtitle, (v) => _data.subtitle = v, lines: 2),
                _field('Date', _data.dateText, (v) => _data.dateText = v),
                _field('Time', _data.timeText, (v) => _data.timeText = v),
                _field('Venue', _data.venue, (v) => _data.venue = v),
                _field('Address', _data.address, (v) => _data.address = v),
                _field('Closing message', _data.closing, (v) => _data.closing = v, lines: 2),
                _field('From / hosts', _data.hosts, (v) => _data.hosts = v),
                _field('RSVP / phone (optional)', _data.contact, (v) => _data.contact = v),
                _section('Photos (up to 3)'),
                _photoRow(),
                _section('Music'),
                _musicPicker(),
                _section('Watermark'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show "Made with InviteReel"'),
                  subtitle: Text(_watermark ? 'Turn off by watching a short ad' : 'Removed for this video'),
                  value: _watermark,
                  onChanged: _toggleWatermark,
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _export,
                  icon: Icon(locked ? Icons.play_circle_outline : Icons.movie_creation_outlined),
                  label: Text(locked ? 'Watch ad to unlock & create video' : 'Create video'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      );

  Widget _field(String label, String initial, ValueChanged<String> set, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          initialValue: initial,
          minLines: 1,
          maxLines: lines,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
          onChanged: (v) {
            set(v);
            _changed();
          },
        ),
      );

  Widget _photoRow() => SizedBox(
        height: 96,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 0; i < _photos.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(width: 96, height: 96, child: RawImage(image: _photos[i], fit: BoxFit.cover)),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton.filledTonal(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () {
                          _photos.removeAt(i).dispose();
                          _changed();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            if (_photos.length < 3)
              InkWell(
                onTap: _addPhotos,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).colorScheme.outline),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [Icon(Icons.add_photo_alternate_outlined), Text('Add', style: TextStyle(fontSize: 12))],
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _musicPicker() {
    final options = [...bundledMusic, ?_customMusic, const MusicChoice.none()];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final m in options)
          ChoiceChip(
            label: Text(m.label, overflow: TextOverflow.ellipsis),
            selected: _music.path == m.path,
            onSelected: (_) => setState(() => _music = m),
          ),
        ActionChip(
          avatar: const Icon(Icons.library_music_outlined, size: 18),
          label: const Text('From phone'),
          onPressed: _pickMusic,
        ),
      ],
    );
  }
}

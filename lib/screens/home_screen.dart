import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';
import '../templates.dart';
import 'editor_screen.dart';
import 'invite_preview.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Occasion? _filter;

  @override
  Widget build(BuildContext context) {
    final list = templates.where((t) => _filter == null || t.occasion == _filter).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('InviteReel', style: TextStyle(fontFamily: 'Pacifico', fontSize: 26)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                _chip('All', null),
                for (final o in Occasion.values)
                  if (templates.any((t) => t.occasion == o)) _chip(o.label, o),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.5,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) => _TemplateCard(template: list[i]),
            ),
          ),
          const _BannerSlot(),
        ],
      ),
    );
  }

  Widget _chip(String label, Occasion? o) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _filter == o,
          onSelected: (_) => setState(() => _filter = o),
        ),
      );
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template});
  final InviteTemplate template;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => EditorScreen(template: template)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: InviteThumbnail(
                    input: RenderInput(template: template, data: template.defaults, watermark: false),
                  ),
                ),
                if (template.premium)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_circle_outline, color: Colors.amber, size: 14),
                          SizedBox(width: 4),
                          Text('Premium', style: TextStyle(color: Colors.white, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(template.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(template.occasion.label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Anchored adaptive banner at the bottom of the home screen.
class _BannerSlot extends StatefulWidget {
  const _BannerSlot();

  @override
  State<_BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<_BannerSlot> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ad == null) _load();
  }

  Future<void> _load() async {
    // Wait briefly for consent/SDK start on first launch.
    for (var i = 0; i < 20 && !AdService.instance.canRequestAds; i++) {
      await Future.delayed(const Duration(milliseconds: 500));
    }
    if (!mounted || !AdService.instance.canRequestAds) return;
    final width = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) return;
    _ad = BannerAd(
      adUnitId: AdConfig.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _loaded = true),
        onAdFailedToLoad: (ad, e) => ad.dispose(),
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}

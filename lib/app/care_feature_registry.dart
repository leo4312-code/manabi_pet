import '../widgets/activity_surface.dart';
import 'package:material_ui/material_ui.dart';

import '../features/care/bathing/entry.dart';
import '../features/care/brushing/entry.dart';
import '../features/care/care_feature.dart';
import '../features/care/feeding/entry.dart';
import '../features/care/dressing/entry.dart';
import '../features/care/toilet/entry.dart';
import '../features/care/napping/entry.dart';
import '../features/care/nursing/entry.dart';
import '../features/care/petting/entry.dart';
import '../features/care/playing/entry.dart';

/// Static registration. One instance follows the lifetime of its HomeScreen.
class CareFeatureRegistry {
  CareFeatureRegistry(this._care)
      : petting = PettingFeature(_care),
        feeding = FeedingFeature(_care),
        bathing = BathingFeature(_care),
        napping = NappingFeature(_care),
        playing = PlayingFeature(_care),
        dressing = DressingFeature(_care),
        toilet = ToiletFeature(_care),
        brushing = BrushingFeature(_care),
        nursing = NursingFeature(_care);

  final CareContext _care;
  final PettingFeature petting;
  final FeedingFeature feeding;
  final BathingFeature bathing;
  final NappingFeature napping;
  final PlayingFeature playing;
  final DressingFeature dressing;
  final ToiletFeature toilet;
  final BrushingFeature brushing;
  final NursingFeature nursing;

  List<CareFeature> get entries => List.unmodifiable([
        petting,
        feeding,
        bathing,
        napping,
        playing,
        dressing,
        toilet,
        brushing,
        nursing,
      ]);

  List<Widget> _menuItems(BuildContext context) => [
        if (feeding.requestHint() case final hint?) hint,
        ...feeding.menuItems(context),
        const Divider(height: 24),
        bathing.menuItem(context),
        const SizedBox(height: 8),
        dressing.menuItem(context),
        const SizedBox(height: 8),
        toilet.menuItem(context),
        const SizedBox(height: 8),
        brushing.menuItem(context),
        const SizedBox(height: 8),
        nursing.menuItem(context),
      ];

  void openMenu() {
    if (!_care.canInteract() || _care.coordinator.isModalActive) return;
    _care.showDialog(
      context: _care.context(),
      builder: (context) => ActivityDialog(
        palette: ActivityPalette.care,
        headerArt: 'assets/backgrounds/home_room.jpg',
        title: const Text('🍽️ ふわまるの おせわ'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _menuItems(context),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('もどる'),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../features/care/bathing/entry.dart';
import '../features/care/care_feature.dart';
import '../features/care/feeding/entry.dart';
import '../features/care/napping/entry.dart';
import '../features/care/petting/entry.dart';
import '../features/care/playing/entry.dart';

/// Static registration. One instance follows the lifetime of its HomeScreen.
class CareFeatureRegistry {
  CareFeatureRegistry(this._care)
      : petting = PettingFeature(_care),
        feeding = FeedingFeature(_care),
        bathing = BathingFeature(_care),
        napping = NappingFeature(_care),
        playing = PlayingFeature(_care);

  final CareContext _care;
  final PettingFeature petting;
  final FeedingFeature feeding;
  final BathingFeature bathing;
  final NappingFeature napping;
  final PlayingFeature playing;

  List<CareFeature> get entries =>
      List.unmodifiable([petting, feeding, bathing, napping, playing]);

  List<Widget> _menuItems(BuildContext context) => [
        ...feeding.menuItems(context),
        const Divider(height: 24),
        bathing.menuItem(context),
      ];

  void openMenu() {
    if (!_care.canInteract() || _care.coordinator.isModalActive) return;
    _care.showDialog(
      context: _care.context(),
      builder: (context) => AlertDialog(
        title: const Text('🍽️ ふわまるの おせわ'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: _menuItems(context),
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

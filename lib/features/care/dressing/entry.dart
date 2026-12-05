import '../../../widgets/activity_surface.dart';
import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../../../core/model/outfit.dart';
import '../../../widgets/fuwamaru.dart';
import '../care_feature.dart';
import 'art.dart';

class DressingFeature implements CareFeature {
  DressingFeature(this._care);

  final CareContext _care;

  @override
  final action = const CareAction('dressing', CarePolicy.exclusiveModal);

  Widget menuItem(BuildContext context) => CareMenuButton(
        label: '🎀 きせかえ',
        onPressed: _care.canStart(action)
            ? () {
                Navigator.pop(context);
                open();
              }
            : null,
      );

  Future<void> open() => _care.runLeaseDialog(
        action: action,
        openingMessage: 'すきな こものを えらんでね',
        prepare: (lease) => (_) => _DressingDialog(
              outfit: _care.controller.state.outfit,
              allows: _care.controller.canEquip,
              fullAccess: _care.controller.entitlements.isFull,
              select: (slot, item) {
                if (lease.isCurrent &&
                    _care.controller.setAccessory(slot, item)) {
                  AudioScope.cue(_care.context(), SoundCue.dress);
                }
              },
            ),
      );
}

class _DressingDialog extends StatelessWidget {
  const _DressingDialog(
      {required this.outfit,
      required this.select,
      required this.allows,
      required this.fullAccess});
  final Map<OutfitSlot, Accessory> outfit;
  final bool fullAccess;
  final bool Function(Accessory?) allows;
  final void Function(OutfitSlot, Accessory?) select;

  static const _slotNames = {
    OutfitSlot.hat: 'ぼうし',
    OutfitSlot.ribbon: 'リボン',
    OutfitSlot.pouch: 'ポシェット',
    OutfitSlot.shoulders: 'くび・かた',
  };

  @override
  Widget build(BuildContext context) => ActivityDialog(
        palette: ActivityPalette.rest,
        title: const Text('🎀 きせかえ'),
        content: SizedBox(
          width: 420,
          height: MediaQuery.sizeOf(context).height * 0.60,
          child: Column(
            children: [
              const Text('すきな こものを えらんでね'),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.22,
                width: double.infinity,
                child: Stack(fit: StackFit.expand, children: [
                  const ActivityBackdrop(),
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Fuwamaru(outfit: {
                        for (final entry in outfit.entries)
                          if (allows(entry.value)) entry.key: entry.value,
                      })),
                ]),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final slot in OutfitSlot.values) _category(slot),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context),
            child: const Text('おへやへ'),
          ),
        ],
      );

  Widget _icon(Accessory item) {
    if (item.purchased) {
      return Image.asset(accessoryAsset(item),
          fit: BoxFit.contain, excludeFromSemantics: true);
    }
    final color = switch (item) {
      Accessory.pinkRibbon => Colors.pink,
      Accessory.yellowRibbon => Colors.amber,
      Accessory.blueRibbon => Colors.blue,
      _ => null,
    };
    return color == null
        ? ExcludeSemantics(child: Text(accessoryArt[item]!.icon))
        : Icon(Icons.circle, color: color, size: 20);
  }

  Widget _category(OutfitSlot slot) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          children: [
            Text(_slotNames[slot]!, style: const TextStyle(fontSize: 18)),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final item
                    in Accessory.values.where((item) => item.slot == slot))
                  ChoiceChip(
                    key: ValueKey(item),
                    avatar: _icon(item),
                    label: Text(allows(item)
                        ? accessoryArt[item]!.label
                        : fullAccess && item.purchased
                            ? '${accessoryArt[item]!.label}（おみせ）'
                            : '🔒 ${accessoryArt[item]!.label}'),
                    padding:
                        const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                    selected: allows(item) && outfit[slot] == item,
                    onSelected: allows(item) ? (_) => select(slot, item) : null,
                  ),
                ActionChip(
                  key: ValueKey(slot),
                  avatar: const Icon(Icons.close, size: 18),
                  label: const Text('はずす'),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  onPressed: outfit.containsKey(slot) && allows(outfit[slot])
                      ? () => select(slot, null)
                      : null,
                ),
              ],
            ),
          ],
        ),
      );
}

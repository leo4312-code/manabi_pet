import 'package:material_ui/material_ui.dart';

import '../../../../core/model/room_furniture.dart';
import '../../../../core/persistence/app_save_data.dart';

class RoomDecorationPanel extends StatefulWidget {
  const RoomDecorationPanel({
    super.key,
    required this.data,
    required this.onArrange,
    required this.onDone,
    required this.allowAlternate,
  });

  final AppSaveData data;
  final void Function(RoomFurniture, RoomSpot?) onArrange;
  final VoidCallback onDone;
  final bool allowAlternate;

  @override
  State<RoomDecorationPanel> createState() => _RoomDecorationPanelState();
}

class _RoomDecorationPanelState extends State<RoomDecorationPanel> {
  RoomFurniture? _selection;

  static const _labels = {
    RoomFurniture.rug: 'ラグ',
    RoomFurniture.lamp: 'ランプ',
    RoomFurniture.plant: 'おはな',
  };

  static const _icons = {
    RoomFurniture.rug: '🧶',
    RoomFurniture.lamp: '💡',
    RoomFurniture.plant: '🌼',
  };

  bool _owned(RoomFurniture item) => switch (item) {
        RoomFurniture.rug => widget.data.hasRug,
        RoomFurniture.lamp => widget.data.hasLamp,
        RoomFurniture.plant => widget.data.hasPlant,
      };

  @override
  Widget build(BuildContext context) {
    final selection = _selection;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Card(
        color: const Color(0xFFFFEED8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('🏡 もようがえ',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.bold)),
                  ),
                  FilledButton(
                    style:
                        FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: widget.onDone,
                    child: const Text('おへやへ'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final item in _labels.keys)
                    ChoiceChip(
                      key: ValueKey('decorate-${item.name}'),
                      label: Text('${_icons[item]} ${_labels[item]}'),
                      selected: selection == item,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      onSelected: _owned(item)
                          ? (_) => setState(() => _selection = item)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (selection == null)
                Text(_labels.keys.any(_owned)
                    ? 'おきたい かぐを えらんでね'
                    : 'かぐは おみせで かえるよ')
              else
                _positions(selection),
            ],
          ),
        ),
      ),
    );
  }

  Widget _positions(RoomFurniture item) {
    final saved = widget.data.roomSpot(item);
    final current = !widget.allowAlternate && saved == RoomSpot.alternate
        ? RoomSpot.original
        : saved;
    final (original, alternate) = switch (item) {
      RoomFurniture.rug => ('まんなか', 'てまえ'),
      RoomFurniture.lamp => ('ひだりのおく', 'ひだりのてまえ'),
      RoomFurniture.plant => ('みぎのおく', 'みぎのてまえ'),
    };
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final (spot, label) in [
          (RoomSpot.original, original),
          (RoomSpot.alternate, alternate),
          (null, 'しまう'),
        ])
          ChoiceChip(
            key: ValueKey('decorate-spot-${spot?.name ?? 'remove'}'),
            label: Text(spot == RoomSpot.alternate && !widget.allowAlternate
                ? '🔒 $label'
                : label),
            selected: current == spot,
            padding: const EdgeInsets.symmetric(vertical: 11),
            onSelected: spot == RoomSpot.alternate && !widget.allowAlternate
                ? null
                : (_) => widget.onArrange(item, spot),
          ),
      ],
    );
  }
}

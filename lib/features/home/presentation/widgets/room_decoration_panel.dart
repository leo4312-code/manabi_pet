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
    this.onPetPosition,
  });

  final AppSaveData data;
  final void Function(RoomFurniture, RoomSpot?) onArrange;
  final VoidCallback onDone;
  final bool allowAlternate;
  final ValueChanged<PetRoomPosition>? onPetPosition;

  @override
  State<RoomDecorationPanel> createState() => _RoomDecorationPanelState();
}

class _RoomDecorationPanelState extends State<RoomDecorationPanel> {
  RoomFurniture? _selection;

  Iterable<RoomFurniture> get _items => RoomFurniture.values
      .where((item) => !item.expanded || widget.allowAlternate);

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
                  for (final item in _items)
                    ChoiceChip(
                      key: ValueKey('decorate-${item.name}'),
                      label: Text(item.label),
                      avatar:
                          Image.asset(item.asset, excludeFromSemantics: true),
                      selected: selection == item,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      onSelected: widget.data.ownsFurniture(item)
                          ? (_) => setState(() => _selection = item)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (selection == null)
                Text(_items.any(widget.data.ownsFurniture)
                    ? 'おきたい かぐを えらんでね'
                    : 'かぐは おみせで かえるよ')
              else
                _positions(selection),
              if (widget.onPetPosition case final change?) ...[
                const SizedBox(height: 10),
                const Text('ふわまるの ばしょ'),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final position in PetRoomPosition.values)
                      ChoiceChip(
                        key: ValueKey('decorate-pet-${position.name}'),
                        label: Text(position.label),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        selected: widget.data.petRoomPosition == position,
                        onSelected: (_) => change(position),
                      ),
                  ],
                ),
              ],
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
      RoomFurniture.curtains => ('まど', ''),
      RoomFurniture.cushion => ('みぎの ゆか', 'ひだりの ゆか'),
      RoomFurniture.bed => ('みぎの おく', 'ひだりの おく'),
      RoomFurniture.wallArt => ('ひだりの かべ', 'みぎの かべ'),
    };
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final (spot, label) in [
          (RoomSpot.original, original),
          if (item.hasAlternate) (RoomSpot.alternate, alternate),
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

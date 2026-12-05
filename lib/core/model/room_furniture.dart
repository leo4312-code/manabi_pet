enum RoomFurniture {
  lamp('ランプ', 'lamp_lit'),
  plant('おはな', 'plant'),
  rug('ラグ', 'rug'),
  curtains('カーテン', 'curtains', expanded: true),
  cushion('クッション', 'cushion', expanded: true),
  bed('ベッド', 'bed', expanded: true),
  wallArt('かべかざり', 'wall_art', expanded: true);

  const RoomFurniture(this.label, this.image, {this.expanded = false});
  final String label;
  final String image;
  final bool expanded;
  String get asset => 'assets/furniture/$image.png';
  bool get hasAlternate => this != curtains;
}

/// Original matches the locations used by the legacy placed flags.
enum RoomSpot { original, alternate }

enum PetRoomPosition {
  roaming('じゆうに', .5),
  left('ひだり', .33),
  center('まんなか', .5),
  right('みぎ', .67);

  const PetRoomPosition(this.label, this.x);
  final String label;
  final double x;
}

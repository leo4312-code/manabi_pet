import 'dart:math';

import 'package:flutter/painting.dart';

enum RoomFurniture { lamp, plant, rug }

/// The existing room placement calculation, shared by painting and roaming.
class RoomLayout {
  RoomLayout(this.size, {required this.furniture});

  final Size size;
  final Set<RoomFurniture> furniture;
  double get furnitureSize => size.height * .17;
  double get floorInset => size.height * (1 - .77) * .39;
  double get lampLeft => size.width * .12;
  double get plantRight => size.width * .13;
  double get rugWidth => size.width * .49;
  double get rugHeight => size.height * .10;
  double get petBottom => size.height * .025;
  double get petHeight => size.height * .92;
  double get petWidth => petHeight * 250 / 205;
  double get petArtScale =>
      1 - .16 * ((size.width - 340) / (800 - 340)).clamp(0.0, 1.0);

  // Reserve space for the existing motions as well as the full gesture box.
  double get minPetX =>
      min(.5, (petWidth / 2 + size.height * .10) / size.width);
  double get maxPetX => 1 - minPetX;

  double approachX(RoomFurniture item) {
    final anchor = switch (item) {
      RoomFurniture.lamp => lampLeft / size.width,
      RoomFurniture.plant => 1 - plantRight / size.width,
      RoomFurniture.rug => .5,
    };
    return anchor.clamp(minPetX, maxPetX);
  }
}

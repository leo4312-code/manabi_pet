import 'dart:math';

import 'package:flutter/painting.dart';

import '../../core/model/room_furniture.dart';
export '../../core/model/room_furniture.dart';

/// Furniture and roaming targets share the same normalized room coordinates.
class RoomLayout {
  RoomLayout(this.size,
      {required this.furniture, this.alternateFurniture = const {}});

  final Size size;
  final Set<RoomFurniture> furniture;
  final Set<RoomFurniture> alternateFurniture;
  static const _floorTop = .77;
  double get petBottom => size.height * .025;
  double get petHeight => size.height * .92;
  double get petWidth => petHeight * 250 / 205;
  double get petArtScale =>
      1 - .16 * ((size.width - 340) / (800 - 340)).clamp(0.0, 1.0);

  // Reserve space for the existing motions as well as the full gesture box.
  double get minPetX =>
      min(.5, (petWidth / 2 + size.height * .10) / size.width);
  double get maxPetX => 1 - minPetX;

  Rect furnitureBounds(RoomFurniture item) {
    final alternate = alternateFurniture.contains(item);
    // The side furniture stays in separate lanes beside the rug.
    final (x, bottom, width, height) = switch (item) {
      RoomFurniture.lamp => (
          alternate ? .235 : .17,
          alternate ? .045 : (1 - _floorTop) * .39,
          .20,
          .23
        ),
      RoomFurniture.plant => (
          alternate ? .76 : .82,
          alternate ? .045 : (1 - _floorTop) * .39,
          .20,
          .19
        ),
      RoomFurniture.rug => (
          .50,
          alternate ? .018 : .04,
          .60,
          (1 - _floorTop) - .04
        ),
      RoomFurniture.curtains => (.108, .49, .40, .38),
      RoomFurniture.cushion => (alternate ? .34 : .66, .012, .19, .09),
      RoomFurniture.bed => (alternate ? .38 : .62, .105, .30, .24),
      RoomFurniture.wallArt => (alternate ? .70 : .31, .58, .17, .17),
    };
    final w = size.height * width;
    final h = size.height * height;
    return Rect.fromLTWH(
        size.width * x - w / 2, size.height * (1 - bottom) - h, w, h);
  }

  double pinnedPetX(PetRoomPosition position) =>
      position.x.clamp(minPetX, maxPetX);

  double approachX(RoomFurniture item) =>
      (furnitureBounds(item).center.dx / size.width).clamp(minPetX, maxPetX);
}

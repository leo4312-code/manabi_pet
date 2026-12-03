import 'pet_catalog.dart';

enum GrowthReaction {
  blink(1, 360),
  tilt(1, 850),
  sit(1, 1300),
  wave(2, 1100),
  jump(2, 850),
  roll(3, 1050),
  dance(3, 1350),
  joy(4, 1200),
  stars(4, 1400);

  const GrowthReaction(this.level, this._milliseconds);

  final int level;
  final int _milliseconds;
  Duration get duration => Duration(milliseconds: _milliseconds);

  static Iterable<GrowthReaction> unlocked(int friendship) => values.where(
      (reaction) => reaction.level <= PetCatalog.friendshipLevel(friendship));

  // A tap retains its existing expression, so the normal-face blink is idle only.
  static GrowthReaction forTap(int friendship, int tapIndex) {
    final motions = unlocked(friendship).where((motion) => motion != blink);
    return motions.elementAt(tapIndex % motions.length);
  }
}

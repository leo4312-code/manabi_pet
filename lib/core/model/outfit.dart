enum OutfitSlot { hat, ribbon, pouch }

enum Accessory {
  beret(OutfitSlot.hat),
  pointedHat(OutfitSlot.hat),
  strawHat(OutfitSlot.hat),
  pinkRibbon(OutfitSlot.ribbon),
  yellowRibbon(OutfitSlot.ribbon),
  blueRibbon(OutfitSlot.ribbon),
  flowerPouch(OutfitSlot.pouch),
  bearPouch(OutfitSlot.pouch);

  const Accessory(this.slot);
  final OutfitSlot slot;
}

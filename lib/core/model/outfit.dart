enum OutfitSlot { hat, ribbon, pouch, shoulders }

enum Accessory {
  beret(OutfitSlot.hat),
  pointedHat(OutfitSlot.hat),
  strawHat(OutfitSlot.hat),
  pinkRibbon(OutfitSlot.ribbon),
  yellowRibbon(OutfitSlot.ribbon),
  blueRibbon(OutfitSlot.ribbon),
  flowerPouch(OutfitSlot.pouch),
  bearPouch(OutfitSlot.pouch),
  crown(OutfitSlot.hat, purchased: true),
  knitHat(OutfitSlot.hat, purchased: true),
  scarf(OutfitSlot.shoulders, purchased: true),
  cape(OutfitSlot.shoulders, purchased: true),
  starClip(OutfitSlot.ribbon, purchased: true),
  flowerRibbon(OutfitSlot.ribbon, purchased: true);

  const Accessory(this.slot, {this.purchased = false});
  final bool purchased;
  final OutfitSlot slot;
}

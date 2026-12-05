import '../../../core/model/outfit.dart';

const accessoryArt = <Accessory, ({String label, String path, String icon})>{
  Accessory.beret: (label: 'ベレーぼう', path: 'hat_beret', icon: '🎨'),
  Accessory.pointedHat: (label: 'とんがりぼうし', path: 'hat_pointed', icon: '🎉'),
  Accessory.strawHat: (label: 'むぎわらぼうし', path: 'hat_straw', icon: '👒'),
  Accessory.pinkRibbon: (label: 'ピンクのリボン', path: 'ribbon_pink', icon: '🎀'),
  Accessory.yellowRibbon: (label: 'きいろのリボン', path: 'ribbon_yellow', icon: '🎀'),
  Accessory.blueRibbon: (label: 'みずいろのリボン', path: 'ribbon_blue', icon: '🎀'),
  Accessory.flowerPouch: (label: 'おはなのポシェット', path: 'pouch_flower', icon: '🌸'),
  Accessory.bearPouch: (label: 'くまさんのポシェット', path: 'pouch_bear', icon: '🧸'),
};

String accessoryAsset(Accessory item) =>
    'assets/dressing/${accessoryArt[item]!.path}.png';

// Source sprites already place the accessory on the 724px character canvas.
// Draw order is back to front within the accessory stack.
const outfitDrawOrder = [OutfitSlot.pouch, OutfitSlot.hat, OutfitSlot.ribbon];
const accessoryScale = 1.0;

// Standing expressions share the same accessory canvas.
bool supportsOutfit(String mood) => switch (mood) {
      'normal' || 'happy' || 'shy' || 'surprised' || 'thinking' => true,
      _ => false,
    };

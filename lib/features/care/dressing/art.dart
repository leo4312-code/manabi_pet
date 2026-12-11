import 'package:flutter/widgets.dart';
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
  Accessory.crown: (label: 'おうかん', path: 'crown', icon: ''),
  Accessory.knitHat: (label: 'ニットぼう', path: 'knit_hat', icon: ''),
  Accessory.scarf: (label: 'マフラー', path: 'scarf', icon: ''),
  Accessory.cape: (label: 'ケープ', path: 'cape', icon: ''),
  Accessory.starClip: (label: 'ほしの かみかざり', path: 'star_clip', icon: ''),
  Accessory.flowerRibbon: (label: 'おはなの リボン', path: 'flower_ribbon', icon: ''),
};

String accessoryAsset(Accessory item) =>
    'assets/dressing/${accessoryArt[item]!.path}.png';

// Source sprites already place the accessory on the 724px character canvas.
// Draw order is back to front within the accessory stack.
const outfitDrawOrder = [
  OutfitSlot.shoulders,
  OutfitSlot.pouch,
  OutfitSlot.hat,
  OutfitSlot.ribbon
];
// New, tightly trimmed sprites are placed in the same square as the original
// character and legacy accessory images. Dimensions are in 195px art space.
const _trimmedBounds = {
  Accessory.crown: Rect.fromLTWH(69, 9, 57, 37),
  Accessory.knitHat: Rect.fromLTWH(63, 1, 69, 62),
  Accessory.scarf: Rect.fromLTWH(60, 99, 75, 48),
  Accessory.cape: Rect.fromLTWH(46, 93, 103, 69),
  Accessory.starClip: Rect.fromLTWH(125, 38, 29, 22),
  Accessory.flowerRibbon: Rect.fromLTWH(120, 35, 38, 25),
};

class AccessoryLayer extends StatelessWidget {
  const AccessoryLayer(this.item, {super.key});
  final Accessory item;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(accessoryAsset(item),
        fit: BoxFit.contain, excludeFromSemantics: true);
    final bounds = _trimmedBounds[item];
    return IgnorePointer(
      child: SizedBox(
        width: 220,
        height: 195,
        child: bounds == null
            ? image
            : FittedBox(
                child: SizedBox(
                  width: 195,
                  height: 195,
                  child: Stack(children: [
                    Positioned.fromRect(rect: bounds, child: image),
                  ]),
                ),
              ),
      ),
    );
  }
}

// Standing expressions and food illustrations share the accessory canvas.
bool supportsOutfit(String mood) => switch (mood) {
      'normal' || 'happy' || 'shy' || 'surprised' || 'thinking' || 'eating' => true,
      _ => false,
    };

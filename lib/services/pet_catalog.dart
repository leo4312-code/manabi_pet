/// Pure catalog and friendship labels; used by the UI and unit tests.
class PetItem {
  const PetItem(this.id, this.name, this.emoji, this.description, this.price,
      {required this.permanent, this.fullOnly = false, this.asset});
  final String id;
  final String name;
  final String emoji;
  final String description;
  final int price;
  final bool permanent;
  final bool fullOnly;
  final String? asset;
}

class PetCatalog {
  const PetCatalog._();
  static const items = <PetItem>[
    PetItem('apple', 'りんご', '🍎', 'ごはん', 5, permanent: false),
    PetItem('strawberry', 'いちご', '🍓', 'ごはん', 10, permanent: false),
    PetItem('cake', 'ケーキ', '🍰', 'とくべつな ごはん', 20, permanent: false),
    PetItem('ball', 'ボール', '⚽', 'なんどでも あそべる', 20, permanent: true),
    PetItem('teddy', 'くまさん', '🧸', 'なんどでも あそべる', 35, permanent: true),
    PetItem('plant', 'おはな', '🪴', 'おへやを かざれる', 30, permanent: true),
    PetItem('rug', 'ラグ', '🧶', 'おへやを かざれる', 45, permanent: true),
    PetItem('lamp', 'ランプ', '💡', 'おへやを かざれる', 60, permanent: true),
    PetItem('crown', 'おうかん', '', 'きせかえ', 55,
        permanent: true, fullOnly: true, asset: 'assets/dressing/crown.png'),
    PetItem('knitHat', 'ニットぼう', '', 'きせかえ', 35,
        permanent: true, fullOnly: true, asset: 'assets/dressing/knit_hat.png'),
    PetItem('scarf', 'マフラー', '', 'きせかえ', 30,
        permanent: true, fullOnly: true, asset: 'assets/dressing/scarf.png'),
    PetItem('cape', 'ケープ', '', 'きせかえ', 45,
        permanent: true, fullOnly: true, asset: 'assets/dressing/cape.png'),
    PetItem('starClip', 'ほしの かみかざり', '', 'きせかえ', 35,
        permanent: true,
        fullOnly: true,
        asset: 'assets/dressing/star_clip.png'),
    PetItem('flowerRibbon', 'おはなの リボン', '', 'きせかえ', 40,
        permanent: true,
        fullOnly: true,
        asset: 'assets/dressing/flower_ribbon.png'),
    PetItem('curtains', 'カーテン', '', 'おへやを かざれる', 45,
        permanent: true,
        fullOnly: true,
        asset: 'assets/furniture/curtains.png'),
    PetItem('cushion', 'クッション', '', 'おへやを かざれる', 30,
        permanent: true, fullOnly: true, asset: 'assets/furniture/cushion.png'),
    PetItem('bed', 'ベッド', '', 'おへやを かざれる', 65,
        permanent: true, fullOnly: true, asset: 'assets/furniture/bed.png'),
    PetItem('wallArt', 'かべかざり', '', 'おへやを かざれる', 35,
        permanent: true,
        fullOnly: true,
        asset: 'assets/furniture/wall_art.png'),
  ];

  static int friendshipLevel(int points) {
    if (points < 20) return 1;
    if (points < 50) return 2;
    if (points < 80) return 3;
    return 4;
  }

  static String friendshipStage(int points) => const [
        'はじめまして',
        'なかよし',
        'だいすき',
        'ずっとともだち',
      ][friendshipLevel(points) - 1];
}

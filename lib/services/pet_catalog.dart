/// Pure catalog and friendship labels; used by the UI and unit tests.
class PetItem {
  const PetItem(this.id, this.name, this.emoji, this.description, this.price,
      {required this.permanent});
  final String id;
  final String name;
  final String emoji;
  final String description;
  final int price;
  final bool permanent;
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

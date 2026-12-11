/// Reaction text and effects. Stateless to keep existing save data untouched.
class PetReaction {
  const PetReaction._();

  static String tapMessage(int friendship) {
    if (friendship >= 80) return 'ずっと いっしょだよ！';
    if (friendship >= 50) return 'だいすき！ また あそぼう！';
    if (friendship >= 20) return 'えへへ！ もっと あそぼう！';
    return 'えへへ！ うれしいな！';
  }

  static String foodMessage(String food, int friendship) {
    final greeting = friendship >= 50 ? 'いっしょに たべると うれしいね！' : '';
    final base = switch (food) {
      'strawberry' => 'あまーい！ いちご おいしい！',
      'cake' => 'わあ！ ケーキだ！ ごちそうさま！',
      _ => 'しゃくしゃく！ りんご おいしい！',
    };
    return greeting.isEmpty ? base : '$base $greeting';
  }

  static String foodEffect(String food) => switch (food) {
        'strawberry' => '🍓',
        'cake' => '💖',
        _ => '🍎',
      };

  static String toyMessage(String toy, int friendship) {
    final base = toy == 'teddy' ? 'ぎゅー！ くまさんと あそんだよ！' : 'ぽーん！ ボールで あそんだよ！';
    return friendship >= 80 ? '$base たのしいね！' : base;
  }

  static String toyEffect(String toy) => toy == 'teddy' ? '🧸' : '⚽';
}

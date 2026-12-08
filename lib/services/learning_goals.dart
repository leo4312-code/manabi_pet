/// Describes the content being practiced, not a measured learning outcome.
///
/// Keep these descriptions aligned with the real question generators.
class LearningGoals {
  const LearningGoals._();

  static const Map<String, String> topics = {
    'かず': '数える・大小を比べる・数の増減を考える',
    'かたち': '形・大きさ・向き・並びを見分ける',
    'なかまわけ': '共通点を探す・分類する・条件を比べる',
    'ならびかた': '繰り返しの決まりを見つけて次を予想する',
    'もじ': 'ひらがなの形と音に親しむ',
    'えいご': 'アルファベットと英単語の音・意味に親しむ',
  };

  static const Map<String, List<String>> levels = {
    'かず': [
      '1〜5個を数える',
      '1〜10個を数え、数の大小を比べる',
      '簡単な数の増減を考える',
    ],
    'かたち': [
      '丸・三角・四角を見分ける',
      '形の大小・色・向きを見比べる',
      '2つの形の並ぶ順序を見分ける',
    ],
    'なかまわけ': [
      '果物・動物・乗り物を仲間で分ける',
      '道具の使い道や色・形で分類する',
      '仲間外れと2つの条件を見分ける',
    ],
    'ならびかた': [
      '短い繰り返しの続きを考える',
      '4〜5個の並びの規則を探す',
      '複数の要素を含む並びを予想する',
    ],
    'もじ': [
      'ひらがな46文字の形と音に親しむ',
      '音を聞いて合うひらがなを選ぶ',
      '似た文字を見分け、苦手な文字を復習する',
    ],
    'えいご': [
      'アルファベット26文字を見分ける',
      '身近な英単語20語を音と絵で学ぶ',
      '発展的な英単語20語を音と絵で学ぶ',
    ],
  };

  static String topic(String topic) {
    final description = topics[topic];
    if (description == null) {
      throw ArgumentError.value(topic, 'topic', 'Unknown learning topic');
    }
    return description;
  }

  static String level(String topic, int level) {
    final descriptions = levels[topic];
    if (descriptions == null) {
      throw ArgumentError.value(topic, 'topic', 'Unknown learning topic');
    }
    RangeError.checkValueInInterval(level, 1, 3, 'level');
    return descriptions[level - 1];
  }
}

// Prototype 13: reusable, pure-Dart expression rules.
// Presentation images and timers stay in the Flutter widget.
class FuwamaruExpressions {
  static const List<String> tapCycle = ['happy', 'shy', 'surprised'];

  static String forTap(int tapCount) {
    if (tapCount <= 0) {
      return 'happy';
    }
    return tapCycle[(tapCount - 1) % tapCycle.length];
  }

  static bool isKnownMood(String mood) => const {
        'normal',
        'happy',
        'shy',
        'surprised',
        'thinking',
        'eating',
        'sleepy',
        'sleeping',
      }.contains(mood);
}

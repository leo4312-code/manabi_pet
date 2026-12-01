# Prototype 16 — Hiragana test correction

This patch changes **only** `test/hiragana_game_test.dart`.

The three failing tests incorrectly used `q.prompt.contains(q.correct)` to detect answer leakage.
Generic Japanese instructions naturally contain kana such as 「え」「お」「は」「を」, even when no answer is shown.

Tests now assert the prompt is the expected fixed, answer-independent instruction.
LV1 still verifies that the answer is supplied by sound and `visual == 🔊`; the row-session test still verifies all 46 characters are partitioned into ten rows and each character appears exactly once per attempt.

To apply: overwrite `test/hiragana_game_test.dart` in the root of the Flutter project, then run `flutter test test/hiragana_game_test.dart --reporter expanded` and `flutter test`.

No Flutter SDK is installed in the preparation environment, so execution of Dart/Flutter tests has not been verified here.

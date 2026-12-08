import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../../games/learning_questions.dart';
import '../../../services/question_deck.dart';

class EnglishClip {
  const EnglishClip({
    required this.id,
    required this.text,
    required this.label,
    required this.level,
  });

  final String id;
  final String text;
  final String label;
  final int level;
  String get asset => 'audio/english/$id.wav';
  String get illustration => 'assets/learning/english/$id.png';
}

class EnglishQuestions {
  EnglishQuestions(this.clips, this.bundledAssets, [Random? random])
      : _random = random ?? Random();

  final List<EnglishClip> clips;
  final Set<String> bundledAssets;
  final Random _random;
  final _decks = <int, QuestionDeck<EnglishClip>>{};

  static Future<EnglishQuestions> load(AssetBundle bundle) async {
    final catalog =
        jsonDecode(await bundle.loadString('tools/english_tts/catalog.json'))
            as List;
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    return EnglishQuestions([
      for (final item in catalog.cast<Map<String, dynamic>>())
        EnglishClip(
          id: item['id'] as String,
          text: item['text'] as String,
          label: item['label'] as String,
          level: item['level'] as int,
        ),
    ], manifest.listAssets().toSet());
  }

  LearningQuestion next(int level) {
    final pool = clips.where((item) => item.level == level).toList();
    final target =
        _decks.putIfAbsent(level, () => QuestionDeck(pool, _random)).next();
    final distractors = pool.where((item) => item != target).toList()
      ..shuffle(_random);
    final choices = [target, ...distractors.take(2)]..shuffle(_random);
    final audio = bundledAssets.contains('assets/${target.asset}');
    return LearningQuestion(
      level == 1
          ? 'おなじ アルファベットは どれ？'
          : audio
              ? 'えいごを きいて えを えらぼう！'
              : 'この えいごに あう えは どれ？',
      target.text,
      target.label,
      choices.map((item) => item.label).toList(),
      level == 1
          ? 'うえの もじと おなじ かたちを さがそう！'
          : audio
              ? 'もういちど おとを きいて、えを よく みよう！'
              : 'えいごの もじと えを よく みよう！',
      audioAsset: audio ? target.asset : null,
      choiceIllustrations: {
        if (level > 1)
          for (final item in choices)
            if (bundledAssets.contains(item.illustration))
              item.label: item.illustration,
      },
      supportsAudio: true,
    );
  }
}

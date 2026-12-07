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
        jsonDecode(await bundle.loadString('assets/audio/english/catalog.json'))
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
    final options = [
      target.label,
      ...distractors.take(2).map((item) => item.label)
    ]..shuffle(_random);
    return LearningQuestion(
      level == 1 ? 'おなじ アルファベットは どれ？' : 'この えいごは どれかな？',
      target.text,
      target.label,
      options,
      'さがすのは ${target.label} だよ',
      audioAsset: bundledAssets.contains('assets/${target.asset}')
          ? target.asset
          : null,
      supportsAudio: true,
    );
  }
}

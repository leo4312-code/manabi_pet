import 'package:flutter/services.dart';

import 'kana_catalog.dart';

/// Keeps a lesson on one voice set, including when staging is incomplete.
enum KanaVoiceSet {
  legacy('audio/hiragana'),
  adjusted('audio/japanese_tts_08_full_adjusted');

  const KanaVoiceSet(this.directory);

  final String directory;
  static const adjustedRequested = bool.fromEnvironment('MANABI_KANA_TTS');

  static KanaVoiceSet select(Iterable<String> bundledAssets,
      {required bool useAdjusted}) {
    if (!useAdjusted) return legacy;
    final paths = bundledAssets.toSet();
    return KanaCatalog.audioFiles.values.every(
            (file) => paths.contains('assets/${adjusted.directory}/$file'))
        ? adjusted
        : legacy;
  }

  static Future<KanaVoiceSet> load(AssetBundle bundle) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      return select(manifest.listAssets(), useAdjusted: adjustedRequested);
    } catch (_) {
      return legacy;
    }
  }

  ({String path, double volume})? forKana(String kana) {
    final file = KanaCatalog.audioFiles[kana];
    if (file == null) return null;
    // New recordings were adjusted offline. Only the legacy bank needs
    // the historical, recording-specific attenuation table.
    return (
      path: '$directory/$file',
      volume: this == adjusted ? 1.0 : KanaCatalog.volumeFor(kana),
    );
  }
}

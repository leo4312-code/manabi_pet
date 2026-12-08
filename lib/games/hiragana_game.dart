import '../widgets/activity_surface.dart';
import '../core/audio/audio_service.dart';
import '../features/audio/audio_scope.dart';
import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:audioplayers/audioplayers.dart';

import '../services/kana_catalog.dart';
import '../services/kana_progress.dart';
import '../services/kana_voice_set.dart';
import '../core/persistence/app_save_data.dart';

/// Hiragana sound-identification practice using all 46 basic kana.
/// Each item has exactly one correct option; prompts do not require reading
/// instructions to be able to recognize matching glyphs.
class HiraganaQuestion {
  const HiraganaQuestion({
    required this.prompt,
    required this.visual,
    required this.options,
    required this.correct,
    required this.hint,
    required this.audioKana,
  });

  final String prompt;
  final String visual;
  final List<String> options;
  final String correct;
  final String hint;

  /// One of the bundled 46 basic hiragana audio samples.
  final String audioKana;
}

class HiraganaQuestionFactory {
  HiraganaQuestionFactory([Random? random]) : random = random ?? Random();

  final Random random;
  static const kana = KanaCatalog.kana;
  static const rows = KanaCatalog.rows;
  static const rowNames = KanaCatalog.rowNames;
  String? _lastPresented;

  static const similarGroups = [
    ['あ', 'お'],
    ['い', 'り'],
    ['う', 'ら'],
    ['え', 'ん', 'れ', 'わ', 'ね'],
    ['か', 'や'],
    ['き', 'さ', 'ち'],
    ['く', 'へ'],
    ['け', 'は', 'ほ'],
    ['こ', 'に'],
    ['し', 'つ'],
    ['す', 'む'],
    ['せ', 'も'],
    ['そ', 'て', 'を'],
    ['た', 'な'],
    ['ぬ', 'め', 'ね'],
    ['の', 'め'],
    ['ひ', 'ゆ'],
    ['ふ', 'う'],
    ['ま', 'よ'],
    ['み', 'む'],
    ['や', 'ゆ'],
    ['ら', 'ろ', 'る'],
    ['と', 'ち'],
  ];

  List<HiraganaQuestion> createRowSession(int rowIndex,
          {int level = 1, AppSaveData? progress}) =>
      createSession(level, rowIndex: rowIndex, progress: progress);

  /// A bounded session samples without replacement, favoring review evidence.
  List<HiraganaQuestion> createSession(int level,
      {int? rowIndex, AppSaveData? progress}) {
    RangeError.checkValueInInterval(level, 1, 3);
    if (level == 1) rowIndex ??= 0;
    if (rowIndex != null) RangeError.checkValueInInterval(rowIndex, 0, 9);
    final pool = rowIndex == null ? kana : rows[rowIndex];
    final remaining = List<String>.from(pool);
    final count = level == 1 ? remaining.length : 3;
    final questions = <HiraganaQuestion>[];
    for (var i = 0; i < count; i++) {
      final candidates =
          remaining.where((item) => i != 0 || item != _lastPresented).toList();
      final choices = candidates.isEmpty ? remaining : candidates;
      final correct = _pick(choices, level == 3 ? progress : null);
      remaining.remove(correct);
      questions.add(forKana(level, correct, optionsPool: pool));
    }
    _lastPresented = questions.last.correct;
    return questions;
  }

  void rememberPresented(String kana) => _lastPresented = kana;

  HiraganaQuestion create(int level) {
    RangeError.checkValueInInterval(level, 1, 3);
    final pool = kana.where((item) => item != _lastPresented).toList();
    final correct = pool[random.nextInt(pool.length)];
    _lastPresented = correct;
    return forKana(level, correct);
  }

  String _pick(List<String> pool, AppSaveData? progress) {
    if (progress == null) return pool[random.nextInt(pool.length)];
    final weights = [
      for (final item in pool) KanaProgress.reviewWeight(progress, item)
    ];
    var ticket =
        random.nextInt(weights.fold<int>(0, (sum, value) => sum + value));
    for (var i = 0; i < pool.length; i++) {
      ticket -= weights[i];
      if (ticket < 0) return pool[i];
    }
    return pool.last;
  }

  HiraganaQuestion forKana(int level, String correct,
      {List<String>? optionsPool}) {
    RangeError.checkValueInInterval(level, 1, 3);
    if (!kana.contains(correct)) throw ArgumentError.value(correct, 'correct');
    final pool = optionsPool ?? kana;
    final options = level == 1 && optionsPool != null
        ? (List<String>.from(pool)..shuffle(random))
        : _choices(correct, level == 3 ? kana : pool, similar: level == 3);
    return HiraganaQuestion(
      prompt: level == 1
          ? 'おとを きいて おなじ もじを えらぼう！'
          : level == 2
              ? 'こえを きいて えらぼう！'
              : 'にている もじから えらぼう！',
      visual: level == 1 ? correct : '🔊',
      options: options,
      correct: correct,
      hint: level == 1
          ? 'うえの もじの かたちを よく みよう！'
          : level == 2
              ? 'もういちど おとを きいてみよう！'
              : 'にている もじの ちがいを くらべよう！',
      audioKana: correct,
    );
  }

  List<String> _choices(String correct, List<String> pool,
      {bool similar = false}) {
    // お and を share their pronunciation; an audio-only item cannot offer both.
    bool allowed(String item) =>
        item != correct &&
        !((correct == 'お' && item == 'を') || (correct == 'を' && item == 'お'));
    final others = pool.where(allowed).toList()..shuffle(random);
    final preferred = similar
        ? similarGroups
            .where((group) => group.contains(correct))
            .expand((group) => group)
            .where(allowed)
            .toSet()
            .toList()
        : <String>[];
    preferred.shuffle(random);
    final distractors = <String>{...preferred, ...others};
    return <String>[correct, ...distractors.take(2)]..shuffle(random);
  }
}

class HiraganaGameDialog extends StatefulWidget {
  const HiraganaGameDialog({
    super.key,
    required this.level,
    required this.reward,
    required this.onCompleted,
    this.onActivity,
    this.rowIndex,
    this.onLetterResult,
    this.onAnswer,
    this.progress,
    this.questionFactory,
  });

  final int? rowIndex;
  final AppSaveData? progress;
  final HiraganaQuestionFactory? questionFactory;
  final void Function(String kana, int question, bool correct)? onAnswer;
  final void Function(String kana, bool firstTry, bool usedHint)?
      onLetterResult;
  final int level;
  final int reward;
  final VoidCallback onCompleted;
  final void Function(int mistakes, int hints)? onActivity;

  @override
  State<HiraganaGameDialog> createState() => _HiraganaGameDialogState();
}

class _HiraganaGameDialogState extends State<HiraganaGameDialog> {
  late final HiraganaQuestionFactory _factory;
  AudioPlayer? _player;
  StreamSubscription<void>? _voiceCompletion;
  VoidCallback? _releaseVoice;
  Timer? _voiceGuard;
  Timer? _playDeadline;
  Completer<void>? _playWaiter;
  int _voiceAttempt = 0;
  bool _playing = false;
  bool _heardQuestion = false;
  bool _voiceError = false;
  KanaVoiceSet _voiceSet = KanaVoiceSet.legacy;
  bool _loadingVoiceSet = KanaVoiceSet.adjustedRequested;
  bool _startedVoiceSetLoad = false;

  late HiraganaQuestion _question;
  late final List<HiraganaQuestion> _questions;
  int _questionMistakes = 0;
  String? _selected;
  int _round = 1;
  int _mistakes = 0;
  int _hintsUsed = 0;
  bool _showHint = false;
  bool _hintCounted = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _factory = widget.questionFactory ?? HiraganaQuestionFactory();
    _questions = _factory.createSession(widget.level,
        rowIndex: widget.rowIndex, progress: widget.progress);
    _question = _questions.first;
    _factory.rememberPresented(_question.correct);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadingVoiceSet || _startedVoiceSetLoad) return;
    _startedVoiceSetLoad = true;
    unawaited(_loadVoiceSet(DefaultAssetBundle.of(context)));
  }

  Future<void> _loadVoiceSet(AssetBundle bundle) async {
    final selected = await KanaVoiceSet.load(bundle);
    if (!mounted) return;
    setState(() {
      _voiceSet = selected;
      _loadingVoiceSet = false;
    });
  }

  @override
  void dispose() {
    _stopVoice();
    super.dispose();
  }

  void _endVoice() {
    _voiceGuard?.cancel();
    _voiceGuard = null;
    _releaseVoice?.call();
    _releaseVoice = null;
  }

  void _stopVoice() {
    _voiceAttempt++;
    _cancelVoiceStart();
    unawaited(_voiceCompletion?.cancel());
    _voiceCompletion = null;
    final player = _player;
    _player = null;
    if (player != null) {
      unawaited(player.dispose().catchError((Object _) {}));
    }
    _endVoice();
  }

  Future<void> _startVoice(AudioPlayer player, String asset, double volume) {
    final waiter = Completer<void>();
    _playWaiter = waiter;
    _playDeadline = Timer(const Duration(seconds: 4), () {
      if (!waiter.isCompleted) {
        waiter.completeError(TimeoutException('Kana audio did not start'));
      }
    });
    player.play(AssetSource(asset), volume: volume).then((_) {
      if (!waiter.isCompleted) waiter.complete();
    }, onError: (Object error, StackTrace stack) {
      if (!waiter.isCompleted) waiter.completeError(error, stack);
    });
    return waiter.future;
  }

  void _cancelVoiceStart() {
    _playDeadline?.cancel();
    _playDeadline = null;
    final waiter = _playWaiter;
    _playWaiter = null;
    if (waiter != null && !waiter.isCompleted) {
      waiter.completeError(StateError('Kana playback cancelled'));
    }
  }

  Future<void> _playQuestion() async {
    if (_finishing || _playing || _loadingVoiceSet) {
      return;
    }
    final voice = _voiceSet.forKana(_question.audioKana);
    if (voice == null) {
      setState(() => _voiceError = true);
      return;
    }
    setState(() {
      _playing = true;
      _voiceError = false;
    });
    _stopVoice();
    final attempt = _voiceAttempt;
    // A delayed stop, source load or completion belongs to its original play.
    final player = AudioPlayer()..positionUpdater = null;
    _player = player;
    _voiceCompletion = player.onPlayerComplete.listen((_) {
      if (attempt == _voiceAttempt) _endVoice();
    }, onError: (Object _) {
      if (attempt == _voiceAttempt) _endVoice();
    });
    _releaseVoice = AudioScope.of(context)?.beginVoice();
    _voiceGuard = Timer(const Duration(seconds: 6), _endVoice);
    try {
      // The playback begins only after the child taps the button.
      // A single sound file is used, never the browser's TTS engine.
      await _startVoice(player, voice.path, voice.volume);
      if (mounted && attempt == _voiceAttempt) {
        setState(() => _heardQuestion = true);
      }
    } catch (_) {
      if (mounted && attempt == _voiceAttempt) {
        _stopVoice();
        setState(() {
          _voiceError = true;
          _playing = false;
        });
      }
    } finally {
      if (mounted && attempt == _voiceAttempt) {
        _cancelVoiceStart();
        setState(() => _playing = false);
      }
    }
  }

  void _hint() {
    setState(() {
      _showHint = true;
      if (!_hintCounted) {
        _hintsUsed++;
        _hintCounted = true;
      }
    });
  }

  void _choose(String value) {
    if (_finishing || !_heardQuestion || _selected == _question.correct) {
      return;
    }
    AudioScope.cue(context,
        value == _question.correct ? SoundCue.success : SoundCue.error);
    widget.onAnswer
        ?.call(_question.correct, _round, value == _question.correct);
    setState(() {
      _selected = value;
      if (value != _question.correct) {
        _mistakes++;
        _questionMistakes++;
        _showHint = true;
        if (!_hintCounted) {
          _hintsUsed++;
          _hintCounted = true;
        }
      }
    });
  }

  void _advance() {
    if (_finishing || _selected != _question.correct) {
      return;
    }
    widget.onLetterResult?.call(
      _question.correct,
      _questionMistakes == 0 && !_hintCounted,
      _hintCounted,
    );
    if (_round == _questionCount) {
      _finishing = true;
      Navigator.of(context).pop();
      widget.onActivity?.call(_mistakes, _hintsUsed);
      widget.onCompleted();
    } else {
      _stopVoice();
      setState(() {
        _round++;
        _question = _questions[_round - 1];
        _factory.rememberPresented(_question.correct);
        _questionMistakes = 0;
        _selected = null;
        _showHint = false;
        _hintCounted = false;
        _heardQuestion = false;
        _playing = false;
        _voiceError = false;
      });
    }
  }

  int get _questionCount => _questions.length;

  @override
  Widget build(BuildContext context) {
    final success = _selected == _question.correct;
    final row = widget.rowIndex ?? (widget.level == 1 ? 0 : null);
    final dialog = ActivityDialog(
      palette: ActivityPalette.learning,
      title: Text('もじ LV${widget.level} '
          '${row == null ? '' : HiraganaQuestionFactory.rowNames[row]}'
          '　$_round / $_questionCount'),
      content: SizedBox(
        width: 530,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_question.prompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5E4),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                    _voiceError && _heardQuestion
                        ? _question.correct
                        : _question.visual,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 44, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _playing || _loadingVoiceSet ? null : _playQuestion,
                icon: const Icon(Icons.volume_up),
                label: Text(_playing
                    ? 'さいせいちゅう'
                    : (_heardQuestion ? 'もういちど きく' : 'おとを きく')),
              ),
              if (_voiceError) ...[
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                      '「${_question.audioKana}」のおとが でません。もういちど きくか、もじで れんしゅうしてね。',
                      style: TextStyle(fontSize: 14)),
                ),
                TextButton(
                  onPressed: () {
                    _hint();
                    setState(() => _heardQuestion = true);
                  },
                  child: const Text('もじを みて つづける'),
                ),
              ],
              if (!_heardQuestion)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('まず おとを きいてね！', style: TextStyle(fontSize: 16)),
                ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final option in _question.options)
                    Semantics(
                      button: true,
                      label: 'もじ $option',
                      child: InkWell(
                        onTap: _heardQuestion ? () => _choose(option) : null,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 105,
                          height: 95,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _selected == option
                                ? const Color(0xFFFFE4AF)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _selected == option
                                  ? const Color(0xFFE4AB57)
                                  : const Color(0xFFD4D9D9),
                              width: 3,
                            ),
                          ),
                          child: Text(option,
                              style: const TextStyle(
                                  fontSize: 49, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (success)
                const Text('せいかい！ よく できたね！',
                    style: TextStyle(fontSize: 20, color: Color(0xFF287E61))),
              if (_showHint && !success)
                Text(_question.hint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17)),
              const SizedBox(height: 12),
              Text('ぜんぶ できたら 🪙 ${widget.reward}',
                  style: const TextStyle(fontSize: 16)),
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child:
                    Text('おとを きいて、もじを えらんでね！', style: TextStyle(fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('もどる')),
        TextButton(onPressed: _hint, child: const Text('ヒント')),
        FilledButton(
          onPressed: success ? _advance : null,
          child: Text(_round == _questionCount ? 'できた！' : 'つぎへ'),
        ),
      ],
    );
    return PopScope<void>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _stopVoice();
      },
      child: dialog,
    );
  }
}

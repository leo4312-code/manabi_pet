import '../widgets/activity_surface.dart';
import '../core/audio/audio_service.dart';
import '../features/audio/audio_scope.dart';
import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:audioplayers/audioplayers.dart';

import '../services/question_rotation.dart';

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
  static const kana = [
    'あ',
    'い',
    'う',
    'え',
    'お',
    'か',
    'き',
    'く',
    'け',
    'こ',
    'さ',
    'し',
    'す',
    'せ',
    'そ',
    'た',
    'ち',
    'つ',
    'て',
    'と',
    'な',
    'に',
    'ぬ',
    'ね',
    'の',
    'は',
    'ひ',
    'ふ',
    'へ',
    'ほ',
    'ま',
    'み',
    'む',
    'め',
    'も',
    'や',
    'ゆ',
    'よ',
    'ら',
    'り',
    'る',
    'れ',
    'ろ',
    'わ',
    'を',
    'ん',
  ];

  /// LV1 rows are fixed, but the order of questions and choices is random.
  static const List<List<String>> rows = [
    ['あ', 'い', 'う', 'え', 'お'],
    ['か', 'き', 'く', 'け', 'こ'],
    ['さ', 'し', 'す', 'せ', 'そ'],
    ['た', 'ち', 'つ', 'て', 'と'],
    ['な', 'に', 'ぬ', 'ね', 'の'],
    ['は', 'ひ', 'ふ', 'へ', 'ほ'],
    ['ま', 'み', 'む', 'め', 'も'],
    ['や', 'ゆ', 'よ'],
    ['ら', 'り', 'る', 'れ', 'ろ'],
    ['わ', 'を', 'ん'],
  ];

  static const rowNames = [
    'あ行',
    'か行',
    'さ行',
    'た行',
    'な行',
    'は行',
    'ま行',
    'や行',
    'ら行',
    'わ行',
  ];

  /// Create the full question set for one LV1 attempt. Every kana occurs
  /// exactly once; no ordered recitation can reveal the next correct answer.
  List<HiraganaQuestion> createRowSession(int rowIndex) {
    if (rowIndex < 0 || rowIndex >= rows.length) {
      throw RangeError.range(rowIndex, 0, rows.length - 1);
    }
    final characters = List<String>.from(rows[rowIndex])..shuffle(random);
    return characters.map((correct) {
      final options = List<String>.from(rows[rowIndex])..shuffle(random);
      return HiraganaQuestion(
        prompt: 'こえを きいて えらぼう！',
        visual: '🔊',
        options: options,
        correct: correct,
        hint: 'もういちど おとを きいてみよう！',
        audioKana: correct,
      );
    }).toList();
  }

  static const _firstSounds = [
    ('あ', '🍬', 'あめ'),
    ('い', '🐕', 'いぬ'),
    ('う', '🐄', 'うし'),
    ('え', '🦐', 'えび'),
    ('お', '👹', 'おに'),
    ('か', '🐢', 'かめ'),
    ('き', '🦊', 'きつね'),
    ('く', '🐻', 'くま'),
    ('こ', '🐨', 'こあら'),
    ('さ', '🐟', 'さかな'),
    ('し', '🦌', 'しか'),
    ('た', '🐙', 'たこ'),
    ('ね', '🐈', 'ねこ'),
    ('は', '🌸', 'はな'),
    ('ほ', '⭐', 'ほし'),
    ('や', '⛰️', 'やま'),
    ('り', '🍎', 'りんご'),
  ];

  static const _words = [
    ('あお', '🔵', 'あ', 'お'),
    ('いえ', '🏠', 'い', 'え'),
    ('うえ', '⬆️', 'う', 'え'),
    ('あい', '❤️', 'あ', 'い'),
    ('いぬ', '🐕', 'い', 'ぬ'),
    ('うし', '🐄', 'う', 'し'),
    ('かめ', '🐢', 'か', 'め'),
    ('くま', '🐻', 'く', 'ま'),
    ('さる', '🐒', 'さ', 'る'),
    ('たこ', '🐙', 'た', 'こ'),
    ('ねこ', '🐈', 'ね', 'こ'),
    ('はな', '🌸', 'は', 'な'),
    ('ほし', '⭐', 'ほ', 'し'),
    ('やま', '⛰️', 'や', 'ま'),
    ('ゆき', '❄️', 'ゆ', 'き'),
  ];

  HiraganaQuestion create(int level) {
    if (level < 1 || level > 3) {
      throw RangeError.range(level, 1, 3);
    }
    if (level == 1) {
      final correct = kana[random.nextInt(kana.length)];
      return HiraganaQuestion(
        prompt: 'こえを きいて えらぼう！',
        visual: '🔊',
        options: _choices(correct),
        correct: correct,
        hint: 'もういちど、こえを きいてみよう！',
        audioKana: correct,
      );
    }
    if (level == 2) {
      final sample = _firstSounds[random.nextInt(_firstSounds.length)];
      return HiraganaQuestion(
        prompt: 'はじめの おとは どれかな？',
        visual: sample.$2,
        options: _choices(sample.$1),
        correct: sample.$1,
        hint: 'ことばの さいしょの おとを きこう！',
        audioKana: sample.$1,
      );
    }
    final sample = _words[random.nextInt(_words.length)];
    return HiraganaQuestion(
      prompt: 'さいごの おとを いれよう！',
      visual: '${sample.$2}   ${sample.$3} ◯',
      options: _choices(sample.$4),
      correct: sample.$4,
      hint: 'ことばの さいごの おとを きこう！',
      audioKana: sample.$4,
    );
  }

  List<String> _choices(String correct) {
    final others = kana.where((item) => item != correct).toList()
      ..shuffle(random);
    return <String>[correct, ...others.take(2)]..shuffle(random);
  }
}

class HiraganaGameDialog extends StatefulWidget {
  const HiraganaGameDialog({
    super.key,
    required this.level,
    required this.reward,
    required this.onCompleted,
    this.onActivity,
    this.onAnswer,
    this.rowIndex = 0,
    this.onLetterResult,
  });

  final int rowIndex;
  final void Function(String kana, bool firstTry, bool usedHint)?
      onLetterResult;
  final int level;
  final int reward;
  final VoidCallback onCompleted;
  final void Function(int mistakes, int hints)? onActivity;
  final void Function(int question, bool correct)? onAnswer;

  @override
  State<HiraganaGameDialog> createState() => _HiraganaGameDialogState();
}

class _HiraganaGameDialogState extends State<HiraganaGameDialog> {
  final _factory = HiraganaQuestionFactory();
  final _rotation = QuestionRotation();
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _voiceCompletion;
  VoidCallback? _releaseVoice;
  int _voiceAttempt = 0;
  bool _playing = false;
  bool _heardQuestion = false;
  bool _voiceError = false;

  late HiraganaQuestion _question;
  late final List<HiraganaQuestion> _rowQuestions;
  int _questionMistakes = 0;
  String? _selected;
  int _round = 1;
  int _mistakes = 0;
  int _hintsUsed = 0;
  bool _showHint = false;
  bool _hintCounted = false;
  bool _finishing = false;

  HiraganaQuestion _nextQuestion() => _rotation.next(
        () => _factory.create(widget.level),
        (q) => '${q.prompt}|${q.visual}|${q.correct}',
      );

  static const Map<String, String> _audioFiles = {
    'あ': 'a.wav',
    'い': 'i.wav',
    'う': 'u.wav',
    'え': 'e.wav',
    'お': 'o.wav',
    'か': 'ka.wav',
    'き': 'ki.wav',
    'く': 'ku.wav',
    'け': 'ke.wav',
    'こ': 'ko.wav',
    'さ': 'sa.wav',
    'し': 'shi.wav',
    'す': 'su.wav',
    'せ': 'se.wav',
    'そ': 'so.wav',
    'た': 'ta.wav',
    'ち': 'chi.wav',
    'つ': 'tsu.wav',
    'て': 'te.wav',
    'と': 'to.wav',
    'な': 'na.wav',
    'に': 'ni.wav',
    'ぬ': 'nu.wav',
    'ね': 'ne.wav',
    'の': 'no.wav',
    'は': 'ha.wav',
    'ひ': 'hi.wav',
    'ふ': 'fu.wav',
    'へ': 'he.wav',
    'ほ': 'ho.wav',
    'ま': 'ma.wav',
    'み': 'mi.wav',
    'む': 'mu.wav',
    'め': 'me.wav',
    'も': 'mo.wav',
    'や': 'ya.wav',
    'ゆ': 'yu.wav',
    'よ': 'yo.wav',
    'ら': 'ra.wav',
    'り': 'ri.wav',
    'る': 'ru.wav',
    'れ': 're.wav',
    'ろ': 'ro.wav',
    'わ': 'wa.wav',
    'を': 'wo.wav',
    'ん': 'n.wav',
  };

  @override
  void initState() {
    super.initState();
    _rowQuestions = widget.level == 1
        ? _factory.createRowSession(widget.rowIndex)
        : <HiraganaQuestion>[];
    _question = widget.level == 1 ? _rowQuestions.first : _nextQuestion();
    _player.setReleaseMode(ReleaseMode.stop);
    _voiceCompletion = _player.onPlayerComplete.listen(
      (_) => _endVoice(),
      onError: (Object _) => _endVoice(),
    );
  }

  @override
  void dispose() {
    _voiceAttempt++;
    _voiceCompletion?.cancel();
    _endVoice();
    _player.dispose();
    super.dispose();
  }

  void _endVoice() {
    _releaseVoice?.call();
    _releaseVoice = null;
  }

  void _stopVoice() {
    _voiceAttempt++;
    _player.stop();
    _endVoice();
  }

  Future<void> _playQuestion() async {
    if (_finishing || _playing) {
      return;
    }
    final file = _audioFiles[_question.audioKana];
    if (file == null) {
      setState(() => _voiceError = true);
      return;
    }
    setState(() {
      _playing = true;
      _voiceError = false;
    });
    final attempt = ++_voiceAttempt;
    _endVoice();
    _releaseVoice = AudioScope.of(context)?.beginVoice();
    try {
      // The playback begins only after the child taps the button.
      // A single sound file is used, never the browser's TTS engine.
      await _player.play(AssetSource('audio/hiragana/$file'));
      if (mounted && attempt == _voiceAttempt) {
        setState(() => _heardQuestion = true);
      }
    } catch (_) {
      if (attempt == _voiceAttempt) _endVoice();
      if (mounted && attempt == _voiceAttempt) {
        setState(() => _voiceError = true);
      }
    } finally {
      if (mounted && attempt == _voiceAttempt) {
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
    widget.onAnswer?.call(_round, value == _question.correct);
    AudioScope.cue(context,
        value == _question.correct ? SoundCue.success : SoundCue.error);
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
      _stopVoice();
      Navigator.of(context).pop();
      widget.onActivity?.call(_mistakes, _hintsUsed);
      widget.onCompleted();
    } else {
      _stopVoice();
      setState(() {
        _round++;
        _question =
            widget.level == 1 ? _rowQuestions[_round - 1] : _nextQuestion();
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

  int get _questionCount => widget.level == 1 ? _rowQuestions.length : 3;

  @override
  Widget build(BuildContext context) {
    final success = _selected == _question.correct;
    return ActivityDialog(
      palette: ActivityPalette.learning,
      title: Text(widget.level == 1
          ? 'もじ LV1 ${HiraganaQuestionFactory.rowNames[widget.rowIndex]}　$_round / $_questionCount'
          : 'もじ LV${widget.level}　$_round / 3'),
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
                child: Text(_question.visual,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 44, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _playing ? null : _playQuestion,
                icon: const Icon(Icons.volume_up),
                label: Text(_playing
                    ? 'さいせいちゅう'
                    : (_heardQuestion ? 'もういちど きく' : 'おとを きく')),
              ),
              if (_voiceError)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('おとが でません。おとなに きいてね。',
                      style: TextStyle(fontSize: 14)),
                ),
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
  }
}

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const ManabiPetApp());

class ManabiPetApp extends StatelessWidget {
  const ManabiPetApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'まなびペット',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFF8CCFD3)),
        home: const HomeScreen(),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _cream = Color(0xFFFFF8EC);
  static const _ink = Color(0xFF514E4B);
  final _random = Random();

  int coins = 20;
  int friendship = 0;
  int apples = 1;
  bool jumping = false;
  bool loading = true;
  String message = 'ふわまるを タップしてね！';

  // Cleared stages are persisted as keys 1..3. Review rewards remain available.
  final Set<int> clearedLevels = {};
  final Map<int, DateTime> lastCleared = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      coins = prefs.getInt('coins') ?? 20;
      friendship = prefs.getInt('friendship') ?? 0;
      apples = prefs.getInt('apples') ?? 1;
      clearedLevels
        ..clear()
        ..addAll(prefs.getStringList('cleared_levels')?.map(int.tryParse).whereType<int>() ?? <int>[]);
      lastCleared.clear();
      for (var level = 1; level <= 3; level++) {
        final raw = prefs.getString('last_clear_$level');
        final date = raw == null ? null : DateTime.tryParse(raw);
        if (date != null) lastCleared[level] = date;
      }
      loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('coins', coins);
    await prefs.setInt('friendship', friendship);
    await prefs.setInt('apples', apples);
    await prefs.setStringList('cleared_levels', clearedLevels.map((v) => '$v').toList());
    for (final entry in lastCleared.entries) {
      await prefs.setString('last_clear_${entry.key}', entry.value.toIso8601String());
    }
  }

  void _jump() {
    setState(() => jumping = true);
    Future.delayed(const Duration(milliseconds: 420), () {
      if (mounted) setState(() => jumping = false);
    });
  }

  void reactToTap() {
    setState(() {
      friendship = (friendship + 1).clamp(0, 100).toInt();
      message = 'えへへ！ うれしいな！';
    });
    _jump();
    _save();
  }

  int _rewardFor(int level) {
    final base = level * 10;
    if (!clearedLevels.contains(level)) return base;
    final previous = lastCleared[level];
    if (previous != null && DateTime.now().difference(previous).inHours >= 48) {
      return (base * .5).round();
    }
    return (base * .25).round();
  }

  void openLearning() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('かずを まなぼう'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('すきな レベルを えらんでね', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 12),
              for (var level = 1; level <= 3; level++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: SizedBox(
                    width: double.infinity,
                    height: 70,
                    child: FilledButton.tonal(
                      onPressed: level > 1 && !clearedLevels.contains(level - 1)
                          ? null
                          : () {
                              Navigator.pop(dialogContext);
                              openCountingGame(level);
                            },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('LV$level  ${level == 1 ? '1〜3' : level == 2 ? '1〜5' : '1〜10'}',
                              style: const TextStyle(fontSize: 19)),
                          Text(level > 1 && !clearedLevels.contains(level - 1)
                              ? '🔒'
                              : '${clearedLevels.contains(level) ? '✓  ' : '★  '}🪙${_rewardFor(level)}',
                              style: const TextStyle(fontSize: 17)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('もどる'))],
      ),
    );
  }

  void openCountingGame(int level) {
    final maxCount = level == 1 ? 3 : level == 2 ? 5 : 10;
    final target = _random.nextInt(maxCount) + 1;
    final available = max(target + 2, level == 1 ? 5 : level == 2 ? 7 : 12);
    final selected = <int>{};
    var hint = false;
    var completing = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text('かず LV$level　りんごを $targetこ えらぼう'),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('タップして えらんでね', style: TextStyle(fontSize: 18)),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(available, (index) {
                    final active = selected.contains(index);
                    return Semantics(
                      label: 'りんご ${index + 1} ${active ? '選択中' : '未選択'}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => update(() {
                          if (active) {
                            selected.remove(index);
                          } else if (selected.length < target) {
                            selected.add(index);
                          }
                        }),
                        child: Container(
                          width: 70,
                          height: 76,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active ? const Color(0xFFFFE0A3) : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: active ? const Color(0xFFEA9E35) : const Color(0xFFE8D9BE), width: 3),
                          ),
                          child: Text(active ? '✅' : '🍎', style: const TextStyle(fontSize: 35)),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Text('${selected.length} / $target', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                if (hint) const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('りんごを ひとつずつ かぞえよう！', style: TextStyle(fontSize: 17)),
                ),
                const SizedBox(height: 4),
                Text('クリアでもらえる：🪙 ${_rewardFor(level)}', style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => update(() { selected.clear(); hint = false; }), child: const Text('やりなおす')),
            TextButton(onPressed: () => update(() => hint = true), child: const Text('ヒント')),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('もどる')),
            FilledButton(
              onPressed: selected.length == target && !completing
                  ? () {
                      completing = true;
                      final reward = _rewardFor(level);
                      Navigator.pop(dialogContext);
                      setState(() {
                        coins += reward;
                        clearedLevels.add(level);
                        lastCleared[level] = DateTime.now();
                        message = 'できたね！ 🪙 $reward コイン もらったよ！';
                      });
                      _jump();
                      _save();
                      _showReward(reward, level);
                    }
                  : null,
              child: const Text('できた！'),
            ),
          ],
        ),
      ),
    );
  }

  void _showReward(int reward, int level) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('🎉 やったね！'),
        content: Text('かず LV$level クリア！\n🪙 $reward コインを もらったよ！',
            style: const TextStyle(fontSize: 22), textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('おへやへ')),
          FilledButton(onPressed: () {
            Navigator.pop(dialogContext);
            openLearning();
          }, child: const Text('つぎも まなぶ')),
        ],
      ),
    );
  }

  void openShop() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('おみせ'),
        content: const Text('りんご 🍎  5コイン\n\nふわまるに あげられるよ！', style: TextStyle(fontSize: 20)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('もどる')),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() {
                if (coins >= 5) {
                  coins -= 5;
                  apples++;
                  message = 'りんごを かったよ！';
                } else {
                  message = 'コインが たりないよ。まなんで あつめよう！';
                }
              });
              _save();
            },
            child: const Text('かう（5コイン）'),
          ),
        ],
      ),
    );
  }

  void feed() {
    setState(() {
      if (apples > 0) {
        apples--;
        friendship = (friendship + 3).clamp(0, 100).toInt();
        message = 'もぐもぐ！ おいしいね！';
      } else {
        message = 'りんごが ないよ。おみせに いってみよう！';
      }
    });
    if (apples >= 0 && message.startsWith('もぐ')) _jump();
    _save();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _cream,
        body: SafeArea(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('まなびペット', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _ink)),
                                Wrap(spacing: 12, children: [_pill('🪙 $coins'), _pill('🍎 $apples'), _pill('❤️ $friendship')]),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              constraints: const BoxConstraints(minHeight: 270),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5F5),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(color: const Color(0xFFC6E5E4), width: 3),
                              ),
                              child: Column(
                                children: [
                                  const Text('ふわまるの おへや', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF668A89))),
                                  const SizedBox(height: 12),
                                  GestureDetector(
                                    onTap: reactToTap,
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 240),
                                      curve: Curves.easeOut,
                                      transform: Matrix4.translationValues(0, jumping ? -22 : 0, 0),
                                      child: const Fuwamaru(),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, color: Color(0xFF6A6563))),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 16,
                              runSpacing: 12,
                              children: [
                                _menuButton('📚', 'まなぶ', openLearning, const Color(0xFFFFD5A2)),
                                _menuButton('🍎', 'おせわ', feed, const Color(0xFFFFCFCF)),
                                _menuButton('🛍️', 'おみせ', openShop, const Color(0xFFCEE9CF)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      );

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      );

  Widget _menuButton(String emoji, String label, VoidCallback onPressed, Color color) => SizedBox(
        width: 170,
        height: 94,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: _ink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 30)),
              Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
}

class Fuwamaru extends StatelessWidget {
  const Fuwamaru({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 180,
        height: 165,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(left: 10, top: 8, child: _ear(-0.25)),
            Positioned(right: 10, top: 8, child: _ear(0.25)),
            Positioned(
              top: 31,
              child: Container(
                width: 143,
                height: 128,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(72),
                  border: Border.all(color: const Color(0xFFD7E4E7), width: 3),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('●     ●', style: TextStyle(fontSize: 18, color: Color(0xFF544F58))),
                    const Text('ᴗ', style: TextStyle(fontSize: 26, height: 0.8, color: Color(0xFF544F58))),
                    const SizedBox(height: 5),
                    Text('★', style: TextStyle(fontSize: 28, color: Colors.amber.shade400)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  Widget _ear(double angle) => Transform.rotate(
        angle: angle,
        child: Container(
          width: 48,
          height: 87,
          decoration: BoxDecoration(
            color: const Color(0xFF9DDDEB),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0xFF83C8DC), width: 3),
          ),
        ),
      );
}

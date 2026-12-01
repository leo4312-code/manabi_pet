import 'package:material_ui/material_ui.dart';

void main() => runApp(const ManabiPetApp());

class ManabiPetApp extends StatelessWidget {
  const ManabiPetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'まなびペット',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, fontFamily: 'sans-serif'),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int coins = 20;
  int friendship = 0;
  int apples = 1;
  int selectedApples = 0;
  bool jumping = false;
  String message = 'ふわまるを タップしてね！';

  void reactToTap() {
    setState(() {
      jumping = true;
      friendship = (friendship + 1).clamp(0, 100).toInt();
      message = 'えへへ！ うれしいな！';
    });
    Future.delayed(const Duration(milliseconds: 420), () {
      if (mounted) setState(() => jumping = false);
    });
  }

  void openLearning() {
    selectedApples = 0;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('かず LV1：りんごを 3こ えらぼう'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('りんごを タップしてね', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                children: List.generate(5, (index) {
                  final isSelected = index < selectedApples;
                  return InkWell(
                    onTap: () {
                      if (selectedApples < 3) {
                        updateDialog(() => selectedApples++);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 58,
                      height: 66,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFFFE3AF) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3C788), width: 2),
                      ),
                      child: const Text('🍎', style: TextStyle(fontSize: 35)),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              Text('$selectedApples / 3', style: const TextStyle(fontSize: 24)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => updateDialog(() => selectedApples = 0),
              child: const Text('やりなおす'),
            ),
            FilledButton(
              onPressed: selectedApples == 3
                  ? () {
                      Navigator.pop(dialogContext);
                      setState(() {
                        coins += 10;
                        message = 'できたね！ 10コイン もらったよ！';
                      });
                    }
                  : null,
              child: const Text('できた！'),
            ),
          ],
        ),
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
        jumping = true;
        Future.delayed(const Duration(milliseconds: 420), () {
          if (mounted) setState(() => jumping = false);
        });
      } else {
        message = 'りんごが ないよ。おみせに いってみよう！';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8EC),
      body: SafeArea(
        child: LayoutBuilder(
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
                        const Text('まなびペット', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF6B6864))),
                        Wrap(spacing: 16, children: [
                          _pill('🪙 $coins'),
                          _pill('🍎 $apples'),
                          _pill('❤️ $friendship'),
                        ]),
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
  }

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      );

  Widget _menuButton(String icon, String label, VoidCallback onPressed, Color color) =>
      SizedBox(
        width: 170,
        height: 94,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: const Color(0xFF514E4B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(icon, style: const TextStyle(fontSize: 30)),
              Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
}

class Fuwamaru extends StatelessWidget {
  const Fuwamaru({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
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
  }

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

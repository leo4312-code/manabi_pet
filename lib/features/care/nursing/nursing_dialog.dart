import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/application/app_controller.dart';
import '../../../core/model/outfit.dart';
import '../../../widgets/activity_surface.dart';
import '../../../widgets/fuwamaru.dart';
import '../napping/nap_scene.dart';
import '../napping/nap_session.dart';
import 'nursing_session.dart';

class NursingDialog extends StatefulWidget {
  const NursingDialog({
    super.key,
    required this.outfit,
    required this.onCompleted,
  });

  final Map<OutfitSlot, Accessory> outfit;
  final VoidCallback onCompleted;

  @override
  State<NursingDialog> createState() => _NursingDialogState();
}

class _NursingDialogState extends State<NursingDialog> {
  final _session = NursingSession();
  bool _adultPlayed = false;
  bool _adultGateOpen = false;
  bool _recovered = false;
  Timer? _recovery;

  @override
  void dispose() {
    _recovery?.cancel();
    super.dispose();
  }

  void _care(NursingAction action) {
    if (!_session.apply(action)) return;
    setState(() {});
    if (_session.complete) {
      _recovery = Timer(const Duration(milliseconds: 1200), () {
        if (!mounted || !_session.claimCompletion()) return;
        setState(() => _recovered = true);
        widget.onCompleted();
      });
    }
  }

  Future<void> _adultPlay() async {
    if (_adultGateOpen || _adultPlayed || _session.complete) return;
    _adultGateOpen = true;
    final allowed = await showDialog<bool>(
      context: context,
      builder: (_) => const _AdultPretendMedicine(),
    );
    _adultGateOpen = false;
    if (mounted && allowed == true && !_session.complete) {
      setState(() => _adultPlayed = true);
    }
  }

  String get _message {
    if (_recovered) return 'げんきに なったよ！ ありがとう！';
    return switch (_session.last) {
      null => 'ちょっと げんきが ないみたい',
      NursingAction.water => 'お水を のんで ほっとしたよ',
      NursingAction.towel => 'つめたい タオルが きもちいいね',
      NursingAction.blanket =>
        widget.outfit.isEmpty ? 'あったかい おふとんで ひとやすみ' : 'こものを おいて おふとんで ひとやすみ',
    };
  }

  @override
  Widget build(BuildContext context) {
    final done = _recovered;
    final dialog = ActivityDialog(
      palette: ActivityPalette.rest,
      title: const Text('ふわまるの かんびょう'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(_message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 183,
                width: double.infinity,
                child: _portrait(),
              ),
              const SizedBox(height: 8),
              if (done)
                const Text('なかよし ＋${AppController.nursingFriendshipReward}！',
                    style: TextStyle(fontSize: 20))
              else ...[
                LinearProgressIndicator(
                    value: _session.count / NursingAction.values.length,
                    semanticsLabel: 'かんびょうの すすみぐあい'),
                const SizedBox(height: 8),
                for (final action in NursingAction.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        key: ValueKey('nursing-${action.name}'),
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 49)),
                        onPressed: _session.hasDone(action)
                            ? null
                            : () => _care(action),
                        icon: Icon(_session.hasDone(action)
                            ? Icons.check
                            : switch (action) {
                                NursingAction.water =>
                                  Icons.water_drop_outlined,
                                NursingAction.towel => Icons.dry_cleaning,
                                NursingAction.blanket => Icons.bed_outlined,
                              }),
                        label: Text(action.label),
                      ),
                    ),
                  ),
                TextButton(
                  onPressed:
                      _adultPlayed || _session.complete ? null : _adultPlay,
                  child:
                      Text(_adultPlayed ? 'おとなが お薬ごっこを てつだったよ' : 'おとなと お薬ごっこ'),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(done ? 'おへやへ' : 'やめて おへやへ'),
        ),
      ],
    );
    return PopScope<void>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _recovery?.cancel();
      },
      child: dialog,
    );
  }

  Widget _portrait() {
    final last = _session.last;
    if (!_recovered && last == NursingAction.blanket) {
      return const NapScene(phase: NapPhase.tuckedIn);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        const ActivityBackdrop(),
        FittedBox(
          child: SizedBox(
            width: 250,
            height: 205,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Fuwamaru(
                  grounded: true,
                  mood: _recovered
                      ? 'happy'
                      : _session.count >= 2
                          ? 'normal'
                          : 'shy',
                  effect: _recovered ? '✨' : '',
                  outfit: widget.outfit,
                ),
                if (!_recovered && last == NursingAction.towel)
                  Positioned(
                    right: 23,
                    top: 63,
                    width: 65,
                    height: 41,
                    child: Transform.rotate(
                      angle: -.20,
                      child: Image.asset('assets/care/bath_towel.png',
                          excludeFromSemantics: true),
                    ),
                  ),
                if (!_recovered && last == NursingAction.water)
                  const Positioned(
                    right: 35,
                    bottom: 65,
                    child: Icon(Icons.water_drop,
                        color: Color(0xFF63B6D8), size: 32),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AdultPretendMedicine extends StatefulWidget {
  const _AdultPretendMedicine();

  @override
  State<_AdultPretendMedicine> createState() => _AdultPretendMedicineState();
}

class _AdultPretendMedicineState extends State<_AdultPretendMedicine> {
  late final _left = 12 + Random().nextInt(8);
  late final _right = 5 + Random().nextInt(8);
  String _answer = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('保護者の方へ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('ゲームの中で、大人がふわまるにお薬を渡すごっこ遊びです。'),
              Text('保護者確認　$_left ＋ $_right ＝？'),
              TextField(
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'こたえ'),
                onChanged: (answer) => setState(() => _answer = answer),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('もどる')),
          FilledButton(
              onPressed: int.tryParse(_answer.trim()) == _left + _right
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('おとなが わたす')),
        ],
      );
}

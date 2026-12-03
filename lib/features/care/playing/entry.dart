import '../../../widgets/activity_surface.dart';
import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../../../services/pet_reaction.dart';
import '../care_feature.dart';

class PlayingFeature implements CareFeature {
  PlayingFeature(this._care);

  final CareContext _care;

  @override
  final action = const CareAction('toy', CarePolicy.incidental);

  CareShortcut get shortcut => CareShortcut(
        emoji: '⚽',
        label: 'あそぶ',
        color: const Color(0xFFDCD4FF),
        open: open,
      );

  void open() {
    if (!_care.canStart(action)) return;
    _care.showDialog(
      context: _care.context(),
      builder: (context) => ActivityDialog(
        palette: ActivityPalette.care,
        headerArt: 'assets/backgrounds/home_room.jpg',
        title: const Text('🧸 なにで あそぶ？'),
        content: SizedBox(
          width: 350,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _toyButton(context, '⚽ ボールで あそぶ', 'ball'),
            const SizedBox(height: 10),
            _toyButton(context, '🧸 くまさんと あそぶ', 'teddy'),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('もどる'),
          ),
        ],
      ),
    );
  }

  Widget _toyButton(BuildContext context, String title, String id) {
    final enabled = _care.controller.owned(id);
    return SizedBox(
      width: double.infinity,
      height: 65,
      child: FilledButton.tonal(
        onPressed: enabled
            ? () {
                Navigator.pop(context);
                play(id);
              }
            : null,
        child: Text(enabled ? title : '$title（おみせで かえるよ）',
            style: const TextStyle(fontSize: 16)),
      ),
    );
  }

  void play(String id) {
    if (!_care.canStart(action)) return;
    if (!_care.controller.owned(id)) {
      _care.setMessage('おもちゃは おみせで かえるよ！');
      return;
    }
    final lease = _care.begin(action);
    if (lease == null) return;
    if (!lease.complete(commit: () => _care.controller.playToy(id))) {
      lease.cancel();
      return;
    }
    _care.setMessage(
        PetReaction.toyMessage(id, _care.controller.state.friendship));
    AudioScope.cue(_care.context(), SoundCue.toy);
    _care.react('happy', PetReaction.toyEffect(id), lease: lease);
    _care.jump();
  }
}

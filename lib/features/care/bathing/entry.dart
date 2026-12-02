import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../care_feature.dart';
import 'bathing_dialog.dart';

class BathingFeature implements CareFeature {
  BathingFeature(this._care);

  final CareContext _care;

  @override
  final action = const CareAction('bathing', CarePolicy.exclusiveModal);

  Widget menuItem(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 62,
        child: FilledButton.tonal(
          onPressed: _care.coordinator.canStart(action)
              ? () {
                  Navigator.pop(context);
                  open();
                }
              : null,
          child: const Text('🛁 おふろ（むりょう）', style: TextStyle(fontSize: 20)),
        ),
      );

  Future<void> open() => _care.runModal(
        action: action,
        openingMessage: 'おふろで きれいにしよう！',
        builder: (lease, session) => BathingDialog(onCompleted: () {
          if (!_care.canInteract()) return;
          lease.complete(commit: () => _care.controller.completeBath(session));
        }),
        onClosed: (completed) {
          _care.setMessage(
              completed ? 'ぴかぴか！ おふろ きもちよかったよ！' : 'また いっしょに おふろに はいろうね！');
          if (completed) {
            AudioScope.cue(_care.context(), SoundCue.bath);
            _care.react('happy', '✨');
          }
        },
      );
}

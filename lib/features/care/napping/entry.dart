import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../care_feature.dart';
import 'nap_dialog.dart';
import 'nap_session.dart';

class NappingFeature implements CareFeature {
  NappingFeature(this._care);

  final CareContext _care;
  final _reactions = NapWakeReactions();

  @override
  final action = const CareAction('napping', CarePolicy.exclusiveModal);

  CareShortcut get shortcut => CareShortcut(
        emoji: '🌙',
        label: 'おひるね',
        color: const Color(0xFFE6DDF5),
        open: open,
        enabled: _care.canStart(action),
      );

  Future<void> open() => _care.runModal(
        action: action,
        openingMessage: 'ふわまると のんびり おひるねしよう！',
        builder: (lease, session) => NapDialog(
          reactions: _reactions,
          onCompleted: (message) {
            if (!_care.canInteract()) return;
            if (lease.complete(
                commit: () => _care.controller.completeNap(session))) {
              _care.setMessage(message);
            }
          },
        ),
        onClosed: (completed) {
          if (completed) {
            AudioScope.cue(_care.context(), SoundCue.nap);
            _care.react('happy', '✨');
          } else {
            _care.setMessage('また のんびり おひるねしようね！');
          }
        },
      );
}

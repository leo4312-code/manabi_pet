import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../care_feature.dart';
import 'nursing_dialog.dart';

class NursingFeature implements CareFeature {
  NursingFeature(this._care);

  final CareContext _care;

  @override
  final action = const CareAction('nursing', CarePolicy.exclusiveModal);

  Widget menuItem(BuildContext context) => CareMenuButton(
        label: 'かんびょう',
        onPressed: _care.canStart(action)
            ? () {
                Navigator.pop(context);
                open();
              }
            : null,
      );

  Future<void> open() => _care.runModal(
        action: action,
        openingMessage: 'ふわまるを そっと おせわしよう',
        builder: (lease, session) => NursingDialog(
          outfit: {
            for (final entry in _care.controller.state.outfit.entries)
              if (_care.controller.canEquip(entry.value))
                entry.key: entry.value,
          },
          onCompleted: () => lease.complete(
            commit: () => _care.controller.completeNursing(session),
          ),
        ),
        onClosed: (completed) {
          if (completed) {
            _care.setMessage('げんきに なったよ！ ありがとう！');
            _care.react('happy', '✨');
          } else {
            _care.resetPresentation('ふわまると おへやで あそぼう！');
          }
        },
      );
}

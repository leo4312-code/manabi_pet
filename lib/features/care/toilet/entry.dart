import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../care_feature.dart';
import 'toilet_dialog.dart';

class ToiletFeature implements CareFeature {
  ToiletFeature(this._care);

  final CareContext _care;
  @override
  final action = const CareAction('toilet', CarePolicy.exclusiveModal);

  Widget menuItem(BuildContext context) => CareMenuButton(
        label: _care.controller.entitlements.allowsCare(action.id)
            ? '🚽 トイレ'
            : '🔒 トイレ（完全版）',
        onPressed: _care.canStart(action)
            ? () {
                Navigator.pop(context);
                open();
              }
            : null,
      );

  Future<void> open() => _care.runModal(
        action: action,
        openingMessage: 'トイレに すわろう！',
        builder: (lease, session) => ToiletDialog(
          onCompleted: () => lease.complete(
              commit: () => _care.controller.completeToilet(session)),
        ),
        onClosed: (completed) {
          if (completed) {
            _care.setMessage('じょうずに できたね！');
            _care.react('happy', '✨');
          } else {
            _care.setMessage('また いっしょに やってみようね！');
          }
        },
      );
}

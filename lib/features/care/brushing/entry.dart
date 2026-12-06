import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../care_feature.dart';
import 'brushing_dialog.dart';

class BrushingFeature implements CareFeature {
  BrushingFeature(this._care);

  final CareContext _care;

  @override
  final action = const CareAction('brushing', CarePolicy.exclusiveModal);

  Widget menuItem(BuildContext context) => CareMenuButton(
        label: 'ブラッシング',
        onPressed: _care.canStart(action)
            ? () {
                Navigator.pop(context);
                open();
              }
            : null,
      );

  Future<void> open() => _care.runModal(
        action: action,
        openingMessage: 'ふわまるを ブラシで なでてあげよう！',
        builder: (lease, session) => BrushingDialog(
          onCompleted: () => lease.complete(
            commit: () => _care.controller.completeBrushing(session),
          ),
        ),
        onClosed: (completed) {
          if (!completed) {
            _care.setMessage('また ブラッシングしてね！');
            return;
          }
          _care.setMessage('ふわふわ！ ありがとう！');
          _care.react('happy', '✨');
        },
      );
}

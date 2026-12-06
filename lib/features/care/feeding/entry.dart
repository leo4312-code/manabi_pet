import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/care/care_coordinator.dart';
import '../../../services/pet_reaction.dart';
import '../care_feature.dart';

class FeedingFeature implements CareFeature {
  FeedingFeature(this._care);

  final CareContext _care;

  @override
  final action = const CareAction('feeding', CarePolicy.replaceableTimed);

  List<Widget> menuItems(BuildContext context) => [
        _foodButton(context, '🍎 りんご', 'apple'),
        _foodButton(context, '🍓 いちご', 'strawberry'),
        _foodButton(context, '🍰 ケーキ', 'cake'),
      ];

  Widget? requestHint() {
    final request = _care.controller.foodRequest;
    return request == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(request.prompt, style: const TextStyle(fontSize: 18)),
          );
  }

  int _count(String id) {
    final state = _care.controller.state;
    return switch (id) {
      'apple' => state.apples,
      'strawberry' => state.strawberries,
      'cake' => state.cakes,
      _ => 0,
    };
  }

  Widget _foodButton(BuildContext context, String label, String id) {
    final count = _count(id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SizedBox(
        height: 62,
        width: double.infinity,
        child: FilledButton.tonal(
          onPressed: count > 0
              ? () {
                  Navigator.pop(context);
                  feed(id);
                }
              : null,
          child: Text('$label　× $count', style: const TextStyle(fontSize: 20)),
        ),
      ),
    );
  }

  void feed(String id) {
    if (!_care.canStart(action) || _count(id) <= 0) return;
    final lease = _care.begin(action);
    if (lease == null) return;
    final wishedFor = _care.controller.foodRequest?.name == id;
    if (!lease.complete(commit: () => _care.controller.feed(id))) {
      lease.cancel();
      return;
    }
    _care.setMessage(wishedFor
        ? 'たべたかった ごはんだ！ ありがとう！'
        : PetReaction.foodMessage(id, _care.controller.state.friendship));
    AudioScope.cue(_care.context(), SoundCue.eat);
    _care.react('eating', wishedFor ? '💖' : PetReaction.foodEffect(id),
        lease: lease, heldItem: id, durationMs: 2400);
    _care.jump();
  }
}

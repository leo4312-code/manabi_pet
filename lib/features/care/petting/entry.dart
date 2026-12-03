import '../../../core/audio/audio_service.dart';
import '../../audio/audio_scope.dart';
import '../../../core/care/care_coordinator.dart';
import '../../../services/fuwamaru_expressions.dart';
import '../../../services/growth_reaction.dart';
import '../../../services/pet_reaction.dart';
import '../care_feature.dart';
import 'petting_service.dart';

class PettingFeature implements CareFeature {
  PettingFeature(this._care);

  final CareContext _care;
  final _reactions = PettingReactions();
  int _tapExpressionCount = 0;

  static const _tapAction = CareAction('tap', CarePolicy.incidental);
  @override
  final action = const CareAction('petting', CarePolicy.incidental);

  bool get enabled => _care.canStart(action);

  void tap() {
    final lease = _care.begin(_tapAction);
    if (lease == null) return;
    if (!lease.complete(commit: _care.controller.tapPet)) {
      lease.cancel();
      return;
    }
    _care.setMessage(PetReaction.tapMessage(_care.controller.state.friendship));
    final expression = FuwamaruExpressions.forTap(++_tapExpressionCount);
    final effect = switch (expression) {
      'shy' => '💕',
      'surprised' => '✨',
      _ => '💖',
    };
    AudioScope.cue(_care.context(), SoundCue.tap);
    _care.react(expression, effect, lease: lease);
    _care.animateReaction(
        lease,
        GrowthReaction.forTap(
            _care.controller.state.friendship, _tapExpressionCount - 1));
  }

  void stroke() {
    final lease = _care.begin(action);
    if (lease == null) return;
    if (!lease.complete(commit: _care.controller.pet)) {
      lease.cancel();
      return;
    }
    final reaction = _reactions.next();
    _care.setMessage(reaction.message);
    AudioScope.cue(_care.context(), SoundCue.petting);
    _care.react(reaction.mood, '💕',
        lease: lease, durationMs: PettingReaction.duration.inMilliseconds);
  }
}

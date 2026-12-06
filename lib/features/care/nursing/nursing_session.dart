enum NursingAction {
  water('お水を あげる'),
  towel('つめたい タオルに かえる'),
  blanket('おふとんを かける');

  const NursingAction(this.label);
  final String label;
}

class NursingSession {
  final _done = <NursingAction>{};
  NursingAction? _last;
  bool _rewarded = false;

  int get count => _done.length;
  bool get complete => count == NursingAction.values.length;
  NursingAction? get last => _last;
  bool hasDone(NursingAction action) => _done.contains(action);

  bool apply(NursingAction action) {
    if (complete || !_done.add(action)) return false;
    _last = action;
    return true;
  }

  bool claimCompletion() {
    if (!complete || _rewarded) return false;
    _rewarded = true;
    return true;
  }
}

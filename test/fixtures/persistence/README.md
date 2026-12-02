# Legacy persistence fixtures

Captured by running the unchanged app at
`575c33fba5ba1cdca02590394848b167939079eb` with Flutter 3.50.0.
The capture happened before changing `lib/main.dart` or adding a codec/store.

- `*_input.json`: raw SharedPreferences inputs, authored independently.
- `*_initial_state.json`: all 33 legacy state fields after startup.
- `*_after_tap.json`: raw stored values after one ordinary tap and all writes.

The empty case fixes initial values and the absence of startup writes.
The full case includes all 64 regular keys and unknown legacy keys.
The partial case covers plant placement fallback, malformed/offset dates,
non-numeric/duplicate/out-of-range level strings, mixed JSON value types,
unknown kana IDs, and friendship above 100 (clamped only on interaction).

These are frozen outputs of the old implementation. Do not regenerate them
from the new codec to make a failing compatibility test pass. Any intended
format/behavior change needs an explicit review and separate fixtures.

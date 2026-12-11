import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:manabi_pet/services/growth_reaction.dart';
import 'package:manabi_pet/widgets/fuwamaru.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

void main() {
  test('the original thresholds unlock cumulative motions', () {
    final expected = {
      0: 3,
      19: 3,
      20: 5,
      49: 5,
      50: 7,
      79: 7,
      80: 9,
      100: 9,
    };
    for (final entry in expected.entries) {
      expect(GrowthReaction.unlocked(entry.key),
          GrowthReaction.values.take(entry.value));
      final expectedTaps = [
        GrowthReaction.tilt,
        if (entry.value >= 5) ...[GrowthReaction.wave, GrowthReaction.jump],
        if (entry.value >= 7) ...[GrowthReaction.roll, GrowthReaction.dance],
        if (entry.value >= 9) ...[GrowthReaction.joy, GrowthReaction.stars],
      ];
      expect(
        List.generate(expectedTaps.length + 1,
            (i) => GrowthReaction.forTap(entry.key, i)),
        [...expectedTaps, expectedTaps.first],
      );
    }
  });

  Fuwamaru pet(WidgetTester tester) => tester.widget<Fuwamaru>(find
      .descendant(of: find.byType(HomeScreen), matching: find.byType(Fuwamaru))
      .first);

  testWidgets('idle waits 8–15 seconds, never saves, and yields to food',
      (tester) async {
    final store = FakeAppStore(AppSaveData(apples: 1));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    await tester.pump(const Duration(milliseconds: 7999));
    expect(pet(tester).growthMotion, isNull);
    for (var i = 0; i < 29 && pet(tester).growthMotion == null; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(pet(tester).growthMotion?.$2,
        isIn(GrowthReaction.unlocked(home.friendship)));
    expect(store.saves, isEmpty);

    home.careFeatures.feeding.feed('apple');
    await tester.pump();
    expect(pet(tester).growthMotion, isNull);
    expect(pet(tester).mood, 'eating');
    await tester.pump(const Duration(milliseconds: 1500));
    expect(pet(tester).mood, 'eating');
    expect(store.saves, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('idle never starts during care or a covered home route',
      (tester) async {
    final care = CareCoordinator();
    await tester.pumpWidget(ManabiPetApp(
      store: FakeAppStore(AppSaveData()),
      careCoordinator: care,
    ));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));
    var idleStarts = 0;
    care.addListener(() {
      if (care.active?.action.id == 'idle-growth') idleStarts++;
    });
    final blocking =
        care.begin(const CareAction('bath', CarePolicy.exclusiveModal))!;
    await tester.pump(const Duration(seconds: 15));
    expect(care.active, same(blocking));
    expect(idleStarts, 0);
    blocking.cancel();

    home.openShop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    expect(idleStarts, 0);
    expect(pet(tester).growthMotion, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    care.dispose();
  });

  testWidgets(
      'each tap replaces the previous motion and keeps reacting during the reward cooldown',
      (tester) async {
    final store = FakeAppStore(AppSaveData(friendship: 20));
    await tester.pumpWidget(ManabiPetApp(store: store));
    await tester.pump();
    final home = tester.state<HomeScreenState>(find.byType(HomeScreen));

    home.careFeatures.petting.tap();
    await tester.pump(const Duration(milliseconds: 400));
    final first = pet(tester).growthMotion!;
    expect(first.$2, GrowthReaction.tilt);
    home.careFeatures.petting.tap();
    await tester.pump();
    final next = pet(tester).growthMotion!;
    expect(next.$2, GrowthReaction.wave);
    expect(first.$1, isNot(next.$1));
    await tester.pump(const Duration(milliseconds: 1051));
    expect(pet(tester).growthMotion, next);
    expect(home.friendship, 21);
    expect(store.saves, hasLength(1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(pet(tester).growthMotion, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

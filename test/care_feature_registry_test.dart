import 'support/full_entitlements.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/app/app.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/core/persistence/app_save_data.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_app_store.dart';

void main() {
  Future<HomeScreenState> showHome(WidgetTester tester) async {
    await tester.pumpWidget(ManabiPetApp(
      entitlements: fullEntitlements(),
      store: FakeAppStore(
        AppSaveData(apples: 2, strawberries: 1, cakes: 1, hasBall: true),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return tester.state<HomeScreenState>(find.byType(HomeScreen));
  }

  testWidgets('registers nine unique feature IDs with the expected policies',
      (tester) async {
    final home = await showHome(tester);
    final actions = home.careFeatures.entries.map((entry) => entry.action);
    expect(actions.map((action) => action.id), [
      'petting',
      'feeding',
      'bathing',
      'napping',
      'toy',
      'dressing',
      'toilet',
      'brushing',
      'nursing'
    ]);
    expect(
        actions.map((action) => action.id).toSet(), hasLength(actions.length));
    expect(actions.map((action) => action.policy), [
      CarePolicy.incidental,
      CarePolicy.replaceableTimed,
      CarePolicy.exclusiveModal,
      CarePolicy.exclusiveModal,
      CarePolicy.incidental,
      CarePolicy.exclusiveModal,
      CarePolicy.exclusiveModal,
      CarePolicy.exclusiveModal,
      CarePolicy.exclusiveModal,
    ]);
  });

  testWidgets('registered shortcuts and care menu preserve the visible order',
      (tester) async {
    await showHome(tester);
    final labels = ['まなぶ', 'おせわ', 'おひるね', 'おみせ', 'あそぶ', 'もようがえ'];
    final buttons = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(FilledButton),
    );
    final rendered = tester.widgetList<FilledButton>(buttons);
    expect(
      rendered
          .map((button) => button.child)
          .whereType<Column>()
          .expand((column) => column.children)
          .whereType<Text>()
          .map((text) => text.data)
          .where(labels.contains),
      labels,
    );
    final care = find.text('おせわ');
    await tester.ensureVisible(care);
    await tester.tap(care);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final menu = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(FilledButton),
    );
    expect(
      tester.widgetList<FilledButton>(menu).map((button) {
        return (button.child! as Text).data;
      }),
      [
        '🍎 りんご　× 2',
        '🍓 いちご　× 1',
        '🍰 ケーキ　× 1',
        '🛁 おふろ（むりょう）',
        '🎀 きせかえ',
        '🚽 トイレ',
        'ブラッシング',
        'かんびょう'
      ],
    );
  });
}

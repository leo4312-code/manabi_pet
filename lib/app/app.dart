import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/core/persistence/app_store.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';

class ManabiPetApp extends StatelessWidget {
  const ManabiPetApp({super.key, this.store});
  final AppStore? store;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'まなびペット',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true, colorSchemeSeed: const Color(0xFF8CCFD3)),
        home: HomeScreen(store: store),
      );
}

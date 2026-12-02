import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/persistence/app_store.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';

class ManabiPetApp extends StatefulWidget {
  const ManabiPetApp(
      {super.key, this.store, this.controller, this.careCoordinator});
  final AppStore? store;
  final AppController? controller;
  final CareCoordinator? careCoordinator;

  @override
  State<ManabiPetApp> createState() => _ManabiPetAppState();
}

class _ManabiPetAppState extends State<ManabiPetApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        AppController(widget.store ?? SharedPreferencesAppStore());
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'まなびペット',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true, colorSchemeSeed: const Color(0xFF8CCFD3)),
        home: HomeScreen(
            store: widget.store,
            controller: _controller,
            careCoordinator: widget.careCoordinator),
      );
}

import '../core/entitlements/entitlement_service.dart';
import 'dart:async';

import '../core/audio/audio_service.dart';
import '../features/audio/audio_scope.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manabi_pet/core/care/care_coordinator.dart';
import 'package:manabi_pet/core/application/app_controller.dart';
import 'package:manabi_pet/core/persistence/app_store.dart';
import 'package:manabi_pet/core/persistence/shared_preferences_app_store.dart';
import 'package:manabi_pet/features/home/presentation/home_screen.dart';

class ManabiPetApp extends StatefulWidget {
  const ManabiPetApp(
      {super.key,
      this.store,
      this.controller,
      this.entitlements,
      this.careCoordinator,
      this.audioService});
  final AppStore? store;
  final AppController? controller;
  final EntitlementService? entitlements;
  final CareCoordinator? careCoordinator;
  final AudioService? audioService;

  @override
  State<ManabiPetApp> createState() => _ManabiPetAppState();
}

class _ManabiPetAppState extends State<ManabiPetApp>
    with WidgetsBindingObserver {
  late final AppController _controller;
  late final bool _ownsController;
  late final AudioService _audio;
  late final AudioRouteObserver _audioObserver;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        AppController(widget.store ?? SharedPreferencesAppStore(),
            entitlements: widget.entitlements);
    _audio = widget.audioService ?? AudioService();
    _audioObserver = AudioRouteObserver(_audio);
    _controller.addListener(_syncAudio);
    _syncAudio();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null) didChangeAppLifecycleState(lifecycle);
  }

  void _syncAudio() => _audio.configure(_controller.isLoading
      ? (music: false, effects: false)
      : _controller.state.audio);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _audio.setForeground(state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.resumed && !_controller.isLoading) {
      _controller.entitlements.refreshApple();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_syncAudio);
    _audio.setScene(null);
    _audio.stopEffects();
    if (widget.audioService == null) unawaited(_audio.dispose());
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'まなびペット',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true, colorSchemeSeed: const Color(0xFF8CCFD3)),
        navigatorObservers: [_audioObserver],
        builder: (context, child) => AudioScope(
          service: _audio,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _audio.unlock(),
            onPointerUp: (_) => _audio.unlock(),
            child: child,
          ),
        ),
        home: HomeScreen(
            store: widget.store,
            controller: _controller,
            careCoordinator: widget.careCoordinator),
      );
}

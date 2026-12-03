import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/audio/audio_service.dart';

class AudioScope extends InheritedWidget {
  const AudioScope({super.key, required this.service, required super.child});
  final AudioService service;

  static AudioService? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AudioScope>()?.service;

  static void cue(BuildContext context, SoundCue cue) {
    final service = of(context);
    if (service != null) unawaited(service.play(cue));
  }

  @override
  bool updateShouldNotify(AudioScope oldWidget) => service != oldWidget.service;
}

const learningAudioRoute = 'learning-audio';

class AudioRouteObserver extends NavigatorObserver {
  AudioRouteObserver(this.service);
  final AudioService service;

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    service.setScene(topRoute.settings.name == learningAudioRoute
        ? MusicTrack.learning
        : topRoute.isFirst
            ? MusicTrack.home
            : null);
  }
}

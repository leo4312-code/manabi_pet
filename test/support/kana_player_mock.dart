import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/kana_catalog.dart';

/// Exercises the actual audioplayers path without relying on device audio.
class KanaPlayerMock {
  String mode = 'success';
  final calls = <MethodCall>[];
  final _channels = <MethodChannel>[
    const MethodChannel('xyz.luan/audioplayers'),
    const MethodChannel('xyz.luan/audioplayers.global'),
    const MethodChannel('xyz.luan/audioplayers.global/events'),
    const MethodChannel('plugins.flutter.io/path_provider'),
  ];
  final pendingResume = Completer<void>();

  void install() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in List<MethodChannel>.from(_channels)) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'getTemporaryDirectory') {
          return Directory.systemTemp.path;
        }
        final args = call.arguments is Map ? call.arguments as Map : const {};
        final id = args['playerId'] as String?;
        if (call.method == 'create' && id != null) {
          final events = MethodChannel('xyz.luan/audioplayers/events/$id');
          _channels.add(events);
          messenger.setMockMethodCallHandler(events, (_) async => null);
        }
        if (call.method == 'setSourceUrl' && id != null) {
          emit(id, 'audio.onPrepared', true);
          if (mode == 'failure') {
            throw PlatformException(code: 'audio-unavailable');
          }
        }
        if (call.method == 'resume' && mode == 'hang') {
          await pendingResume.future;
          return null;
        }
        if (call.method == 'getCurrentPosition') return 0;
        if (call.method == 'getDuration') return 800;
        return null;
      });
    }
  }

  void emit(String id, String event, [Object? value]) {
    ServicesBinding.instance.channelBuffers.push(
      'xyz.luan/audioplayers/events/$id',
      const StandardMethodCodec().encodeSuccessEnvelope(
          {'event': event, if (value != null) 'value': value}),
      (_) {},
    );
  }

  void complete() {
    final call = lastVoiceSource;
    emit((call.arguments as Map)['playerId'] as String, 'audio.onComplete');
  }

  MethodCall get lastVoiceSource => calls.lastWhere(
      (call) =>
          call.method == 'setSourceUrl' &&
          KanaCatalog.audioFiles.values.contains(_file(call)),
      orElse: () => throw StateError(
          'No kana source: ${calls.map((call) => '${call.method}: ${call.arguments}').join('; ')}'));

  String _file(MethodCall call) =>
      Uri.parse((call.arguments as Map)['url'] as String)
          .path
          .replaceAll('\\', '/')
          .split('/')
          .last;

  String get lastKana => KanaCatalog.audioFiles.entries
      .firstWhere((entry) => entry.value == _file(lastVoiceSource))
      .key;

  double get lastVolume {
    final id = (lastVoiceSource.arguments as Map)['playerId'];
    return (calls
        .lastWhere((call) =>
            call.method == 'setVolume' &&
            (call.arguments as Map)['playerId'] == id)
        .arguments as Map)['volume'] as double;
  }

  void uninstall() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in _channels) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  }
}

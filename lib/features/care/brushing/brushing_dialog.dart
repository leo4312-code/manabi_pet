import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/application/app_controller.dart';
import '../../../widgets/activity_surface.dart';
import '../../../widgets/fuwamaru.dart';

class BrushingDialog extends StatefulWidget {
  const BrushingDialog({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<BrushingDialog> createState() => _BrushingDialogState();
}

class _BrushingDialogState extends State<BrushingDialog> {
  static const _sceneWidth = 320.0;
  static const _sceneHeight = 210.0;
  static const _brushWidth = 64.0;
  static const _brushHeight = 36.0;
  static const _fur = Rect.fromLTWH(67, 30, 186, 142);
  static const _requiredDistance = 440.0;
  Offset _position = const Offset(264, 172);
  double _angle = 0;
  double _progress = 0;

  bool get _finished => _progress >= 1;

  void _startStroke(DragStartDetails details) {
    if (!_finished) setState(() => _position = details.localPosition);
  }

  void _stroke(DragUpdateDetails details) {
    if (_finished) return;
    final point = details.localPosition;
    final movement = point - _position;
    setState(() {
      if (_fur.contains(_position) && _fur.contains(point)) {
        _progress = min(1, _progress + movement.distance / _requiredDistance);
      }
      _position = point;
      if (movement.distanceSquared > 1) {
        _angle = atan2(movement.dy, movement.dx.abs()).clamp(-.6, .6);
      }
    });
    if (_finished) widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) => ActivityDialog(
        palette: ActivityPalette.care,
        title: const Text('ふわまるの ブラッシング'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Semantics(
              liveRegion: true,
              child: Text(
                _finished ? 'ふわふわ！ ありがとう！' : 'ブラシで ふわまるを なでよう！',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SizedBox(
                height: 242,
                width: double.infinity,
                child: Stack(fit: StackFit.expand, children: [
                  const ActivityBackdrop(),
                  FittedBox(
                    child: GestureDetector(
                      key: const ValueKey('brushing-area'),
                      behavior: HitTestBehavior.opaque,
                      onPanStart: _startStroke,
                      onPanUpdate: _stroke,
                      child: SizedBox(
                        width: _sceneWidth,
                        height: _sceneHeight,
                        child: Stack(alignment: Alignment.center, children: [
                          Fuwamaru(
                            grounded: true,
                            mood: _finished
                                ? 'happy'
                                : _progress >= .35
                                    ? 'shy'
                                    : 'normal',
                            effect: _finished ? '✨' : '',
                          ),
                          if (!_finished)
                            Positioned(
                              left: (_position.dx - _brushWidth / 2)
                                  .clamp(0.0, _sceneWidth - _brushWidth),
                              top: (_position.dy - _brushHeight / 2)
                                  .clamp(0.0, _sceneHeight - _brushHeight),
                              width: _brushWidth,
                              height: _brushHeight,
                              child: IgnorePointer(
                                child: Transform.rotate(
                                  angle: _angle,
                                  child: Image.asset(
                                    'assets/care/grooming_brush.png',
                                    key: const ValueKey('brushing-tool'),
                                    fit: BoxFit.contain,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _progress,
              minHeight: 12,
              semanticsLabel: 'ブラッシング',
            ),
            if (_finished)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'なかよし ＋${AppController.brushingFriendshipReward}！',
                  style: TextStyle(fontSize: 20),
                ),
              ),
          ]),
        ),
        actions: [
          if (_finished)
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('おへやへ'),
            )
          else
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('やめて おへやへ'),
            ),
        ],
      );
}

import 'package:material_ui/material_ui.dart';

import '../../core/application/app_controller.dart';

class AudioSettingsPanel extends StatelessWidget {
  const AudioSettingsPanel({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('音の設定'),
        content: SizedBox(
          width: 340,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final current = controller.state.audio;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text('BGM'),
                    value: current.music,
                    onChanged: (value) => controller.setAudioSettings((
                      music: value,
                      effects: controller.state.audio.effects
                    )),
                  ),
                  SwitchListTile(
                    title: const Text('効果音'),
                    value: current.effects,
                    onChanged: (value) => controller.setAudioSettings(
                        (music: controller.state.audio.music, effects: value)),
                  ),
                  const Text('ひらがなの発音は 学習画面の音声ボタンで聞けます。'),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('もどる'),
          ),
        ],
      );
}

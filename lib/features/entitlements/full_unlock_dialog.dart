import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/entitlements/entitlement_service.dart';
import '../../widgets/activity_surface.dart';

class FullUnlockDialog extends StatefulWidget {
  const FullUnlockDialog({super.key, required this.entitlements});
  final EntitlementService entitlements;

  @override
  State<FullUnlockDialog> createState() => _FullUnlockDialogState();
}

class _FullUnlockDialogState extends State<FullUnlockDialog> {
  final _answer = TextEditingController();
  final _left = 12 + Random().nextInt(9);
  final _right = 7 + Random().nextInt(7);
  bool _verified = false;
  bool _busy = false;
  String? _status;

  void _verify() {
    final normalized = _answer.text.trim().runes.map(
        (digit) => digit >= 0xFF10 && digit <= 0xFF19 ? digit - 0xFEE0 : digit);
    final verified =
        int.tryParse(String.fromCharCodes(normalized)) == _left + _right;
    setState(() {
      _verified = verified;
      _status = verified ? null : '答えを確認してください。';
    });
  }

  Future<void> _unlock({required bool purchase}) async {
    if (!_verified || _busy || !widget.entitlements.canMockPurchase) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    String message;
    try {
      final result = purchase
          ? await widget.entitlements.purchase()
          : await widget.entitlements.restore();
      message = result ? '開発用の完全版を解放しました。' : '復元できる模擬購入がありません。';
    } catch (_) {
      message = '処理できませんでした。もう一度お試しください。';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = message;
    });
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.entitlements,
        builder: (context, _) => ActivityDialog(
          palette: ActivityPalette.learning,
          title: const Text('保護者向け　完全版のご案内'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('完全版は500円の買い切りを予定しています。'),
                  const SizedBox(height: 8),
                  const Text(
                      '全学習レベル・ひらがな46文字、すべてのお世話と部屋づくり、着せ替え、詳しい学習レポートが利用できます。'),
                  const SizedBox(height: 8),
                  const Text('無料体験に期間制限や広告はありません。'),
                  if (!widget.entitlements.canMockPurchase)
                    const Text('正式な購入と復元は準備中です。')
                  else if (!_verified) ...[
                    const SizedBox(height: 12),
                    Text('保護者確認　$_left ＋ $_right ＝？'),
                    TextField(
                      controller: _answer,
                      keyboardType: TextInputType.number,
                      onSubmitted: (_) => _verify(),
                      decoration: const InputDecoration(labelText: '計算の答え'),
                    ),
                    TextButton(onPressed: _verify, child: const Text('確認する')),
                  ] else ...[
                    const SizedBox(height: 12),
                    const Text('開発用テストです。料金は発生しません。'),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton(
                          onPressed: _busy || widget.entitlements.isFull
                              ? null
                              : () => _unlock(purchase: true),
                          child: const Text('模擬購入'),
                        ),
                        TextButton(
                          onPressed:
                              _busy ? null : () => _unlock(purchase: false),
                          child: const Text('模擬購入を復元'),
                        ),
                      ],
                    ),
                  ],
                  if (_status case final status?)
                    Semantics(liveRegion: true, child: Text(status)),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('とじる')),
          ],
        ),
      );
}

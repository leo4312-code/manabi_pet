import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/entitlements/entitlement_service.dart';
import '../../core/entitlements/apple_unlock_gateway.dart';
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

  @override
  void initState() {
    super.initState();
    if (widget.entitlements.apple case final apple?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(apple.loadProduct());
      });
    }
  }

  String? _appleStatus(CheckoutStatus status) => switch (status) {
        CheckoutStatus.idle => null,
        CheckoutStatus.starting => 'App Storeで購入を確認しています。',
        CheckoutStatus.pending => '購入は承認待ちです。確認できるまで無料体験を利用できます。',
        CheckoutStatus.restoring => '購入履歴を確認しています。',
        CheckoutStatus.purchased => '購入を確認し、完全版を解放しました。',
        CheckoutStatus.restored => '完全版の購入を復元しました。',
        CheckoutStatus.cancelled => '購入をキャンセルしました。',
        CheckoutStatus.failed => 'App Storeとの処理を完了できませんでした。',
        CheckoutStatus.notOwned => '現在有効な購入が見つかりませんでした。',
        CheckoutStatus.unverified => '購入を確認できませんでした。時間をおいて復元をお試しください。',
        CheckoutStatus.finishRetry => '購入は確認済みです。App Storeの完了処理を再試行します。',
      };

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
                  if (widget.entitlements.apple case final apple?) ...[
                    if (apple.product case final product?)
                      Text('完全版　${product.price}（買い切り）'),
                    if (apple.product == null)
                      Text(apple.loadingProduct
                          ? 'App Storeの価格を取得しています。'
                          : 'App Storeの価格を取得できません。'),
                  ] else
                    const Text('完全版は買い切りです。'),
                  const SizedBox(height: 8),
                  const Text(
                      '全学習レベル・ひらがな46文字、すべてのお世話と部屋づくり、着せ替え、詳しい学習レポートが利用できます。'),
                  const SizedBox(height: 8),
                  const Text('無料体験に期間制限や広告はありません。'),
                  if (EntitlementService.isFamilyWebBuild)
                    const Text('家族テスト用の完全版です。')
                  else if (widget.entitlements.apple == null &&
                      !widget.entitlements.canMockPurchase)
                    const Text('この環境では購入・復元は利用できません。')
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
                  ] else if (widget.entitlements.apple case final apple?) ...[
                    const SizedBox(height: 12),
                    if (widget.entitlements.isFull) const Text('完全版を利用できます。'),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (apple.product == null)
                          TextButton(
                            onPressed: apple.loadingProduct || apple.busy
                                ? null
                                : apple.loadProduct,
                            child: const Text('価格を再取得'),
                          ),
                        FilledButton(
                          onPressed: apple.product == null ||
                                  apple.loadingProduct ||
                                  apple.busy ||
                                  apple.isOwned
                              ? null
                              : apple.purchase,
                          child: const Text('完全版を購入'),
                        ),
                        TextButton(
                          onPressed: apple.busy ? null : apple.restore,
                          child: const Text('購入を復元'),
                        ),
                      ],
                    ),
                    if (_appleStatus(apple.status) case final status?)
                      Semantics(liveRegion: true, child: Text(status)),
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

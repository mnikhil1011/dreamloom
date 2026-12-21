import 'package:dreamloom/services/billing_service.dart';
import 'package:dreamloom/services/real/play_billing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' as iap;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// A purchase as the Android plugin reports it, e.g. from restore.
GooglePlayPurchaseDetails playPurchase({
  required String product,
  required PurchaseStateWrapper state,
  required bool acknowledged,
  iap.PurchaseStatus status = iap.PurchaseStatus.restored,
}) {
  final details = GooglePlayPurchaseDetails.fromPurchase(
    PurchaseWrapper(
      orderId: 'GPA.1',
      packageName: 'com.dreamloom.idle',
      purchaseTime: 0,
      purchaseToken: 'tok-$product',
      signature: '',
      products: [product],
      isAutoRenewing: false,
      originalJson: '{}',
      isAcknowledged: acknowledged,
      purchaseState: state,
    ),
  ).single;
  details.status = status;
  return details;
}

void main() {
  test('restored purchases carry whether Play acknowledged them', () {
    final done = PlayBilling.mapPurchase(
      playPurchase(
        product: 'starter_pack',
        state: PurchaseStateWrapper.purchased,
        acknowledged: true,
      ),
    );
    expect(done.status, PurchaseStatus.restored);
    expect(done.acknowledged, isTrue);
    expect(done.token, 'tok-starter_pack');

    final paidWhileClosed = PlayBilling.mapPurchase(
      playPurchase(
        product: 'starter_pack',
        state: PurchaseStateWrapper.purchased,
        acknowledged: false,
      ),
    );
    expect(paidWhileClosed.status, PurchaseStatus.restored);
    expect(paidWhileClosed.acknowledged, isFalse);
  });

  pendingRestoreTests();
}

void pendingRestoreTests() {
  test('a purchase still waiting for payment is pending, not restored', () {
    // restorePurchases() marks every purchase Play lists as restored,
    // including a UPI payment the player hasn't finished yet.
    final waiting = PlayBilling.mapPurchase(
      playPurchase(
        product: 'remove_ads',
        state: PurchaseStateWrapper.pending,
        acknowledged: false,
      ),
    );
    expect(waiting.status, PurchaseStatus.pending);
  });
}

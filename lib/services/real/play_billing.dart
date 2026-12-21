import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:in_app_purchase/in_app_purchase.dart' as iap;
import 'package:in_app_purchase_android/billing_client_wrappers.dart'
    show PurchaseStateWrapper;
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../billing_service.dart';

/// Google Play Billing through the Flutter team's in_app_purchase plugin
/// (which bundles Play Billing Library 7+; checked in RELEASE.md).
/// Purchases are checked on the phone only at launch (SPEC.md).
class PlayBilling implements BillingService {
  PlayBilling({required this.consumables}) {
    _sub = iap.InAppPurchase.instance.purchaseStream.listen(
      (list) {
        for (final p in list) {
          _events.add(mapPurchase(p));
        }
      },
      onError: (Object e) => _events.add(
        PurchaseEvent(
          productId: '',
          status: PurchaseStatus.error,
          message: '$e',
        ),
      ),
    );
  }

  /// Product ids that are consumed after granting (star packs).
  final Set<String> consumables;

  final _events = StreamController<PurchaseEvent>.broadcast();
  late final StreamSubscription<List<iap.PurchaseDetails>> _sub;
  final Map<String, iap.ProductDetails> _products = {};

  /// Maps the plugin's purchase to the game's event.
  @visibleForTesting
  static PurchaseEvent mapPurchase(iap.PurchaseDetails p) {
    // restorePurchases() marks everything Play lists as restored, including
    // purchases still waiting for payment. Those are not owned yet.
    final waiting =
        p is GooglePlayPurchaseDetails &&
        p.billingClientPurchase.purchaseState == PurchaseStateWrapper.pending;
    final status = waiting
        ? PurchaseStatus.pending
        : switch (p.status) {
            iap.PurchaseStatus.purchased => PurchaseStatus.purchased,
            iap.PurchaseStatus.restored => PurchaseStatus.restored,
            iap.PurchaseStatus.pending => PurchaseStatus.pending,
            iap.PurchaseStatus.canceled => PurchaseStatus.cancelled,
            iap.PurchaseStatus.error => PurchaseStatus.error,
          };
    return PurchaseEvent(
      productId: p.productID,
      status: status,
      token: p.verificationData.serverVerificationData,
      message: p.error?.message,
      raw: p,
      acknowledged: !p.pendingCompletePurchase,
    );
  }

  @override
  Stream<PurchaseEvent> get events => _events.stream;

  @override
  Future<bool> get available => iap.InAppPurchase.instance.isAvailable();

  @override
  Future<List<ProductInfo>> loadProducts(Set<String> ids) async {
    final r = await iap.InAppPurchase.instance.queryProductDetails(ids);
    for (final p in r.productDetails) {
      _products[p.id] = p;
    }
    return [
      for (final p in r.productDetails)
        ProductInfo(id: p.id, title: p.title, price: p.price),
    ];
  }

  @override
  Future<bool> buy(String productId, {required bool consumable}) async {
    var details = _products[productId];
    if (details == null) {
      await loadProducts({productId});
      details = _products[productId];
      if (details == null) return false;
    }
    final param = iap.PurchaseParam(productDetails: details);
    // Consumables are consumed by complete(), after the grant is saved.
    return consumable
        ? iap.InAppPurchase.instance.buyConsumable(
            purchaseParam: param,
            autoConsume: false,
          )
        : iap.InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
  }

  @override
  Future<void> restore() => iap.InAppPurchase.instance.restorePurchases();

  @override
  Future<void> complete(PurchaseEvent event) async {
    final raw = event.raw;
    if (raw is! iap.PurchaseDetails) return;
    if (consumables.contains(event.productId)) {
      // Consume only now, after the stars were granted and saved, so a
      // crash in between redelivers the purchase instead of losing it.
      final android = iap.InAppPurchase.instance
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      await android.consumePurchase(raw);
    } else if (raw.pendingCompletePurchase) {
      // Acknowledge one-time products within Play's three-day window.
      await iap.InAppPurchase.instance.completePurchase(raw);
    }
  }

  Future<void> dispose() async {
    await _sub.cancel();
    await _events.close();
  }
}

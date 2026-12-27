import 'dart:async';

enum PurchaseStatus { purchased, restored, pending, cancelled, error }

/// A purchase update from Play, already mapped away from the plugin types.
class PurchaseEvent {
  const PurchaseEvent({
    required this.productId,
    required this.status,
    this.token = '',
    this.message,
    this.raw,
    this.acknowledged = true,
  });

  final String productId;
  final PurchaseStatus status;

  /// Play's purchase token; used to never grant the same purchase twice.
  final String token;
  final String? message;

  /// The plugin's own object, needed to acknowledge or consume.
  final Object? raw;

  /// Whether Play already has this purchase acknowledged. A restored
  /// purchase that isn't was never granted: it was paid while the app was
  /// closed (a slow payment finishing later) or the app died before it
  /// could grant, so it must be granted in full, not just restored.
  final bool acknowledged;
}

/// A product as Play describes it, with Play's own localised price.
class ProductInfo {
  const ProductInfo({
    required this.id,
    required this.title,
    required this.price,
  });

  final String id;
  final String title;
  final String price;
}

abstract interface class BillingService {
  Stream<PurchaseEvent> get events;

  Future<bool> get available;

  Future<List<ProductInfo>> loadProducts(Set<String> ids);

  /// Starts a purchase; the outcome arrives on [events].
  Future<bool> buy(String productId, {required bool consumable});

  /// Asks Play for owned one-time products; they arrive as restored events.
  Future<void> restore();

  /// Acknowledges (one-time) or consumes (consumable) a granted purchase.
  Future<void> complete(PurchaseEvent event);
}

/// Scriptable fake: tests push events with [emit].
class FakeBilling implements BillingService {
  FakeBilling({this.isAvailable = true, Map<String, String>? prices})
    : prices =
          prices ??
          const {
            'remove_ads': '₹299',
            'starter_pack': '₹99',
            'golden_loom': '₹399',
            'night_pass': '₹49',
            'midnight_pass': '₹149',
            'midnight_upgrade': '₹99',
            'pack_sleepsea': '₹149',
            'pack_stargarden': '₹149',
            'pack_dunes': '₹149',
            'gems_60': '₹49',
            'gems_140': '₹99',
            'gems_400': '₹249',
            'gems_900': '₹499',
            'gems_2000': '₹999',
            'gems_4500': '₹1,999',
          };

  final bool isAvailable;
  final Map<String, String> prices;
  final _controller = StreamController<PurchaseEvent>.broadcast();
  final bought = <String>[];
  final completed = <PurchaseEvent>[];
  int restores = 0;

  /// One-time products [restore] reports as owned.
  Set<String> owned = {};

  /// Runs at the start of [restore] (tests: time passing meanwhile).
  void Function()? onRestore;

  /// If set, [buy] immediately emits this status for the product.
  PurchaseStatus? autoResult = PurchaseStatus.purchased;
  int _token = 0;

  void emit(PurchaseEvent e) => _controller.add(e);

  @override
  Stream<PurchaseEvent> get events => _controller.stream;

  @override
  Future<bool> get available async => isAvailable;

  @override
  Future<List<ProductInfo>> loadProducts(Set<String> ids) async => [
    for (final id in ids)
      if (prices.containsKey(id))
        ProductInfo(id: id, title: id, price: prices[id]!),
  ];

  @override
  Future<bool> buy(String productId, {required bool consumable}) async {
    if (!isAvailable) return false;
    bought.add(productId);
    final status = autoResult;
    if (status != null) {
      scheduleMicrotask(
        () => emit(
          PurchaseEvent(
            productId: productId,
            status: status,
            token: 'fake-token-${_token++}',
            message: status == PurchaseStatus.error ? 'Payment declined' : null,
          ),
        ),
      );
    }
    return true;
  }

  @override
  Future<void> restore() async {
    restores++;
    onRestore?.call();
    for (final id in owned) {
      emit(
        PurchaseEvent(
          productId: id,
          status: PurchaseStatus.restored,
          token: 'owned-$id',
        ),
      );
    }
  }

  @override
  Future<void> complete(PurchaseEvent event) async => completed.add(event);

  Future<void> dispose() => _controller.close();
}

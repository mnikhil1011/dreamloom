/// The planned prices in India. Only test builds show them, so that the shop
/// can be looked at before Google Play sells anything; everywhere else a
/// price comes from Play or none is shown.
abstract final class PlannedPrices {
  static const Map<String, String> rupees = {
    'gems_60': '₹49',
    'gems_140': '₹99',
    'gems_400': '₹249',
    'gems_900': '₹499',
    'gems_2000': '₹999',
    'gems_4500': '₹1,999',
    'starter_pack': '₹99',
    'remove_ads': '₹299',
    'golden_loom': '₹399',
    'night_pass': '₹49',
    'midnight_pass': '₹149',
    'midnight_upgrade': '₹99',
    'dream_jar': '₹99',
    'pack_sleepsea': '₹149',
    'pack_stargarden': '₹149',
    'pack_dunes': '₹149',
  };
}

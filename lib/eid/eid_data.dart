import 'eid_config.dart';

/// Immutable content models for the Eid storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class EidProduct {
  const EidProduct({
    required this.name,
    required this.image,
    required this.qty,
    required this.price,
    required this.mrp,
    this.offer = '',
    this.highlight = false,
    this.chip = '',
    this.rating = 0,
    this.reviews = '',
    this.time = '16 mins',
    this.stock = '',
    this.isAd = false,
    this.badge = '',
    this.similar = true,
    this.variants = '',
  });

  final String name;
  final String image;
  final String qty;
  final String price;
  final String mrp;
  final String offer;
  final bool highlight;
  final String chip;
  final int rating;
  final String reviews;
  final String time;
  final String stock;
  final bool isAd;
  final String badge;
  final bool similar;
  final String variants;

  String get asset => '$kEidAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class EidArchItem {
  const EidArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kEidAssetRoot/$image.jpg';
}

/// A small square category tile.
class EidTile {
  const EidTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kEidAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class EidDiamond {
  const EidDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kEidAssetRoot/$image.jpg';
}

class EidCalendarItem {
  const EidCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kEidAssetRoot/$image.jpg';
}

class EidBrand {
  const EidBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kEidAssetRoot/$image.jpg';
}

/// Eid-specific gift chip.
class EidGiftChip {
  const EidGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kEidAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum EidTabIcon { all, apparel, sweets, gifting, decor, prayer }

class EidTab {
  const EidTab(this.label, this.icon);

  final String label;
  final EidTabIcon icon;
}

class EidCatalog {
  const EidCatalog._();

  static const List<EidTab> tabs = [
    EidTab('All', EidTabIcon.all),
    EidTab('Apparel', EidTabIcon.apparel),
    EidTab('Sweets', EidTabIcon.sweets),
    EidTab('Gifting', EidTabIcon.gifting),
    EidTab('Decor', EidTabIcon.decor),
    EidTab('Prayer', EidTabIcon.prayer)
  ];

  /// Hero arch tiles, in reading order.
  static const List<EidTile> heroTiles = [
    EidTile('apparel-1', 'Eid Kurta'),
    EidTile('sweets-1', 'Sheer Khurma'),
    EidTile('gifts-1', 'Eidi Envelopes'),
    EidTile('decor-1', 'Lanterns'),
    EidTile('prayer-1', 'Prayer Mat'),
    EidTile('dates-1', 'Premium Dates')
  ];

  /// Festive vibe products.
  static const List<EidProduct> festiveVibes = [
    EidProduct(
      name: 'Designer Eid Kurta Set',
      image: 'apparel-1',
      qty: '1 set',
      price: '₹1,499',
      mrp: '₹2,999',
      offer: '50% OFF',
      highlight: true,
      chip: 'Cotton silk'
    ),
    EidProduct(
      name: 'Premium Sheer Khurma',
      image: 'sweets-1',
      qty: '1 kg',
      price: '₹599',
      mrp: '₹999',
      offer: '40% OFF',
      chip: 'Traditional'
    ),
    EidProduct(
      name: 'Eidi Money Envelopes',
      image: 'gifts-1',
      qty: '10 pcs',
      price: '₹149',
      mrp: '₹299',
      offer: '50% OFF',
      chip: 'Gold foil'
    ),
    EidProduct(
      name: 'Decorative Lantern Set',
      image: 'decor-1',
      qty: '3 pcs',
      price: '₹399',
      mrp: '₹799',
      offer: '50% OFF',
      chip: 'LED lights'
    ),
    EidProduct(
      name: 'Premium Prayer Mat',
      image: 'prayer-1',
      qty: '1 pc',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: 'Velvet'
    )
  ];

  static const List<EidProduct> entrance = [
    EidProduct(
      name: 'Ajwa Dates Box',
      image: 'dates-1',
      qty: '500g',
      price: '₹899',
      mrp: '₹1,499',
      offer: '40% OFF',
      chip: 'Premium'
    ),
    EidProduct(
      name: 'Attar Gift Set',
      image: 'attar-1',
      qty: '3 x 10ml',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: 'Alcohol-free'
    )
  ];

  static const List<EidProduct> gifts = [
    EidProduct(
      name: 'Eid Celebration Hamper',
      image: 'hamper-1',
      qty: '1 box',
      price: '₹999',
      mrp: '₹1,999',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    EidProduct(
      name: 'Silver Coin (1g)',
      image: 'coin-1',
      qty: '1 pc',
      price: '₹899',
      mrp: '₹1,299',
      offer: '₹400 OFF',
      chip: '99.9% pure'
    )
  ];

  
  static const List<EidProduct> sweets = [
    EidProduct(
      name: 'Baklava Assortment',
      image: 'baklava-1',
      qty: '1 box',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: '12 pcs'
    ),
    EidProduct(
      name: 'Maamoul Cookies',
      image: 'maamoul-1',
      qty: '500g',
      price: '₹349',
      mrp: '₹699',
      offer: '50% OFF',
      chip: 'Date filled'
    )
  ];
  static const List<EidProduct> prayer = [
    EidProduct(
      name: 'Tasbeeh Prayer Beads',
      image: 'tasbeeh-1',
      qty: '1 pc',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Sandalwood',
      rating: 4,
      reviews: '1,234'
    ),
    EidProduct(
      name: 'Quran Stand (Rehal)',
      image: 'rehal-1',
      qty: '1 pc',
      price: '₹349',
      mrp: '₹699',
      offer: '50% OFF',
      chip: 'Foldable',
      rating: 4,
      reviews: '892'
    )
  ];

  static const List<EidArchItem> festiveShopping = [
    EidArchItem('apparel-1', 'Eid Apparel', 'Kurtas & suits'),
    EidArchItem('sweets-1', 'Festive Sweets', 'Sheer khurma & more'),
    EidArchItem('gifts-1', 'Eidi & Gifts', 'Envelopes & hampers'),
    EidArchItem('decor-1', 'Home Decor', 'Lanterns & lights')
  ];

  static const List<EidArchItem> vibrantDecor = [
    EidArchItem('prayer-1', 'Prayer Essentials', 'Mats & tasbeeh'),
    EidArchItem('lantern-1', 'Moon Lanterns', 'LED & traditional'),
    EidArchItem('dates-1', 'Premium Dates', 'Ajwa & Medjool')
  ];

  static const List<EidArchItem> eidGifting = [
    EidArchItem('hamper-1', 'Celebration Hampers', 'Curated boxes'),
    EidArchItem('coin-1', 'Silver Coins', 'Eidi tradition'),
    EidArchItem('attar-1', 'Attar Sets', 'Alcohol-free')
  ];

  static const List<EidGiftChip> giftChips = [
    EidGiftChip('apparel-1', 'Apparel'),
    EidGiftChip('sweets-1', 'Sweets'),
    EidGiftChip('gifts-1', 'Eidi Envelopes'),
    EidGiftChip('hamper-1', 'Hampers'),
    EidGiftChip('prayer-1', 'Prayer Items')
  ];

  static const List<EidDiamond> colorsAndDiamonds = [
    EidDiamond('dates-1', 'Premium Dates'),
    EidDiamond('lantern-1', 'Moon Lantern'),
    EidDiamond('prayer-1', 'Prayer Mat'),
    EidDiamond('coin-1', 'Silver Coin')
  ];

  static const List<EidCalendarItem> calendar = [
    EidCalendarItem('moon-1', '1', 'APR', 'Eid al-Fitr'),
    EidCalendarItem('prayer-1', '2', 'APR', 'Eid Prayer'),
    EidCalendarItem('dates-1', '3', 'APR', 'Family Visit')
  ];

  static const List<EidBrand> brands = [
    EidBrand('apparel-1', 'EidWear', 'Fashion'),
    EidBrand('sweets-1', 'SweetDelight', 'Sweets'),
    EidBrand('gifts-1', 'GiftHub', 'Gifting')
  ];

  static const List<EidTile> festiveHome = [
    EidTile('apparel-1', 'Apparel'),
    EidTile('sweets-1', 'Sweets'),
    EidTile('gifts-1', 'Gifting'),
    EidTile('decor-1', 'Decor')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<EidProduct>> allRails = [
    festiveVibes, entrance, gifts, sweets, prayer
  ];

  static int matchCount(String query) {
    if (query.isEmpty) return -1;
    final needle = query.toLowerCase();
    var total = 0;
    for (final rail in allRails) {
      for (final product in rail) {
        if (product.matches(needle)) total++;
      }
    }
    return total;
  }
}
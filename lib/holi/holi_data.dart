import 'holi_config.dart';

/// Immutable content models for the Holi storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class HoliProduct {
  const HoliProduct({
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

  String get asset => '$kHoliAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class HoliArchItem {
  const HoliArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kHoliAssetRoot/$image.jpg';
}

/// A small square category tile.
class HoliTile {
  const HoliTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kHoliAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class HoliDiamond {
  const HoliDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kHoliAssetRoot/$image.jpg';
}

class HoliCalendarItem {
  const HoliCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kHoliAssetRoot/$image.jpg';
}

class HoliBrand {
  const HoliBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kHoliAssetRoot/$image.jpg';
}

/// Holi-specific gift chip.
class HoliGiftChip {
  const HoliGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kHoliAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum HoliTabIcon { all, colors, pichkaris, sweets, gifting, music }

class HoliTab {
  const HoliTab(this.label, this.icon);

  final String label;
  final HoliTabIcon icon;
}

class HoliCatalog {
  const HoliCatalog._();

  static const List<HoliTab> tabs = [
    HoliTab('All', HoliTabIcon.all),
    HoliTab('Colors', HoliTabIcon.colors),
    HoliTab('Pichkaris', HoliTabIcon.pichkaris),
    HoliTab('Sweets', HoliTabIcon.sweets),
    HoliTab('Gifting', HoliTabIcon.gifting),
    HoliTab('Music', HoliTabIcon.music)
  ];

  /// Hero arch tiles, in reading order.
  static const List<HoliTile> heroTiles = [
    HoliTile('pichkari-1', 'Pichkari Premium'),
    HoliTile('colors-1', 'Color Pack'),
    HoliTile('sweets-1', 'Gujiya Box'),
    HoliTile('gift-1', 'Gift Pack'),
    HoliTile('music-1', 'Party Music'),
    HoliTile('rangoli-1', 'Rangoli')
  ];

  /// Festive vibe products.
  static const List<HoliProduct> festiveVibes = [
    HoliProduct(
      name: 'Organic Holi Color Pack',
      image: 'colors-1',
      qty: '5 colors',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      highlight: true,
      chip: 'Skin-safe'
    ),
    HoliProduct(
      name: 'Premium Pichkari Set',
      image: 'pichkari-1',
      qty: '1 set',
      price: '₹349',
      mrp: '₹699',
      offer: '₹350 OFF',
      chip: '3 pcs'
    ),
    HoliProduct(
      name: 'Gujiya Gift Box',
      image: 'sweets-1',
      qty: '1 box',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: '8 pcs'
    ),
    HoliProduct(
      name: 'Water Balloon Pack',
      image: 'balloon-1',
      qty: '100 pcs',
      price: '₹199',
      mrp: '₹399',
      offer: '₹200 OFF',
      chip: 'Quick fill'
    ),
    HoliProduct(
      name: 'Bluetooth Party Speaker',
      image: 'speaker-1',
      qty: '1 pc',
      price: '₹1,499',
      mrp: '₹2,999',
      offer: '50% OFF',
      chip: '12 hrs'
    )
  ];

  static const List<HoliProduct> entrance = [
    HoliProduct(
      name: 'Herbal Gulal Set',
      image: 'colors-2',
      qty: '4 colors',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Natural'
    ),
    HoliProduct(
      name: 'Kids Pichkari Pack',
      image: 'pichkari-2',
      qty: '2 pcs',
      price: '₹149',
      mrp: '₹299',
      offer: '₹150 OFF',
      chip: 'Safe'
    )
  ];

  static const List<HoliProduct> gifts = [
    HoliProduct(
      name: 'Holi Celebration Hamper',
      image: 'gift-1',
      qty: '1 hamper',
      price: '₹599',
      mrp: '₹1,199',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    HoliProduct(
      name: 'Color + Pichkari Combo',
      image: 'gift-2',
      qty: '1 combo',
      price: '₹399',
      mrp: '₹799',
      offer: '₹400 OFF',
      chip: 'Complete kit'
    )
  ];

  
  static const List<HoliProduct> sweets = [
    HoliProduct(
      name: 'Premium Gujiya Box',
      image: 'gujiya-1',
      qty: '1 box',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: '12 pcs'
    ),
    HoliProduct(
      name: 'Thandai Mix Pack',
      image: 'thandai-1',
      qty: '4 sachets',
      price: '₹149',
      mrp: '₹299',
      offer: '50% OFF',
      chip: 'Instant'
    ),
    HoliProduct(
      name: 'Chocolate Color Balls',
      image: 'chocolate-1',
      qty: '1 jar',
      price: '₹199',
      mrp: '₹399',
      offer: '₹200 OFF',
      chip: 'Kids special'
    )
  ];
  static const List<HoliProduct> music = [
    HoliProduct(
      name: 'Holi Hits Playlist CD',
      image: 'music-1',
      qty: '1 cd',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: '25 songs',
      rating: 4,
      reviews: '1,234'
    ),
    HoliProduct(
      name: 'Portable Karaoke Mic',
      image: 'mic-1',
      qty: '1 pc',
      price: '₹799',
      mrp: '₹1,599',
      offer: '50% OFF',
      chip: 'Wireless',
      rating: 4,
      reviews: '892'
    )
  ];

  static const List<HoliArchItem> festiveShopping = [
    HoliArchItem('colors-1', 'Colors & Gulal', 'Skin-safe powders'),
    HoliArchItem('pichkari-1', 'Pichkaris', 'Water blasters'),
    HoliArchItem('sweets-1', 'Sweets', 'Gujiya & more'),
    HoliArchItem('gift-1', 'Gifting', 'Hampers & combos')
  ];

  static const List<HoliArchItem> vibrantDecor = [
    HoliArchItem('rangoli-1', 'Rangoli Stencils', 'Quick designs'),
    HoliArchItem('balloon-1', 'Water Balloons', '100-pack refills'),
    HoliArchItem('speaker-1', 'Party Audio', 'Speakers & mics')
  ];

  static const List<HoliArchItem> holiGifting = [
    HoliArchItem('gift-1', 'Festive Hampers', 'Ready to gift'),
    HoliArchItem('colors-2', 'Color Sets', 'Organic & safe'),
    HoliArchItem('sweets-2', 'Sweet Boxes', 'Gujiya & thandai')
  ];

  static const List<HoliGiftChip> giftChips = [
    HoliGiftChip('colors-1', 'Colors'),
    HoliGiftChip('pichkari-1', 'Pichkaris'),
    HoliGiftChip('sweets-1', 'Sweets'),
    HoliGiftChip('gift-1', 'Hampers'),
    HoliGiftChip('music-1', 'Audio')
  ];

  static const List<HoliDiamond> colorsAndDiamonds = [
    HoliDiamond('colors-1', 'Premium Colors'),
    HoliDiamond('pichkari-1', 'Pichkari Pair'),
    HoliDiamond('gift-1', 'Gift Pack'),
    HoliDiamond('rangoli-1', 'Rangoli Kit')
  ];

  static const List<HoliCalendarItem> calendar = [
    HoliCalendarItem('colors-1', '25', 'MAR', 'Holika Dahan'),
    HoliCalendarItem('pichkari-1', '26', 'MAR', 'Main Holi'),
    HoliCalendarItem('rangoli-1', '27', 'MAR', 'Rangoli')
  ];

  static const List<HoliBrand> brands = [
    HoliBrand('colors-1', 'ColorVilla', 'Organic'),
    HoliBrand('pichkari-1', 'SplashPro', 'Water'),
    HoliBrand('sweets-1', 'SweetCraft', 'Traditional')
  ];

  static const List<HoliTile> festiveHome = [
    HoliTile('colors-1', 'Colors'),
    HoliTile('pichkari-1', 'Pichkaris'),
    HoliTile('sweets-1', 'Sweets'),
    HoliTile('gift-1', 'Gifting')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<HoliProduct>> allRails = [
    festiveVibes, entrance, gifts, sweets, music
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
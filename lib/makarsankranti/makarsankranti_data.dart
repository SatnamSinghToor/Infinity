import 'makarsankranti_config.dart';

/// Immutable content models for the MakarSankranti storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class MakarSankrantiProduct {
  const MakarSankrantiProduct({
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

  String get asset => '$kMakarSankrantiAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class MakarSankrantiArchItem {
  const MakarSankrantiArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kMakarSankrantiAssetRoot/$image.jpg';
}

/// A small square category tile.
class MakarSankrantiTile {
  const MakarSankrantiTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kMakarSankrantiAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class MakarSankrantiDiamond {
  const MakarSankrantiDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kMakarSankrantiAssetRoot/$image.jpg';
}

class MakarSankrantiCalendarItem {
  const MakarSankrantiCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kMakarSankrantiAssetRoot/$image.jpg';
}

class MakarSankrantiBrand {
  const MakarSankrantiBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kMakarSankrantiAssetRoot/$image.jpg';
}

/// MakarSankranti-specific gift chip.
class MakarSankrantiGiftChip {
  const MakarSankrantiGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kMakarSankrantiAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum MakarSankrantiTabIcon { all, colors, pichkaris, sweets, gifting, music }

class MakarSankrantiTab {
  const MakarSankrantiTab(this.label, this.icon);

  final String label;
  final MakarSankrantiTabIcon icon;
}

class MakarSankrantiCatalog {
  const MakarSankrantiCatalog._();

  static const List<MakarSankrantiTab> tabs = [
    MakarSankrantiTab('All', MakarSankrantiTabIcon.all),
    MakarSankrantiTab('Kites', MakarSankrantiTabIcon.colors),
    MakarSankrantiTab('Harvest', MakarSankrantiTabIcon.pichkaris),
    MakarSankrantiTab('Sweets', MakarSankrantiTabIcon.sweets),
    MakarSankrantiTab('Gifting', MakarSankrantiTabIcon.gifting),
    MakarSankrantiTab('Folk', MakarSankrantiTabIcon.music)
  ];

  /// Hero arch tiles, in reading order.
  static const List<MakarSankrantiTile> heroTiles = [
    MakarSankrantiTile('kite-1', 'Fighter Kite'),
    MakarSankrantiTile('manja-1', 'Manja String'),
    MakarSankrantiTile('tilgul-1', 'Til Gul Box'),
    MakarSankrantiTile('sweets-1', 'Sweet Box'),
    MakarSankrantiTile('gift-1', 'Gift Pack'),
    MakarSankrantiTile('rangoli-1', 'Rangoli')
  ];

  /// Festive vibe products.
  static const List<MakarSankrantiProduct> festiveVibes = [
    MakarSankrantiProduct(
      name: 'Premium Fighter Kite Pack',
      image: 'kite-1',
      qty: '10 pcs',
      price: '₹399',
      mrp: '₹799',
      offer: '50% OFF',
      chip: 'Paper',
      highlight: true
    ),
    MakarSankrantiProduct(
      name: 'Glass Manja Spool',
      image: 'manja-1',
      qty: '1 spool',
      price: '₹149',
      mrp: '₹299',
      offer: '₹150 OFF',
      chip: '100 m'
    ),
    MakarSankrantiProduct(
      name: 'Til Gul Laddoo Box',
      image: 'tilgul-1',
      qty: '1 box',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: '12 pcs'
    ),
    MakarSankrantiProduct(
      name: 'Sesame Gud Chikki',
      image: 'sweets-1',
      qty: '200 g',
      price: '₹149',
      mrp: '₹299',
      offer: '50% OFF',
      chip: 'Fresh'
    ),
    MakarSankrantiProduct(
      name: 'Fresh Sugarcane Bundle',
      image: 'sugarcane-1',
      qty: '1 bundle',
      price: '₹99',
      mrp: '₹179',
      offer: '₹80 OFF',
      chip: 'Farm fresh'
    )
  ];

  static const List<MakarSankrantiProduct> entrance = [
    MakarSankrantiProduct(
      name: 'Kids Kite Starter Pack',
      image: 'kite-2',
      qty: '5 pcs',
      price: '₹149',
      mrp: '₹299',
      offer: '₹150 OFF',
      chip: 'Easy to fly'
    ),
    MakarSankrantiProduct(
      name: 'Rangoli Stencil Set',
      image: 'rangoli-1',
      qty: '6 pcs',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Quick'
    )
  ];

  static const List<MakarSankrantiProduct> gifts = [
    MakarSankrantiProduct(
      name: 'Sankranti Celebration Hamper',
      image: 'gift-1',
      qty: '1 hamper',
      price: '₹699',
      mrp: '₹1,399',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    MakarSankrantiProduct(
      name: 'Til Gul Gift Box',
      image: 'gift-2',
      qty: '1 box',
      price: '₹349',
      mrp: '₹699',
      offer: '₹350 OFF',
      chip: 'Ready to gift'
    )
  ];

  static const List<MakarSankrantiProduct> sweets = [
    MakarSankrantiProduct(
      name: 'Peanut Chikki Pack',
      image: 'chikki-1',
      qty: '10 bars',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: '10 bars'
    ),
    MakarSankrantiProduct(
      name: 'Harvest Khichdi Mix',
      image: 'khichdi-1',
      qty: '500 g',
      price: '₹249',
      mrp: '₹449',
      offer: '₹200 OFF',
      chip: 'Ready mix'
    ),
    MakarSankrantiProduct(
      name: 'Til Gul Laddoo Jar',
      image: 'tilgul-1',
      qty: '1 jar',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: '15 pcs'
    )
  ];

  static const List<MakarSankrantiProduct> music = [
    MakarSankrantiProduct(
      name: 'Folk Dhol Beats',
      image: 'dhol-1',
      qty: '1 pc',
      price: '₹899',
      mrp: '₹1,799',
      offer: '50% OFF',
      chip: 'Bluetooth',
      rating: 4,
      reviews: '1,120'
    ),
    MakarSankrantiProduct(
      name: 'Sankranti Folk Hits',
      image: 'music-1',
      qty: '1 cd',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: '20 songs',
      rating: 4,
      reviews: '842'
    )
  ];

  static const List<MakarSankrantiArchItem> festiveShopping = [
    MakarSankrantiArchItem('kite-1', 'Kites', 'Flyers & fighters'),
    MakarSankrantiArchItem('sugarcane-1', 'Harvest', 'Farm fresh'),
    MakarSankrantiArchItem('tilgul-1', 'Til & Gul', 'Sesame sweets'),
    MakarSankrantiArchItem('gift-1', 'Gifting', 'Hampers & boxes')
  ];

  static const List<MakarSankrantiArchItem> vibrantDecor = [
    MakarSankrantiArchItem('rangoli-1', 'Rangoli', 'Quick designs'),
    MakarSankrantiArchItem('lantern-1', 'Lanterns', 'Paper & glass'),
    MakarSankrantiArchItem('blanket-1', 'Winter Wear', 'Quilts & shawls')
  ];

  static const List<MakarSankrantiArchItem> makarsankrantiGifting = [
    MakarSankrantiArchItem('gift-1', 'Festive Hampers', 'Ready to gift'),
    MakarSankrantiArchItem('sweets-1', 'Sweet Boxes', 'Til & chikki'),
    MakarSankrantiArchItem('chikki-1', 'Chikki Packs', 'Peanut & sesame')
  ];

  static const List<MakarSankrantiGiftChip> giftChips = [
    MakarSankrantiGiftChip('kite-1', 'Kites'),
    MakarSankrantiGiftChip('tilgul-1', 'Til Gul'),
    MakarSankrantiGiftChip('sweets-1', 'Sweets'),
    MakarSankrantiGiftChip('gift-1', 'Hampers'),
    MakarSankrantiGiftChip('dhol-1', 'Folk')
  ];

  static const List<MakarSankrantiDiamond> colorsAndDiamonds = [
    MakarSankrantiDiamond('kite-1', 'Fighter Kite'),
    MakarSankrantiDiamond('manja-1', 'Manja Roll'),
    MakarSankrantiDiamond('gift-1', 'Gift Pack'),
    MakarSankrantiDiamond('rangoli-1', 'Rangoli Kit')
  ];

  static const List<MakarSankrantiCalendarItem> calendar = [
    MakarSankrantiCalendarItem('rangoli-1', '14', 'JAN', 'Makar Sankranti'),
    MakarSankrantiCalendarItem('kite-1', '15', 'JAN', 'Kite Festival'),
    MakarSankrantiCalendarItem('tilgul-1', '16', 'JAN', 'Til Gul')
  ];

  static const List<MakarSankrantiBrand> brands = [
    MakarSankrantiBrand('kite-1', 'SkyLine', 'Kites'),
    MakarSankrantiBrand('manja-1', 'SharpGrip', 'Manja'),
    MakarSankrantiBrand('sweets-1', 'SweetCraft', 'Traditional')
  ];

  static const List<MakarSankrantiTile> festiveHome = [
    MakarSankrantiTile('kite-1', 'Kites'),
    MakarSankrantiTile('tilgul-1', 'Til Gul'),
    MakarSankrantiTile('sweets-1', 'Sweets'),
    MakarSankrantiTile('gift-1', 'Gifting')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<MakarSankrantiProduct>> allRails = [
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
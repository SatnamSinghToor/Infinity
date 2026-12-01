import 'baisakhi_config.dart';

/// Immutable content models for the Baisakhi storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class BaisakhiProduct {
  const BaisakhiProduct({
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

  String get asset => '$kBaisakhiAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class BaisakhiArchItem {
  const BaisakhiArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kBaisakhiAssetRoot/$image.jpg';
}

/// A small square category tile.
class BaisakhiTile {
  const BaisakhiTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kBaisakhiAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class BaisakhiDiamond {
  const BaisakhiDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kBaisakhiAssetRoot/$image.jpg';
}

class BaisakhiCalendarItem {
  const BaisakhiCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kBaisakhiAssetRoot/$image.jpg';
}

class BaisakhiBrand {
  const BaisakhiBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kBaisakhiAssetRoot/$image.jpg';
}

/// Baisakhi-specific gift chip.
class BaisakhiGiftChip {
  const BaisakhiGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kBaisakhiAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum BaisakhiTabIcon { all, colors, pichkaris, sweets, gifting, music }

class BaisakhiTab {
  const BaisakhiTab(this.label, this.icon);

  final String label;
  final BaisakhiTabIcon icon;
}

class BaisakhiCatalog {
  const BaisakhiCatalog._();

  static const List<BaisakhiTab> tabs = [
    BaisakhiTab('All', BaisakhiTabIcon.all),
    BaisakhiTab('Turbans', BaisakhiTabIcon.colors),
    BaisakhiTab('Attire', BaisakhiTabIcon.pichkaris),
    BaisakhiTab('Sweets', BaisakhiTabIcon.sweets),
    BaisakhiTab('Gifting', BaisakhiTabIcon.gifting),
    BaisakhiTab('Music', BaisakhiTabIcon.music)
  ];

  /// Hero arch tiles, in reading order.
  static const List<BaisakhiTile> heroTiles = [
    BaisakhiTile('turban-1', 'Turban Set'),
    BaisakhiTile('attire-1', 'Kurta Set'),
    BaisakhiTile('dhol-1', 'Punjabi Dhol'),
    BaisakhiTile('sweets-1', 'Mithai Box'),
    BaisakhiTile('gift-1', 'Gift Pack'),
    BaisakhiTile('mustard-1', 'Mustard Decor')
  ];

  /// Festive vibe products.
  static const List<BaisakhiProduct> festiveVibes = [
    BaisakhiProduct(
      name: 'Premium Turban Set',
      image: 'turban-1',
      qty: '1 set',
      price: '₹799',
      mrp: '₹1,599',
      offer: '50% OFF',
      chip: '4 colours',
      highlight: true
    ),
    BaisakhiProduct(
      name: 'Baisakhi Kurta Set',
      image: 'attire-1',
      qty: '1 set',
      price: '₹1,099',
      mrp: '₹2,199',
      offer: '50% OFF',
      chip: 'Cotton'
    ),
    BaisakhiProduct(
      name: 'Punjabi Dhol',
      image: 'dhol-1',
      qty: '1 pc',
      price: '₹1,499',
      mrp: '₹2,999',
      offer: '50% OFF',
      chip: 'Handmade'
    ),
    BaisakhiProduct(
      name: 'Harvest Wheat Bundle',
      image: 'wheat-1',
      qty: '1 bundle',
      price: '₹199',
      mrp: '₹349',
      offer: '₹150 OFF',
      chip: 'Farm fresh'
    ),
    BaisakhiProduct(
      name: 'Festive Mithai Box',
      image: 'sweets-1',
      qty: '1 box',
      price: '₹349',
      mrp: '₹699',
      offer: '50% OFF',
      chip: '16 pcs'
    )
  ];

  static const List<BaisakhiProduct> entrance = [
    BaisakhiProduct(
      name: 'Paranda Hair Set',
      image: 'paranda-1',
      qty: '2 pcs',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Silk'
    ),
    BaisakhiProduct(
      name: 'Mustard Field Decor',
      image: 'mustard-1',
      qty: '1 set',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: 'Photo ready'
    )
  ];

  static const List<BaisakhiProduct> gifts = [
    BaisakhiProduct(
      name: 'Baisakhi Celebration Hamper',
      image: 'gift-1',
      qty: '1 hamper',
      price: '₹749',
      mrp: '₹1,499',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    BaisakhiProduct(
      name: 'Harvest Gift Box',
      image: 'gift-2',
      qty: '1 box',
      price: '₹449',
      mrp: '₹899',
      offer: '₹450 OFF',
      chip: 'Ready to gift'
    )
  ];

  static const List<BaisakhiProduct> sweets = [
    BaisakhiProduct(
      name: 'Fresh Jalebi Pack',
      image: 'jalebi-1',
      qty: '500 g',
      price: '₹199',
      mrp: '₹349',
      offer: '₹150 OFF',
      chip: 'Hot'
    ),
    BaisakhiProduct(
      name: 'Chole Bhature Kit',
      image: 'chole-1',
      qty: '1 kit',
      price: '₹299',
      mrp: '₹549',
      offer: '₹250 OFF',
      chip: 'Serves 4'
    ),
    BaisakhiProduct(
      name: 'Mango Lassi Pack',
      image: 'lassi-1',
      qty: '6 cups',
      price: '₹249',
      mrp: '₹449',
      offer: '50% OFF',
      chip: 'Chilled'
    )
  ];

  static const List<BaisakhiProduct> music = [
    BaisakhiProduct(
      name: 'Bhangra Beat Speaker',
      image: 'bhangra-1',
      qty: '1 pc',
      price: '₹1,899',
      mrp: '₹3,799',
      offer: '50% OFF',
      chip: '12 hrs',
      rating: 4,
      reviews: '1,452'
    ),
    BaisakhiProduct(
      name: 'Baisakhi Folk Hits',
      image: 'music-1',
      qty: '1 cd',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: '22 songs',
      rating: 4,
      reviews: '908'
    )
  ];

  static const List<BaisakhiArchItem> festiveShopping = [
    BaisakhiArchItem('turban-1', 'Turbans', 'Tied & ready'),
    BaisakhiArchItem('attire-1', 'Attire', 'Kurtas & suits'),
    BaisakhiArchItem('dhol-1', 'Dhol', 'Percussion'),
    BaisakhiArchItem('gift-1', 'Gifting', 'Hampers & boxes')
  ];

  static const List<BaisakhiArchItem> vibrantDecor = [
    BaisakhiArchItem('decor-1', 'Torans', 'Door hangings'),
    BaisakhiArchItem('mustard-1', 'Field Decor', 'Photo props'),
    BaisakhiArchItem('kite-1', 'Kites', 'Spring flyers')
  ];

  static const List<BaisakhiArchItem> baisakhiGifting = [
    BaisakhiArchItem('gift-1', 'Festive Hampers', 'Ready to gift'),
    BaisakhiArchItem('sweets-1', 'Sweet Boxes', 'Jalebi & more'),
    BaisakhiArchItem('attire-1', 'Traditional Wear', 'Kurta & suit')
  ];

  static const List<BaisakhiGiftChip> giftChips = [
    BaisakhiGiftChip('turban-1', 'Turbans'),
    BaisakhiGiftChip('sweets-1', 'Sweets'),
    BaisakhiGiftChip('dhol-1', 'Dhol'),
    BaisakhiGiftChip('gift-1', 'Hampers'),
    BaisakhiGiftChip('bhangra-1', 'Music')
  ];

  static const List<BaisakhiDiamond> colorsAndDiamonds = [
    BaisakhiDiamond('turban-1', 'Turban'),
    BaisakhiDiamond('attire-1', 'Kurta Set'),
    BaisakhiDiamond('gift-1', 'Gift Pack'),
    BaisakhiDiamond('paranda-1', 'Paranda')
  ];

  static const List<BaisakhiCalendarItem> calendar = [
    BaisakhiCalendarItem('wheat-1', '13', 'APR', 'Baisakhi'),
    BaisakhiCalendarItem('dhol-1', '14', 'APR', 'Bhangra Night'),
    BaisakhiCalendarItem('mustard-1', '15', 'APR', 'Harvest Fair')
  ];

  static const List<BaisakhiBrand> brands = [
    BaisakhiBrand('turban-1', 'PunjabTurban', 'Textiles'),
    BaisakhiBrand('dhol-1', 'DholWala', 'Percussion'),
    BaisakhiBrand('sweets-1', 'SweetCraft', 'Traditional')
  ];

  static const List<BaisakhiTile> festiveHome = [
    BaisakhiTile('turban-1', 'Turbans'),
    BaisakhiTile('attire-1', 'Attire'),
    BaisakhiTile('sweets-1', 'Sweets'),
    BaisakhiTile('gift-1', 'Gifting')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<BaisakhiProduct>> allRails = [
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
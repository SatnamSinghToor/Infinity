import 'ganesh_config.dart';

/// Immutable content models for the Ganesh Chaturthi storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class GaneshProduct {
  const GaneshProduct({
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

  String get asset => '$kGaneshAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class GaneshArchItem {
  const GaneshArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kGaneshAssetRoot/$image.jpg';
}

/// A small square category tile.
class GaneshTile {
  const GaneshTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kGaneshAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class GaneshDiamond {
  const GaneshDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kGaneshAssetRoot/$image.jpg';
}

class GaneshCalendarItem {
  const GaneshCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kGaneshAssetRoot/$image.jpg';
}

class GaneshBrand {
  const GaneshBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kGaneshAssetRoot/$image.jpg';
}

/// Ganesh Chaturthi-specific gift chip.
class GaneshGiftChip {
  const GaneshGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kGaneshAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum GaneshTabIcon { all, idols, decor, prasad, pujaitems, gifting }

class GaneshTab {
  const GaneshTab(this.label, this.icon);

  final String label;
  final GaneshTabIcon icon;
}

class GaneshCatalog {
  const GaneshCatalog._();

  static const List<GaneshTab> tabs = [
    GaneshTab('All', GaneshTabIcon.all),
    GaneshTab('Idols', GaneshTabIcon.idols),
    GaneshTab('Decor', GaneshTabIcon.decor),
    GaneshTab('Prasad', GaneshTabIcon.prasad),
    GaneshTab('Puja Items', GaneshTabIcon.pujaitems),
    GaneshTab('Gifting', GaneshTabIcon.gifting)
  ];

  /// Hero arch tiles, in reading order.
  static const List<GaneshTile> heroTiles = [
    GaneshTile('idol-1', 'Eco Idol'),
    GaneshTile('decor-1', 'Mandap Decor'),
    GaneshTile('prasad-1', 'Modak Box'),
    GaneshTile('puja-1', 'Puja Thali'),
    GaneshTile('gifts-1', 'Gift Box'),
    GaneshTile('sthapana-1', 'Sthapana Kit')
  ];

  /// Festive vibe products.
  static const List<GaneshProduct> festiveVibes = [
    GaneshProduct(
      name: 'Eco-Friendly Ganesha Idol',
      image: 'idol-1',
      qty: '1 pc',
      price: '₹599',
      mrp: '₹1,199',
      offer: '50% OFF',
      highlight: true,
      chip: 'Clay & seeds'
    ),
    GaneshProduct(
      name: 'Mandap Decoration Kit',
      image: 'decor-1',
      qty: '1 set',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: 'Complete kit'
    ),
    GaneshProduct(
      name: 'Premium Modak Box (21 pcs)',
      image: 'prasad-1',
      qty: '1 box',
      price: '₹399',
      mrp: '₹799',
      offer: '50% OFF',
      chip: 'Steamed fresh'
    ),
    GaneshProduct(
      name: 'Silver Puja Thali Set',
      image: 'puja-1',
      qty: '1 set',
      price: '₹699',
      mrp: '₹1,399',
      offer: '50% OFF',
      chip: '5 pieces'
    ),
    GaneshProduct(
      name: 'Sthapana Samagri Kit',
      image: 'sthapana-1',
      qty: '1 kit',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: 'All items'
    )
  ];

  static const List<GaneshProduct> entrance = [
    GaneshProduct(
      name: 'Flower Garland Set',
      image: 'garland-1',
      qty: '3 pcs',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Fresh marigold'
    ),
    GaneshProduct(
      name: 'Incense & Diya Pack',
      image: 'incense-1',
      qty: '1 set',
      price: '₹149',
      mrp: '₹299',
      offer: '50% OFF',
      chip: 'Sandalwood'
    )
  ];

  static const List<GaneshProduct> gifts = [
    GaneshProduct(
      name: 'Ganesha Gift Hamper',
      image: 'hamper-1',
      qty: '1 box',
      price: '₹799',
      mrp: '₹1,599',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    GaneshProduct(
      name: 'Silver Ganesha Coin',
      image: 'coin-1',
      qty: '1 pc',
      price: '₹599',
      mrp: '₹999',
      offer: '40% OFF',
      chip: '1g, 99.9%'
    )
  ];

  
  static const List<GaneshProduct> prasad = [
    GaneshProduct(
      name: 'Ukadiche Modak Pack',
      image: 'modak-1',
      qty: '12 pcs',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: 'Steamed'
    ),
    GaneshProduct(
      name: 'Puran Poli Pack',
      image: 'puran-1',
      qty: '4 pcs',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: 'Traditional'
    )
  ];
  static const List<GaneshProduct> puja = [
    GaneshProduct(
      name: 'Copper Kalash Set',
      image: 'kalash-1',
      qty: '1 set',
      price: '₹349',
      mrp: '₹699',
      offer: '50% OFF',
      chip: '3 pcs',
      rating: 4,
      reviews: '1,234'
    ),
    GaneshProduct(
      name: 'Chunri & Durva Pack',
      image: 'chunri-1',
      qty: '1 set',
      price: '₹99',
      mrp: '₹199',
      offer: '50% OFF',
      chip: 'Red & green',
      rating: 4,
      reviews: '892'
    )
  ];

  static const List<GaneshArchItem> festiveShopping = [
    GaneshArchItem('idol-1', 'Ganesha Idols', 'Eco-friendly clay'),
    GaneshArchItem('decor-1', 'Mandap Decor', 'Complete kits'),
    GaneshArchItem('prasad-1', 'Modak & Prasad', 'Fresh daily'),
    GaneshArchItem('puja-1', 'Puja Essentials', 'Thali & samagri')
  ];

  static const List<GaneshArchItem> vibrantDecor = [
    GaneshArchItem('garland-1', 'Flower Garlands', 'Marigold & rose'),
    GaneshArchItem('lights-1', 'Decorative Lights', 'LED strings'),
    GaneshArchItem('rangoli-1', 'Rangoli Stencils', 'Ganesha designs')
  ];

  static const List<GaneshArchItem> ganeshGifting = [
    GaneshArchItem('hamper-1', 'Festival Hampers', 'Idol + prasad'),
    GaneshArchItem('coin-1', 'Silver Coins', 'Blessed tokens'),
    GaneshArchItem('idol-2', 'Mini Idols', 'Desk & car')
  ];

  static const List<GaneshGiftChip> giftChips = [
    GaneshGiftChip('idol-1', 'Idols'),
    GaneshGiftChip('prasad-1', 'Modak'),
    GaneshGiftChip('puja-1', 'Puja Items'),
    GaneshGiftChip('hamper-1', 'Hampers'),
    GaneshGiftChip('decor-1', 'Decor')
  ];

  static const List<GaneshDiamond> colorsAndDiamonds = [
    GaneshDiamond('idol-1', 'Eco Idol'),
    GaneshDiamond('modak-1', 'Modak Box'),
    GaneshDiamond('puja-1', 'Puja Thali'),
    GaneshDiamond('garland-1', 'Garland')
  ];

  static const List<GaneshCalendarItem> calendar = [
    GaneshCalendarItem('idol-1', '1', 'SEP', 'Chaturthi Start'),
    GaneshCalendarItem('sthapana-1', '2', 'SEP', 'Sthapana'),
    GaneshCalendarItem('idol-2', '10', 'SEP', 'Visarjan')
  ];

  static const List<GaneshBrand> brands = [
    GaneshBrand('idol-1', 'EcoGanesh', 'Eco Idols'),
    GaneshBrand('prasad-1', 'ModakMakers', 'Prasad'),
    GaneshBrand('decor-1', 'MandapArt', 'Decor')
  ];

  static const List<GaneshTile> festiveHome = [
    GaneshTile('idol-1', 'Idols'),
    GaneshTile('decor-1', 'Decor'),
    GaneshTile('prasad-1', 'Prasad'),
    GaneshTile('puja-1', 'Puja Items')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<GaneshProduct>> allRails = [
    festiveVibes, entrance, gifts, prasad, puja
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
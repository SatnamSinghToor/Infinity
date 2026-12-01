import 'christmas_config.dart';

class ChristmasProduct {
  const ChristmasProduct({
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

  String get asset => '$kChristmasAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class ChristmasArchItem {
  const ChristmasArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kChristmasAssetRoot/$image.jpg';
}

/// A small square category tile.
class ChristmasTile {
  const ChristmasTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kChristmasAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class ChristmasDiamond {
  const ChristmasDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kChristmasAssetRoot/$image.jpg';
}

class ChristmasCalendarItem {
  const ChristmasCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kChristmasAssetRoot/$image.jpg';
}

class ChristmasBrand {
  const ChristmasBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kChristmasAssetRoot/$image.jpg';
}

/// Christmas-specific gift chip.
class ChristmasGiftChip {
  const ChristmasGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kChristmasAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum ChristmasTabIcon { all, decor, gifts, sweets, apparel, tree }

class ChristmasTab {
  const ChristmasTab(this.label, this.icon);

  final String label;
  final ChristmasTabIcon icon;
}

class ChristmasCatalog {
  const ChristmasCatalog._();

  static const List<ChristmasTab> tabs = [
    ChristmasTab('All', ChristmasTabIcon.all),
    ChristmasTab('Decor', ChristmasTabIcon.decor),
    ChristmasTab('Gifts', ChristmasTabIcon.gifts),
    ChristmasTab('Sweets', ChristmasTabIcon.sweets),
    ChristmasTab('Apparel', ChristmasTabIcon.apparel),
    ChristmasTab('Tree', ChristmasTabIcon.tree)
  ];

  /// Hero arch tiles, in reading order.
  static const List<ChristmasTile> heroTiles = [
    ChristmasTile('tree-1', 'Christmas Tree'),
    ChristmasTile('decor-1', 'Ornaments'),
    ChristmasTile('gifts-1', 'Gift Boxes'),
    ChristmasTile('sweets-1', 'Plum Cake'),
    ChristmasTile('apparel-1', 'Santa Suit'),
    ChristmasTile('lights-1', 'Fairy Lights')
  ];

  /// Festive vibe products.
  static const List<ChristmasProduct> festiveVibes = [
    ChristmasProduct(
      name: '6ft Christmas Tree',
      image: 'tree-1',
      qty: '1 pc',
      price: '₹2,499',
      mrp: '₹4,999',
      offer: '50% OFF',
      highlight: true,
      chip: 'Pine feel'
    ),
    ChristmasProduct(
      name: 'Ornament Set (50 pcs)',
      image: 'decor-1',
      qty: '1 set',
      price: '₹599',
      mrp: '₹1,199',
      offer: '50% OFF',
      chip: 'Shatterproof'
    ),
    ChristmasProduct(
      name: 'Gift Box Set (12 pcs)',
      image: 'gifts-1',
      qty: '1 set',
      price: '₹399',
      mrp: '₹799',
      offer: '50% OFF',
      chip: 'Assorted sizes'
    ),
    ChristmasProduct(
      name: 'Traditional Plum Cake',
      image: 'sweets-1',
      qty: '500g',
      price: '₹449',
      mrp: '₹899',
      offer: '50% OFF',
      chip: 'Rum soaked'
    ),
    ChristmasProduct(
      name: 'Santa Costume Set',
      image: 'apparel-1',
      qty: '1 set',
      price: '₹699',
      mrp: '₹1,399',
      offer: '50% OFF',
      chip: 'All sizes'
    )
  ];

  static const List<ChristmasProduct> entrance = [
    ChristmasProduct(
      name: 'LED Fairy Lights 10m',
      image: 'lights-1',
      qty: '1 roll',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: '8 modes'
    ),
    ChristmasProduct(
      name: 'Wreath with Lights',
      image: 'wreath-1',
      qty: '1 pc',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: '24 inch'
    )
  ];

  static const List<ChristmasProduct> gifts = [
    ChristmasProduct(
      name: 'Christmas Gift Hamper',
      image: 'hamper-1',
      qty: '1 box',
      price: '₹999',
      mrp: '₹1,999',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    ChristmasProduct(
      name: 'Personalized Stockings',
      image: 'stocking-1',
      qty: '4 pcs',
      price: '₹349',
      mrp: '₹699',
      offer: '50% OFF',
      chip: 'Name tags'
    )
  ];

  
  static const List<ChristmasProduct> sweets = [
    ChristmasProduct(
      name: 'Gingerbread Cookie Kit',
      image: 'gingerbread-1',
      qty: '1 kit',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: 'Decorate yourself'
    ),
    ChristmasProduct(
      name: 'Chocolate Santa Pack',
      image: 'chocolate-1',
      qty: '1 box',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: '6 pcs'
    )
  ];
  static const List<ChristmasProduct> tree = [
    ChristmasProduct(
      name: 'Tree Topper Star',
      image: 'star-1',
      qty: '1 pc',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'LED light',
      rating: 4,
      reviews: '1,234'
    ),
    ChristmasProduct(
      name: 'Tree Skirt Velvet',
      image: 'skirt-1',
      qty: '1 pc',
      price: '₹399',
      mrp: '₹799',
      offer: '50% OFF',
      chip: '48 inch',
      rating: 4,
      reviews: '892'
    )
  ];

  static const List<ChristmasArchItem> festiveShopping = [
    ChristmasArchItem('tree-1', 'Christmas Trees', '4ft to 7ft'),
    ChristmasArchItem('decor-1', 'Ornaments', 'Balls, stars & more'),
    ChristmasArchItem('gifts-1', 'Gift Boxes', 'Wrap-ready sets'),
    ChristmasArchItem('sweets-1', 'Festive Treats', 'Cakes & cookies')
  ];

  static const List<ChristmasArchItem> vibrantDecor = [
    ChristmasArchItem('lights-1', 'Fairy Lights', 'Indoor & outdoor'),
    ChristmasArchItem('wreath-1', 'Door Wreaths', 'Pre-lit options'),
    ChristmasArchItem('snow-1', 'Snow Spray', 'Window art')
  ];

  static const List<ChristmasArchItem> christmasGifting = [
    ChristmasArchItem('hamper-1', 'Gift Hampers', 'Family & friends'),
    ChristmasArchItem('stocking-1', 'Stockings', 'Personalized'),
    ChristmasArchItem('sweets-2', 'Treat Boxes', 'Cookies & chocolates')
  ];

  static const List<ChristmasGiftChip> giftChips = [
    ChristmasGiftChip('decor-1', 'Ornaments'),
    ChristmasGiftChip('gifts-1', 'Gift Boxes'),
    ChristmasGiftChip('sweets-1', 'Treats'),
    ChristmasGiftChip('hamper-1', 'Hampers'),
    ChristmasGiftChip('apparel-1', 'Costumes')
  ];

  static const List<ChristmasDiamond> colorsAndDiamonds = [
    ChristmasDiamond('tree-1', 'Xmas Tree'),
    ChristmasDiamond('star-1', 'Tree Topper'),
    ChristmasDiamond('gifts-1', 'Gift Set'),
    ChristmasDiamond('wreath-1', 'Door Wreath')
  ];

  static const List<ChristmasCalendarItem> calendar = [
    ChristmasCalendarItem('tree-1', '24', 'DEC', 'Christmas Eve'),
    ChristmasCalendarItem('gifts-1', '25', 'DEC', 'Christmas Day'),
    ChristmasCalendarItem('star-1', '31', 'DEC', 'New Year Eve')
  ];

  static const List<ChristmasBrand> brands = [
    ChristmasBrand('tree-1', 'TreeMall', 'Trees'),
    ChristmasBrand('decor-1', 'OrnamentCo', 'Decor'),
    ChristmasBrand('sweets-1', 'BakeHouse', 'Treats')
  ];

  static const List<ChristmasTile> festiveHome = [
    ChristmasTile('tree-1', 'Trees'),
    ChristmasTile('decor-1', 'Ornaments'),
    ChristmasTile('gifts-1', 'Gifts'),
    ChristmasTile('sweets-1', 'Treats')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<ChristmasProduct>> allRails = [
    festiveVibes, entrance, gifts, sweets, tree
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
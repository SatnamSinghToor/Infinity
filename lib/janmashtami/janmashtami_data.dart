import 'janmashtami_config.dart';

/// Immutable content models for the Janmashtami storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class JanmashtamiProduct {
  const JanmashtamiProduct({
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

  String get asset => '$kJanmashtamiAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class JanmashtamiArchItem {
  const JanmashtamiArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kJanmashtamiAssetRoot/$image.jpg';
}

/// A small square category tile.
class JanmashtamiTile {
  const JanmashtamiTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kJanmashtamiAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class JanmashtamiDiamond {
  const JanmashtamiDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kJanmashtamiAssetRoot/$image.jpg';
}

class JanmashtamiCalendarItem {
  const JanmashtamiCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kJanmashtamiAssetRoot/$image.jpg';
}

class JanmashtamiBrand {
  const JanmashtamiBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kJanmashtamiAssetRoot/$image.jpg';
}

/// Janmashtami-specific gift chip.
class JanmashtamiGiftChip {
  const JanmashtamiGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kJanmashtamiAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum JanmashtamiTabIcon { all, idols, decor, prasad, apparel, dahihandi }

class JanmashtamiTab {
  const JanmashtamiTab(this.label, this.icon);

  final String label;
  final JanmashtamiTabIcon icon;
}

class JanmashtamiCatalog {
  const JanmashtamiCatalog._();

  static const List<JanmashtamiTab> tabs = [
    JanmashtamiTab('All', JanmashtamiTabIcon.all),
    JanmashtamiTab('Idols', JanmashtamiTabIcon.idols),
    JanmashtamiTab('Decor', JanmashtamiTabIcon.decor),
    JanmashtamiTab('Prasad', JanmashtamiTabIcon.prasad),
    JanmashtamiTab('Apparel', JanmashtamiTabIcon.apparel),
    JanmashtamiTab('Dahi Handi', JanmashtamiTabIcon.dahihandi)
  ];

  /// Hero arch tiles, in reading order.
  static const List<JanmashtamiTile> heroTiles = [
    JanmashtamiTile('idol-1', 'Laddu Gopal'),
    JanmashtamiTile('decor-1', 'Jhula Decor'),
    JanmashtamiTile('prasad-1', 'Makhan Mishri'),
    JanmashtamiTile('apparel-1', 'Kanha Dress'),
    JanmashtamiTile('dahihandi-1', 'Dahi Handi'),
    JanmashtamiTile('flute-1', 'Flute & Peacock')
  ];

  /// Festive vibe products.
  static const List<JanmashtamiProduct> festiveVibes = [
    JanmashtamiProduct(
      name: 'Laddu Gopal Idol (Brass)',
      image: 'idol-1',
      qty: '1 pc',
      price: '₹799',
      mrp: '₹1,599',
      offer: '50% OFF',
      highlight: true,
      chip: '6 inch'
    ),
    JanmashtamiProduct(
      name: 'Jhula (Swing) Decor Set',
      image: 'decor-1',
      qty: '1 set',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: 'Wooden + cloth'
    ),
    JanmashtamiProduct(
      name: 'Makhan Mishri Prasad',
      image: 'prasad-1',
      qty: '200g',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Fresh daily'
    ),
    JanmashtamiProduct(
      name: 'Kanha Dress Set',
      image: 'apparel-1',
      qty: '1 set',
      price: '₹349',
      mrp: '₹699',
      offer: '50% OFF',
      chip: 'Cotton silk'
    ),
    JanmashtamiProduct(
      name: 'Dahi Handi Matki',
      image: 'dahihandi-1',
      qty: '1 pc',
      price: '₹149',
      mrp: '₹299',
      offer: '50% OFF',
      chip: 'Traditional'
    )
  ];

  static const List<JanmashtamiProduct> entrance = [
    JanmashtamiProduct(
      name: 'Peacock Feather Crown',
      image: 'crown-1',
      qty: '1 pc',
      price: '₹99',
      mrp: '₹199',
      offer: '50% OFF',
      chip: 'Real feathers'
    ),
    JanmashtamiProduct(
      name: 'Flute (Bansuri) Bamboo',
      image: 'flute-1',
      qty: '1 pc',
      price: '₹149',
      mrp: '₹299',
      offer: '50% OFF',
      chip: 'Handcrafted'
    )
  ];

  static const List<JanmashtamiProduct> gifts = [
    JanmashtamiProduct(
      name: 'Janmashtami Gift Box',
      image: 'gift-1',
      qty: '1 box',
      price: '₹599',
      mrp: '₹1,199',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    JanmashtamiProduct(
      name: 'Silver Flute Pendant',
      image: 'pendant-1',
      qty: '1 pc',
      price: '₹399',
      mrp: '₹799',
      offer: '50% OFF',
      chip: '92.5% silver'
    )
  ];

  
  static const List<JanmashtamiProduct> prasad = [
    JanmashtamiProduct(
      name: 'Panjiri Prasad',
      image: 'panjiri-1',
      qty: '300g',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Healthy'
    ),
    JanmashtamiProduct(
      name: 'Kheer Mix (Instant)',
      image: 'kheer-1',
      qty: '200g',
      price: '₹99',
      mrp: '₹199',
      offer: '50% OFF',
      chip: '5 min prep'
    )
  ];
  static const List<JanmashtamiProduct> dahihandi = [
    JanmashtamiProduct(
      name: 'Matki Breaking Kit',
      image: 'matki-1',
      qty: '1 kit',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: '3 pots + rope',
      rating: 4,
      reviews: '1,234'
    ),
    JanmashtamiProduct(
      name: 'Team T-Shirts (Set of 6)',
      image: 'tshirt-1',
      qty: '1 set',
      price: '₹799',
      mrp: '₹1,599',
      offer: '50% OFF',
      chip: 'Custom print',
      rating: 4,
      reviews: '892'
    )
  ];

  static const List<JanmashtamiArchItem> festiveShopping = [
    JanmashtamiArchItem('idol-1', 'Laddu Gopal Idols', 'Brass, marble, clay'),
    JanmashtamiArchItem('decor-1', 'Jhula & Decor', 'Swings & backdrops'),
    JanmashtamiArchItem('prasad-1', 'Makhan & Prasad', 'Fresh & packed'),
    JanmashtamiArchItem('apparel-1', 'Kanha Dresses', 'Sizes 0-10 yrs')
  ];

  static const List<JanmashtamiArchItem> vibrantDecor = [
    JanmashtamiArchItem('crown-1', 'Mukut & Jewelry', 'Crown, flute, peacock'),
    JanmashtamiArchItem('dahihandi-1', 'Dahi Handi Pots', 'Clay & decorative'),
    JanmashtamiArchItem('lights-1', 'Festive Lights', 'Temple illumination')
  ];

  static const List<JanmashtamiArchItem> janmashtamiGifting = [
    JanmashtamiArchItem('gift-1', 'Festival Boxes', 'Idol + prasad'),
    JanmashtamiArchItem('pendant-1', 'Silver Jewelry', 'Flute, peacock'),
    JanmashtamiArchItem('idol-2', 'Mini Idols', 'Car & desk')
  ];

  static const List<JanmashtamiGiftChip> giftChips = [
    JanmashtamiGiftChip('idol-1', 'Idols'),
    JanmashtamiGiftChip('prasad-1', 'Prasad'),
    JanmashtamiGiftChip('apparel-1', 'Dresses'),
    JanmashtamiGiftChip('dahihandi-1', 'Dahi Handi'),
    JanmashtamiGiftChip('decor-1', 'Decor')
  ];

  static const List<JanmashtamiDiamond> colorsAndDiamonds = [
    JanmashtamiDiamond('idol-1', 'Laddu Gopal'),
    JanmashtamiDiamond('flute-1', 'Flute'),
    JanmashtamiDiamond('prasad-1', 'Makhan Mishri'),
    JanmashtamiDiamond('crown-1', 'Mukut')
  ];

  static const List<JanmashtamiCalendarItem> calendar = [
    JanmashtamiCalendarItem('idol-1', '16', 'AUG', 'Janmashtami'),
    JanmashtamiCalendarItem('dahihandi-1', '17', 'AUG', 'Dahi Handi'),
    JanmashtamiCalendarItem('flute-1', '18', 'AUG', 'Nandotsav')
  ];

  static const List<JanmashtamiBrand> brands = [
    JanmashtamiBrand('idol-1', 'GopalDham', 'Idols'),
    JanmashtamiBrand('prasad-1', 'MakhanBhandar', 'Prasad'),
    JanmashtamiBrand('apparel-1', 'KanhaWear', 'Kids')
  ];

  static const List<JanmashtamiTile> festiveHome = [
    JanmashtamiTile('idol-1', 'Idols'),
    JanmashtamiTile('decor-1', 'Jhula'),
    JanmashtamiTile('prasad-1', 'Prasad'),
    JanmashtamiTile('dahihandi-1', 'Dahi Handi')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<JanmashtamiProduct>> allRails = [
    festiveVibes, entrance, gifts, prasad, dahihandi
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
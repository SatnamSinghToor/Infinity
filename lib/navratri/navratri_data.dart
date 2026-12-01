import 'navratri_config.dart';

/// Immutable content models for the Navratri storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class NavratriProduct {
  const NavratriProduct({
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

  String get asset => '$kNavratriAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class NavratriArchItem {
  const NavratriArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kNavratriAssetRoot/$image.jpg';
}

/// A small square category tile.
class NavratriTile {
  const NavratriTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kNavratriAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class NavratriDiamond {
  const NavratriDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kNavratriAssetRoot/$image.jpg';
}

class NavratriCalendarItem {
  const NavratriCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kNavratriAssetRoot/$image.jpg';
}

class NavratriBrand {
  const NavratriBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kNavratriAssetRoot/$image.jpg';
}

/// Navratri-specific gift chip.
class NavratriGiftChip {
  const NavratriGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kNavratriAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum NavratriTabIcon { all, garba, dandiya, decor, sweets, gifting }

class NavratriTab {
  const NavratriTab(this.label, this.icon);

  final String label;
  final NavratriTabIcon icon;
}

class NavratriCatalog {
  const NavratriCatalog._();

  static const List<NavratriTab> tabs = [
    NavratriTab('All', NavratriTabIcon.all),
    NavratriTab('Garba', NavratriTabIcon.garba),
    NavratriTab('Dandiya', NavratriTabIcon.dandiya),
    NavratriTab('Decor', NavratriTabIcon.decor),
    NavratriTab('Sweets', NavratriTabIcon.sweets),
    NavratriTab('Gifting', NavratriTabIcon.gifting)
  ];

  /// Hero arch tiles, in reading order.
  static const List<NavratriTile> heroTiles = [
    NavratriTile('garba-1', 'Garba Steps'),
    NavratriTile('dandiya-1', 'Dandiya Sticks'),
    NavratriTile('decor-1', 'Decor Items'),
    NavratriTile('sweets-1', 'Sweet Box'),
    NavratriTile('gifts-1', 'Gift Pack'),
    NavratriTile('idol-1', 'Idol')
  ];

  /// Festive vibe products.
  static const List<NavratriProduct> festiveVibes = [
    NavratriProduct(
      name: 'Premium Garba Dress Set',
      image: 'garba-1',
      qty: '1 set',
      price: '₹599',
      mrp: '₹1,299',
      offer: '50% OFF',
      highlight: true,
      chip: 'Complete set'
    ),
    NavratriProduct(
      name: 'Traditional Dandiya Pair',
      image: 'dandiya-1',
      qty: '1 pair',
      price: '₹349',
      mrp: '₹699',
      offer: '₹350 OFF',
      chip: 'Wooden sticks'
    ),
    NavratriProduct(
      name: 'Decorative Thali Set',
      image: 'decor-1',
      qty: '1 set',
      price: '₹299',
      mrp: '₹599',
      offer: '25% OFF',
      chip: '5 thalis'
    ),
    NavratriProduct(
      name: 'Sweet Navratri Box',
      image: 'sweets-1',
      qty: '1 box',
      price: '₹399',
      mrp: '₹799',
      offer: '₹400 OFF',
      chip: '5 sweets'
    ),
    NavratriProduct(
      name: 'Brass Diya Set',
      image: 'idol-1',
      qty: '1 set',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: '5 diyas'
    )
  ];

  static const List<NavratriProduct> entrance = [
    NavratriProduct(
      name: 'Premium Garba Toran',
      image: 'toran-1',
      qty: '1 pc',
      price: '₹299',
      mrp: '₹599',
      offer: '₹300 OFF',
      chip: '5 ft'
    ),
    NavratriProduct(
      name: 'Dandiya Color Pack',
      image: 'colors-1',
      qty: '1 pack',
      price: '₹199',
      mrp: '₹450',
      offer: '30% OFF',
      chip: '8 colors'
    )
  ];

  static const List<NavratriProduct> gifts = [
    NavratriProduct(
      name: 'Navratri Gift Box',
      image: 'gift-1',
      qty: '1 box',
      price: '₹349',
      mrp: '₹699',
      offer: '₹350 OFF',
      badge: 'GIFT READY'
    ),
    NavratriProduct(
      name: 'Silver-Plated Thali',
      image: 'thali-1',
      qty: '1 pc',
      price: '₹499',
      mrp: '₹999',
      offer: '₹200 OFF',
      chip: 'Stainless steel'
    )
  ];

  
  static const List<NavratriProduct> garba = [
    NavratriProduct(
      name: 'Premium Garba Music CD',
      image: 'music-1',
      qty: '1 cd',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: '20 songs',
      rating: 4,
      reviews: '1,234'
    ),
    NavratriProduct(
      name: 'Garba Dandiya Sticks Set',
      image: 'dandiya-2',
      qty: '1 pair',
      price: '₹249',
      mrp: '₹499',
      offer: '₹250 OFF',
      chip: 'Wooden with bells',
      rating: 4,
      reviews: '892'
    )
  ];
  static const List<NavratriProduct> decor = [
    NavratriProduct(
      name: 'Colorful Toran Set',
      image: 'toran-2',
      qty: '1 pc',
      price: '₹199',
      mrp: '₹450',
      offer: '30% OFF',
      chip: '5 ft'
    ),
    NavratriProduct(
      name: 'Electric Dandiya Lights',
      image: 'lights-1',
      qty: '1 set',
      price: '₹349',
      mrp: '₹799',
      offer: '60% OFF',
      chip: '10m string',
      rating: 4,
      reviews: '786'
    )
  ];
  static const List<NavratriProduct> sweets = [
    NavratriProduct(
      name: 'Premium Kadhi-Sweet Combo',
      image: 'food-1',
      qty: '1 combo',
      price: '₹349',
      mrp: '₹699',
      offer: '₹350 OFF',
      chip: 'Traditional'
    ),
    NavratriProduct(
      name: 'Date and Nut Mix',
      image: 'nuts-1',
      qty: '1 pack',
      price: '₹199',
      mrp: '₹350',
      offer: '20% OFF',
      chip: 'Premium mix'
    )
  ];

  static const List<NavratriArchItem> festiveShopping = [
    NavratriArchItem('garba-1', 'Garba Essentials', 'Dance supplies'),
    NavratriArchItem('dandiya-1', 'Dandiya Sticks', 'Playing pair'),
    NavratriArchItem('sweets-1', 'Sweets', 'Traditional treats'),
    NavratriArchItem('gifts-1', 'Gifting', 'Perfect surprises')
  ];

  static const List<NavratriArchItem> vibrantDecor = [
    NavratriArchItem('decor-1', 'Home Decor', 'Thalis & diyas'),
    NavratriArchItem('idol-1', 'Idol Decor', 'Ganesha idol'),
    NavratriArchItem('lights-1', 'Lighting', 'LED strings')
  ];

  static const List<NavratriArchItem> navratriGifting = [
    NavratriArchItem('gift-1', 'Festive Gifts', 'Find the surprise'),
    NavratriArchItem('decor-2', 'Decor Items', 'Thalis & plates'),
    NavratriArchItem('sweets-2', 'Sweets', 'Special thalis')
  ];

  static const List<NavratriGiftChip> giftChips = [
    NavratriGiftChip('garba-1', 'Garba Essentials'),
    NavratriGiftChip('dandiya-1', 'Dandiya Sticks'),
    NavratriGiftChip('sweets-1', 'Sweets & Snacks'),
    NavratriGiftChip('gifts-1', 'Gift Boxes'),
    NavratriGiftChip('music-1', 'Party Audio')
  ];

  static const List<NavratriDiamond> colorsAndDiamonds = [
    NavratriDiamond('colors-1', 'Premium Colors'),
    NavratriDiamond('dandiya-1', 'Dandiya Pair'),
    NavratriDiamond('gift-1', 'Gift Pack'),
    NavratriDiamond('idol-1', 'Brass Diya')
  ];

  static const List<NavratriCalendarItem> calendar = [
    NavratriCalendarItem('idol-1', '1', 'OCT', 'Navratri Start'),
    NavratriCalendarItem('garba-1', '8', 'OCT', 'Ashtami'),
    NavratriCalendarItem('dandiya-1', '10', 'OCT', 'Main Day')
  ];

  static const List<NavratriBrand> brands = [
    NavratriBrand('garba-1', 'DanceVilla', 'Dance'),
    NavratriBrand('dandiya-1', 'StickSmart', 'Sticks'),
    NavratriBrand('sweets-1', 'SweetCraft', 'Sweets')
  ];

  static const List<NavratriTile> festiveHome = [
    NavratriTile('garba-1', 'Garba'),
    NavratriTile('dandiya-1', 'Dandiya'),
    NavratriTile('sweets-1', 'Sweets'),
    NavratriTile('gifts-1', 'Gifting')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<NavratriProduct>> allRails = [
    festiveVibes, entrance, gifts, garba, decor, sweets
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
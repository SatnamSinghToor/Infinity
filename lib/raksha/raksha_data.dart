import 'raksha_config.dart';

/// Immutable content models for the Raksha Bandhan storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class RakshaProduct {
  const RakshaProduct({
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

  String get asset => '$kRakshaAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class RakshaArchItem {
  const RakshaArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kRakshaAssetRoot/$image.jpg';
}

/// A small square category tile.
class RakshaTile {
  const RakshaTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kRakshaAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class RakshaDiamond {
  const RakshaDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kRakshaAssetRoot/$image.jpg';
}

class RakshaCalendarItem {
  const RakshaCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kRakshaAssetRoot/$image.jpg';
}

class RakshaBrand {
  const RakshaBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kRakshaAssetRoot/$image.jpg';
}

/// Raksha Bandhan-specific gift chip.
class RakshaGiftChip {
  const RakshaGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kRakshaAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum RakshaTabIcon { all, rakhis, gifts, sweets, thali, kids }

class RakshaTab {
  const RakshaTab(this.label, this.icon);

  final String label;
  final RakshaTabIcon icon;
}

class RakshaCatalog {
  const RakshaCatalog._();

  static const List<RakshaTab> tabs = [
    RakshaTab('All', RakshaTabIcon.all),
    RakshaTab('Rakhis', RakshaTabIcon.rakhis),
    RakshaTab('Gifts', RakshaTabIcon.gifts),
    RakshaTab('Sweets', RakshaTabIcon.sweets),
    RakshaTab('Thali', RakshaTabIcon.thali),
    RakshaTab('Kids', RakshaTabIcon.kids)
  ];

  /// Hero arch tiles, in reading order.
  static const List<RakshaTile> heroTiles = [
    RakshaTile('rakhi-1', 'Designer Rakhis'),
    RakshaTile('gifts-1', 'Gift Sets'),
    RakshaTile('sweets-1', 'Kaju Katli'),
    RakshaTile('thali-1', 'Puja Thali'),
    RakshaTile('kids-1', 'Kids Rakhi'),
    RakshaTile('chocolate-1', 'Chocolate')
  ];

  /// Festive vibe products.
  static const List<RakshaProduct> festiveVibes = [
    RakshaProduct(
      name: 'Designer Zari Rakhi',
      image: 'rakhi-1',
      qty: '1 pc',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      highlight: true,
      chip: 'Zari thread'
    ),
    RakshaProduct(
      name: 'Brother Gift Hamper',
      image: 'gifts-1',
      qty: '1 box',
      price: '₹699',
      mrp: '₹1,399',
      offer: '50% OFF',
      chip: 'Grooming kit'
    ),
    RakshaProduct(
      name: 'Kaju Katli Box',
      image: 'sweets-1',
      qty: '500g',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: 'Premium'
    ),
    RakshaProduct(
      name: 'Rakhi Puja Thali',
      image: 'thali-1',
      qty: '1 set',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: 'Steel + roli'
    ),
    RakshaProduct(
      name: 'Cartoon Rakhi Pack',
      image: 'kids-1',
      qty: '3 pcs',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'Superheroes'
    )
  ];

  static const List<RakshaProduct> entrance = [
    RakshaProduct(
      name: 'Silver Rakhi Set',
      image: 'rakhi-2',
      qty: '1 pc',
      price: '₹499',
      mrp: '₹999',
      offer: '50% OFF',
      chip: '92.5% silver'
    ),
    RakshaProduct(
      name: 'Roli-Chawal Pack',
      image: 'roli-1',
      qty: '1 set',
      price: '₹49',
      mrp: '₹99',
      offer: '50% OFF',
      chip: 'Traditional'
    )
  ];

  static const List<RakshaProduct> gifts = [
    RakshaProduct(
      name: 'Smart Watch Gift Box',
      image: 'watch-1',
      qty: '1 set',
      price: '₹2,999',
      mrp: '₹5,999',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    RakshaProduct(
      name: 'Perfume & Wallet Set',
      image: 'perfume-1',
      qty: '1 combo',
      price: '₹899',
      mrp: '₹1,799',
      offer: '50% OFF',
      chip: 'Premium brands'
    )
  ];

  
  static const List<RakshaProduct> sweets = [
    RakshaProduct(
      name: 'Assorted Mithai Box',
      image: 'mithai-1',
      qty: '1 kg',
      price: '₹599',
      mrp: '₹1,199',
      offer: '50% OFF',
      chip: '5 varieties'
    ),
    RakshaProduct(
      name: 'Chocolate Rakhi Pack',
      image: 'chocolate-1',
      qty: '1 box',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: '6 pcs'
    )
  ];
  static const List<RakshaProduct> kids = [
    RakshaProduct(
      name: 'Light-up Rakhi',
      image: 'lightrakhi-1',
      qty: '1 pc',
      price: '₹149',
      mrp: '₹299',
      offer: '50% OFF',
      chip: 'LED glow',
      rating: 4,
      reviews: '1,234'
    ),
    RakshaProduct(
      name: 'Rakhi Making Kit',
      image: 'kit-1',
      qty: '1 set',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: 'DIY fun',
      rating: 4,
      reviews: '892'
    )
  ];

  static const List<RakshaArchItem> festiveShopping = [
    RakshaArchItem('rakhi-1', 'Designer Rakhis', 'Thread, zari, silver'),
    RakshaArchItem('gifts-1', 'Brother Gifts', 'Gadgets, grooming'),
    RakshaArchItem('sweets-1', 'Festive Sweets', 'Kaju, rasgulla'),
    RakshaArchItem('thali-1', 'Puja Thali', 'Ready to use')
  ];

  static const List<RakshaArchItem> vibrantDecor = [
    RakshaArchItem('kids-1', 'Kids Rakhis', 'Cartoon & light-up'),
    RakshaArchItem('chocolate-1', 'Chocolate Rakhis', 'Edible fun'),
    RakshaArchItem('lumba-1', 'Lumba (Bhabhi)', 'Bracelet style')
  ];

  static const List<RakshaArchItem> rakshaGifting = [
    RakshaArchItem('watch-1', 'Premium Gifts', 'Watches, perfume'),
    RakshaArchItem('hamper-1', 'Gift Hampers', 'Curated boxes'),
    RakshaArchItem('rakhi-2', 'Silver Rakhis', 'Heirloom quality')
  ];

  static const List<RakshaGiftChip> giftChips = [
    RakshaGiftChip('rakhi-1', 'Rakhis'),
    RakshaGiftChip('gifts-1', 'Gifts'),
    RakshaGiftChip('sweets-1', 'Sweets'),
    RakshaGiftChip('thali-1', 'Thali'),
    RakshaGiftChip('kids-1', 'Kids')
  ];

  static const List<RakshaDiamond> colorsAndDiamonds = [
    RakshaDiamond('rakhi-1', 'Designer Rakhi'),
    RakshaDiamond('gifts-1', 'Gift Set'),
    RakshaDiamond('sweets-1', 'Kaju Katli'),
    RakshaDiamond('thali-1', 'Puja Thali')
  ];

  static const List<RakshaCalendarItem> calendar = [
    RakshaCalendarItem('rakhi-1', '19', 'AUG', 'Raksha Bandhan'),
    RakshaCalendarItem('thali-1', '20', 'AUG', 'Post-celebration')
  ];

  static const List<RakshaBrand> brands = [
    RakshaBrand('rakhi-1', 'RakhiCraft', 'Handmade'),
    RakshaBrand('gifts-1', 'GiftForHim', 'For Him'),
    RakshaBrand('sweets-1', 'SweetBond', 'Sweets')
  ];

  static const List<RakshaTile> festiveHome = [
    RakshaTile('rakhi-1', 'Rakhis'),
    RakshaTile('gifts-1', 'Gifts'),
    RakshaTile('sweets-1', 'Sweets'),
    RakshaTile('thali-1', 'Thali')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<RakshaProduct>> allRails = [
    festiveVibes, entrance, gifts, sweets, kids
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
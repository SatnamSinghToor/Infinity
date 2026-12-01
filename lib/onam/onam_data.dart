import 'onam_config.dart';

/// Immutable content models for the Onam storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class OnamProduct {
  const OnamProduct({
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

  String get asset => '$kOnamAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class OnamArchItem {
  const OnamArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kOnamAssetRoot/$image.jpg';
}

/// A small square category tile.
class OnamTile {
  const OnamTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kOnamAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class OnamDiamond {
  const OnamDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kOnamAssetRoot/$image.jpg';
}

class OnamCalendarItem {
  const OnamCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kOnamAssetRoot/$image.jpg';
}

class OnamBrand {
  const OnamBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kOnamAssetRoot/$image.jpg';
}

/// Onam-specific gift chip.
class OnamGiftChip {
  const OnamGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kOnamAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum OnamTabIcon { all, colors, pichkaris, sweets, gifting, music }

class OnamTab {
  const OnamTab(this.label, this.icon);

  final String label;
  final OnamTabIcon icon;
}

class OnamCatalog {
  const OnamCatalog._();

  static const List<OnamTab> tabs = [
    OnamTab('All', OnamTabIcon.all),
    OnamTab('Sadya', OnamTabIcon.colors),
    OnamTab('Flowers', OnamTabIcon.pichkaris),
    OnamTab('Kasavu', OnamTabIcon.sweets),
    OnamTab('Decor', OnamTabIcon.gifting),
    OnamTab('Folk', OnamTabIcon.music)
  ];

  /// Hero arch tiles, in reading order.
  static const List<OnamTile> heroTiles = [
    OnamTile('sadya-1', 'Onam Sadya'),
    OnamTile('pookalam-1', 'Pookalam Kit'),
    OnamTile('flowers-1', 'Fresh Flowers'),
    OnamTile('kasavu-1', 'Kasavu Set'),
    OnamTile('gift-1', 'Gift Pack'),
    OnamTile('lamp-1', 'Nilavilakku')
  ];

  /// Festive vibe products.
  static const List<OnamProduct> festiveVibes = [
    OnamProduct(
      name: 'Onam Sadya Kit',
      image: 'sadya-1',
      qty: '1 kit',
      price: '₹599',
      mrp: '₹999',
      offer: '40% OFF',
      chip: '26 items',
      highlight: true
    ),
    OnamProduct(
      name: 'Pookalam Flower Set',
      image: 'pookalam-1',
      qty: '1 set',
      price: '₹349',
      mrp: '₹699',
      offer: '50% OFF',
      chip: 'Fresh'
    ),
    OnamProduct(
      name: 'Kasavu Saree Set',
      image: 'kasavu-1',
      qty: '1 set',
      price: '₹1,299',
      mrp: '₹2,599',
      offer: '50% OFF',
      chip: 'Handloom'
    ),
    OnamProduct(
      name: 'Fresh Flower Pack',
      image: 'flowers-1',
      qty: '2 boxes',
      price: '₹249',
      mrp: '₹449',
      offer: '₹200 OFF',
      chip: 'Same day'
    ),
    OnamProduct(
      name: 'Brass Uruli',
      image: 'uruli-1',
      qty: '1 pc',
      price: '₹899',
      mrp: '₹1,799',
      offer: '50% OFF',
      chip: 'Decor'
    )
  ];

  static const List<OnamProduct> entrance = [
    OnamProduct(
      name: 'Banana Chips Jar',
      image: 'banana-1',
      qty: '500 g',
      price: '₹199',
      mrp: '₹349',
      offer: '₹150 OFF',
      chip: 'Kerala'
    ),
    OnamProduct(
      name: 'Kerala Snack Mix',
      image: 'snack-1',
      qty: '1 box',
      price: '₹249',
      mrp: '₹449',
      offer: '50% OFF',
      chip: 'Assorted'
    )
  ];

  static const List<OnamProduct> gifts = [
    OnamProduct(
      name: 'Onam Celebration Hamper',
      image: 'gift-1',
      qty: '1 hamper',
      price: '₹799',
      mrp: '₹1,599',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    OnamProduct(
      name: 'Sadya Gift Box',
      image: 'gift-2',
      qty: '1 box',
      price: '₹499',
      mrp: '₹999',
      offer: '₹500 OFF',
      chip: 'Ready to gift'
    )
  ];

  static const List<OnamProduct> sweets = [
    OnamProduct(
      name: 'Payasam Mix Pack',
      image: 'sweets-1',
      qty: '4 sachets',
      price: '₹299',
      mrp: '₹549',
      offer: '₹250 OFF',
      chip: 'Instant'
    ),
    OnamProduct(
      name: 'Unniyappam Pack',
      image: 'unni-1',
      qty: '12 pcs',
      price: '₹249',
      mrp: '₹449',
      offer: '50% OFF',
      chip: 'Fresh'
    ),
    OnamProduct(
      name: 'Banana Chips Salted',
      image: 'snack-1',
      qty: '400 g',
      price: '₹149',
      mrp: '₹249',
      offer: '₹100 OFF',
      chip: 'Crisp'
    )
  ];

  static const List<OnamProduct> music = [
    OnamProduct(
      name: 'Chenda Melam Drum',
      image: 'chenda-1',
      qty: '1 pc',
      price: '₹1,199',
      mrp: '₹2,399',
      offer: '50% OFF',
      chip: 'Traditional',
      rating: 4,
      reviews: '964'
    ),
    OnamProduct(
      name: 'Onam Folk Hits',
      image: 'music-1',
      qty: '1 cd',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: '18 songs',
      rating: 4,
      reviews: '731'
    )
  ];

  static const List<OnamArchItem> festiveShopping = [
    OnamArchItem('pookalam-1', 'Pookalam', 'Flower rings'),
    OnamArchItem('flowers-1', 'Flowers', 'Fresh blooms'),
    OnamArchItem('kasavu-1', 'Kasavu', 'White & gold'),
    OnamArchItem('gift-1', 'Gifting', 'Hampers & boxes')
  ];

  static const List<OnamArchItem> vibrantDecor = [
    OnamArchItem('decor-1', 'Torans', 'Door hangings'),
    OnamArchItem('lamp-1', 'Lamps', 'Brass nilavilakku'),
    OnamArchItem('uruli-1', 'Uruli', 'Flower bowls')
  ];

  static const List<OnamArchItem> onamGifting = [
    OnamArchItem('gift-1', 'Festive Hampers', 'Ready to gift'),
    OnamArchItem('sweets-1', 'Sweet Boxes', 'Payasam & more'),
    OnamArchItem('flowers-1', 'Flower Packs', 'Pookalam ready')
  ];

  static const List<OnamGiftChip> giftChips = [
    OnamGiftChip('pookalam-1', 'Pookalam'),
    OnamGiftChip('kasavu-1', 'Kasavu'),
    OnamGiftChip('sweets-1', 'Sweets'),
    OnamGiftChip('gift-1', 'Hampers'),
    OnamGiftChip('chenda-1', 'Folk')
  ];

  static const List<OnamDiamond> colorsAndDiamonds = [
    OnamDiamond('sadya-1', 'Sadya Kit'),
    OnamDiamond('pookalam-1', 'Pookalam Set'),
    OnamDiamond('gift-1', 'Gift Pack'),
    OnamDiamond('lamp-1', 'Lamps')
  ];

  static const List<OnamCalendarItem> calendar = [
    OnamCalendarItem('flowers-1', '26', 'AUG', 'Atham'),
    OnamCalendarItem('pookalam-1', '27', 'AUG', 'Onam'),
    OnamCalendarItem('sadya-1', '28', 'AUG', 'Onam Sadya')
  ];

  static const List<OnamBrand> brands = [
    OnamBrand('flowers-1', 'BloomKerala', 'Flowers'),
    OnamBrand('kasavu-1', 'KasavuWeave', 'Textiles'),
    OnamBrand('sweets-1', 'SadyaSweets', 'Traditional')
  ];

  static const List<OnamTile> festiveHome = [
    OnamTile('pookalam-1', 'Pookalam'),
    OnamTile('flowers-1', 'Flowers'),
    OnamTile('sadya-1', 'Sadya'),
    OnamTile('gift-1', 'Gifting')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<OnamProduct>> allRails = [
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
import 'mahashivratri_config.dart';

/// Immutable content models for the MahaShivratri storefront.
///
/// Keeping copy and imagery in one file means a content edit never touches a
/// widget, and the whole page can be driven by a CMS later by swapping these
/// const lists for a repository.

/// A single product card. [price] and [mrp] keep their display formatting
/// (`₹1,499`) while [priceValue] gives the cart a plain integer.
class MahaShivratriProduct {
  const MahaShivratriProduct({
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

  String get asset => '$kMahaShivratriAssetRoot/$image.jpg';

  int get priceValue =>
      int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  /// Stable identity for the cart even when two rails show the same item.
  String get id => '$image|$name';

  bool matches(String query) =>
      query.isEmpty || name.toLowerCase().contains(query);
}

/// An arch-shaped editorial card inside a banner.
class MahaShivratriArchItem {
  const MahaShivratriArchItem(this.image, this.title, this.subtitle);

  final String image;
  final String title;
  final String subtitle;

  String get asset => '$kMahaShivratriAssetRoot/$image.jpg';
}

/// A small square category tile.
class MahaShivratriTile {
  const MahaShivratriTile(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kMahaShivratriAssetRoot/$image.jpg';
}

/// A diamond-shaped entry.
class MahaShivratriDiamond {
  const MahaShivratriDiamond(this.image, this.label);

  final String image;
  final String label;

  String get asset => '$kMahaShivratriAssetRoot/$image.jpg';
}

class MahaShivratriCalendarItem {
  const MahaShivratriCalendarItem(this.image, this.day, this.month, this.label);

  final String image;
  final String day;
  final String month;
  final String label;

  String get asset => '$kMahaShivratriAssetRoot/$image.jpg';
}

class MahaShivratriBrand {
  const MahaShivratriBrand(this.image, this.name, this.logo);

  final String image;
  final String name;
  final String logo;

  String get asset => '$kMahaShivratriAssetRoot/$image.jpg';
}

/// MahaShivratri-specific gift chip.
class MahaShivratriGiftChip {
  const MahaShivratriGiftChip(this.image, this.label, {this.selected = false});

  final String image;
  final String label;
  final bool selected;

  String get asset => '$kMahaShivratriAssetRoot/$image.jpg';
}

/// The tabs in the festive header.
enum MahaShivratriTabIcon { all, colors, pichkaris, sweets, gifting, music }

class MahaShivratriTab {
  const MahaShivratriTab(this.label, this.icon);

  final String label;
  final MahaShivratriTabIcon icon;
}

class MahaShivratriCatalog {
  const MahaShivratriCatalog._();

  static const List<MahaShivratriTab> tabs = [
    MahaShivratriTab('All', MahaShivratriTabIcon.all),
    MahaShivratriTab('Puja', MahaShivratriTabIcon.colors),
    MahaShivratriTab('Rudraksha', MahaShivratriTabIcon.pichkaris),
    MahaShivratriTab('Fasting', MahaShivratriTabIcon.sweets),
    MahaShivratriTab('Gifting', MahaShivratriTabIcon.gifting),
    MahaShivratriTab('Music', MahaShivratriTabIcon.music)
  ];

  /// Hero arch tiles, in reading order.
  static const List<MahaShivratriTile> heroTiles = [
    MahaShivratriTile('shivling-1', 'Shivling Set'),
    MahaShivratriTile('rudraksha-1', 'Rudraksha Mala'),
    MahaShivratriTile('belpatra-1', 'Bel Patra'),
    MahaShivratriTile('thali-1', 'Puja Thali'),
    MahaShivratriTile('gift-1', 'Gift Pack'),
    MahaShivratriTile('diya-1', 'Diyas')
  ];

  /// Festive vibe products.
  static const List<MahaShivratriProduct> festiveVibes = [
    MahaShivratriProduct(
      name: 'Rudraksha Mala',
      image: 'rudraksha-1',
      qty: '1 pc',
      price: '₹599',
      mrp: '₹1,199',
      offer: '50% OFF',
      chip: '5 mukhi',
      highlight: true
    ),
    MahaShivratriProduct(
      name: 'Shivling Puja Set',
      image: 'shivling-1',
      qty: '1 set',
      price: '₹749',
      mrp: '₹1,499',
      offer: '50% OFF',
      chip: 'Complete'
    ),
    MahaShivratriProduct(
      name: 'Bel Patra & Flowers',
      image: 'belpatra-1',
      qty: '1 pack',
      price: '₹149',
      mrp: '₹249',
      offer: '₹100 OFF',
      chip: 'Fresh'
    ),
    MahaShivratriProduct(
      name: 'Gangajal Vial',
      image: 'vial-1',
      qty: '500 ml',
      price: '₹199',
      mrp: '₹349',
      offer: '₹150 OFF',
      chip: 'Sealed'
    ),
    MahaShivratriProduct(
      name: 'Shivratri Puja Thali',
      image: 'thali-1',
      qty: '1 thali',
      price: '₹449',
      mrp: '₹899',
      offer: '50% OFF',
      chip: 'Brass'
    )
  ];

  static const List<MahaShivratriProduct> entrance = [
    MahaShivratriProduct(
      name: 'Dhoop & Incense Pack',
      image: 'incense-1',
      qty: '1 box',
      price: '₹199',
      mrp: '₹349',
      offer: '₹150 OFF',
      chip: 'Sandalwood'
    ),
    MahaShivratriProduct(
      name: 'Shiva Poster Set',
      image: 'poster-1',
      qty: '4 pcs',
      price: '₹249',
      mrp: '₹499',
      offer: '50% OFF',
      chip: 'Laminated'
    )
  ];

  static const List<MahaShivratriProduct> gifts = [
    MahaShivratriProduct(
      name: 'Shivratri Celebration Hamper',
      image: 'gift-1',
      qty: '1 hamper',
      price: '₹899',
      mrp: '₹1,799',
      offer: '50% OFF',
      badge: 'GIFT READY'
    ),
    MahaShivratriProduct(
      name: 'Devotee Gift Box',
      image: 'gift-2',
      qty: '1 box',
      price: '₹549',
      mrp: '₹1,099',
      offer: '₹550 OFF',
      chip: 'Ready to gift'
    )
  ];

  static const List<MahaShivratriProduct> sweets = [
    MahaShivratriProduct(
      name: 'Vrat Fasting Kit',
      image: 'fast-1',
      qty: '1 kit',
      price: '₹349',
      mrp: '₹649',
      offer: '₹300 OFF',
      chip: 'Serves 2'
    ),
    MahaShivratriProduct(
      name: 'Prasad Sweet Box',
      image: 'sweets-1',
      qty: '1 box',
      price: '₹299',
      mrp: '₹599',
      offer: '50% OFF',
      chip: '12 pcs'
    ),
    MahaShivratriProduct(
      name: 'Bhang Thandai Mix',
      image: 'thandai-1',
      qty: '6 sachets',
      price: '₹249',
      mrp: '₹449',
      offer: '50% OFF',
      chip: 'Instant'
    )
  ];

  static const List<MahaShivratriProduct> music = [
    MahaShivratriProduct(
      name: 'Damru & Mantra Box',
      image: 'damru-1',
      qty: '1 pc',
      price: '₹699',
      mrp: '₹1,399',
      offer: '50% OFF',
      chip: 'Bluetooth',
      rating: 4,
      reviews: '1,032'
    ),
    MahaShivratriProduct(
      name: 'Shivratri Bhajans',
      image: 'music-1',
      qty: '1 cd',
      price: '₹199',
      mrp: '₹399',
      offer: '50% OFF',
      chip: '24 tracks',
      rating: 4,
      reviews: '1,187'
    )
  ];

  static const List<MahaShivratriArchItem> festiveShopping = [
    MahaShivratriArchItem('shivling-1', 'Puja Items', 'Idols & sets'),
    MahaShivratriArchItem('rudraksha-1', 'Rudraksha', 'Malas & stones'),
    MahaShivratriArchItem('belpatra-1', 'Bel Patra', 'Fresh leaves'),
    MahaShivratriArchItem('gift-1', 'Gifting', 'Hampers & boxes')
  ];

  static const List<MahaShivratriArchItem> vibrantDecor = [
    MahaShivratriArchItem('diya-1', 'Diyas', 'Brass & clay'),
    MahaShivratriArchItem('garland-1', 'Garlands', 'Flower & wool'),
    MahaShivratriArchItem('idol-1', 'Idols', 'Shiva forms')
  ];

  static const List<MahaShivratriArchItem> mahashivratriGifting = [
    MahaShivratriArchItem('gift-1', 'Festive Hampers', 'Ready to gift'),
    MahaShivratriArchItem('sweets-1', 'Prasad Boxes', 'Sweets & dry fruit'),
    MahaShivratriArchItem('rudraksha-1', 'Rudraksha', 'Malas & lockets')
  ];

  static const List<MahaShivratriGiftChip> giftChips = [
    MahaShivratriGiftChip('shivling-1', 'Puja'),
    MahaShivratriGiftChip('rudraksha-1', 'Rudraksha'),
    MahaShivratriGiftChip('sweets-1', 'Prasad'),
    MahaShivratriGiftChip('gift-1', 'Hampers'),
    MahaShivratriGiftChip('damru-1', 'Damru')
  ];

  static const List<MahaShivratriDiamond> colorsAndDiamonds = [
    MahaShivratriDiamond('rudraksha-1', 'Rudraksha Mala'),
    MahaShivratriDiamond('shivling-1', 'Shivling'),
    MahaShivratriDiamond('gift-1', 'Gift Pack'),
    MahaShivratriDiamond('diya-1', 'Diya Set')
  ];

  static const List<MahaShivratriCalendarItem> calendar = [
    MahaShivratriCalendarItem('shivling-1', '15', 'FEB', 'Maha Shivratri'),
    MahaShivratriCalendarItem('diya-1', '15', 'FEB', 'Jagran'),
    MahaShivratriCalendarItem('sweets-1', '16', 'FEB', 'Prasad Day')
  ];

  static const List<MahaShivratriBrand> brands = [
    MahaShivratriBrand('rudraksha-1', 'RudraShop', 'Spiritual'),
    MahaShivratriBrand('incense-1', 'AromaPure', 'Incense'),
    MahaShivratriBrand('sweets-1', 'SweetCraft', 'Traditional')
  ];

  static const List<MahaShivratriTile> festiveHome = [
    MahaShivratriTile('shivling-1', 'Puja'),
    MahaShivratriTile('rudraksha-1', 'Rudraksha'),
    MahaShivratriTile('diya-1', 'Diyas'),
    MahaShivratriTile('gift-1', 'Gifting')
  ];

  /// Every rail, in page order — used by search to compute a result count.
  static const List<List<MahaShivratriProduct>> allRails = [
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
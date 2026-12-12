class ProductHero {
  static final Map<String, Object> _tags = {};

  static void handOver(String productId, Object tag) {
    _tags[productId] = tag;
  }

  static Object tagFor(String productId) => _tags[productId] ?? productId;
}

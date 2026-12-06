class Product {
  final String id;
  final String title;
  final num price;
  final String imageCover;
  final num ratingsAverage;
  final String? description;
  final List<String>? images;

  Product({
    required this.id,
    required this.title,
    required this.price,
    required this.imageCover,
    required this.ratingsAverage,
    this.description,
    this.images,
  });

  // Factory constructor for the main product list API
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] ?? json['_id'])?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      price: json['price'] as num? ?? 0,
      imageCover: json['imageCover']?.toString() ?? '',
      ratingsAverage: json['ratingsAverage'] as num? ?? 0,
    );
  }

  // Factory constructor for the single product details API
  factory Product.fromDetailsJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] ?? json['_id'])?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      price: json['price'] as num? ?? 0,
      imageCover: json['imageCover']?.toString() ?? '',
      ratingsAverage: json['ratingsAverage'] as num? ?? 0,
      description: json['description']?.toString(),
      images: json['images'] != null
          ? (json['images'] as List).map((e) => e.toString()).toList()
          : null,
    );
  }
}

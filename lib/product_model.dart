// product_model.dart

class Product {
  final String id;
  final String title;
  final num price;
  final String imageCover;
  final num ratingsAverage;
  // New fields for details screen
  final String? description;
  final List<String>? images;

  Product({
    required this.id,
    required this.title,
    required this.price,
    required this.imageCover,
    required this.ratingsAverage,
    // Make these optional when creating from the product list API
    this.description,
    this.images,
  });

  // Factory constructor for the main product list API (less detail)
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      title: json['title'] as String,
      price: json['price'] as num,
      imageCover: json['imageCover'] as String,
      ratingsAverage: json['ratingsAverage'] as num,
      // description and images are null for the list view
    );
  }

  // Factory constructor for the single product details API (more detail)
  factory Product.fromDetailsJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      title: json['title'] as String,
      price: json['price'] as num,
      imageCover: json['imageCover'] as String,
      ratingsAverage: json['ratingsAverage'] as num,
      description: json['description'] as String,
      images: List<String>.from(json['images'] as List),
    );
  }
}

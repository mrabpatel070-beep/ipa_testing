import 'package:cloud_firestore/cloud_firestore.dart';

/// Variant Model - For products that have sub-products
class VariantModel {
  final String id;
  final String name;
  final bool active;

  VariantModel({
    required this.id,
    required this.name,
    this.active = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'active': active,
    };
  }

  factory VariantModel.fromMap(Map<String, dynamic> map) {
    return VariantModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      active: map['active'] ?? true,
    );
  }
}

/// Product Model - Extended to support optional variants
class ProductModel {
  final String id;
  final String name;
  final String category;
  final bool active;
  final bool hasVariants; // NEW: Flag to indicate if product has variants
  final List<VariantModel>? variants; // NEW: Optional list of variants
  final DateTime createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.category,
    this.active = true,
    this.hasVariants = false, // Default: no variants
    this.variants,
    required this.createdAt,
  });

  /// Check if product has active variants
  bool get hasActiveVariants {
    if (!hasVariants || variants == null) return false;
    return variants!.any((v) => v.active);
  }

  /// Get only active variants
  List<VariantModel> get activeVariants {
    if (!hasVariants || variants == null) return [];
    return variants!.where((v) => v.active).toList();
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'active': active,
      'hasVariants': hasVariants,
      'variants': hasVariants && variants != null
          ? variants!.map((v) => v.toMap()).toList()
          : null,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map, String documentId) {
    // Parse variants if they exist
    List<VariantModel>? variantsList;
    if (map['hasVariants'] == true && map['variants'] != null) {
      variantsList = (map['variants'] as List)
          .map((v) => VariantModel.fromMap(v as Map<String, dynamic>))
          .toList();
    }

    return ProductModel(
      id: documentId,
      name: map['name'] ?? '',
      category: map['category'] ?? '',
      active: map['active'] ?? true,
      hasVariants: map['hasVariants'] ?? false,
      variants: variantsList,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  /// Create copy with updated values
  ProductModel copyWith({
    String? name,
    String? category,
    bool? active,
    bool? hasVariants,
    List<VariantModel>? variants,
  }) {
    return ProductModel(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      active: active ?? this.active,
      hasVariants: hasVariants ?? this.hasVariants,
      variants: variants ?? this.variants,
      createdAt: createdAt,
    );
  }
}

/// Predefined Products for WOODWIN - WITH VARIANTS DATA
class ProductsList {
  // Products WITHOUT variants
  static const List<String> simpleProducts = [
    'Solid Door',
    'Box Channel',
    'Door Channel (Moulding)',
    'Door Frame (40 × 48)',
  ];

  // Products WITH variants
  static final Map<String, List<String>> productsWithVariants = {
    '30 MM Door': ['Digital', 'Regular'],
    'UPVC Panel': [
      'Texture',
      'Digital',
      'Glossy',
      'Roller Print',
      'Royal',
      'Premium',
      'High Glossy'
    ],
    'Wall Panel (6 × 250)': [
      'Texture',
      'Digital',
      'Glossy',
      'Roller Print',
      'Premium',
      'High Glossy'
    ],
    'Louvers Panel (10 × 300)': [
      'Texture',
      'Digital',
      'Glossy',
      'Roller Print',
      'Premium',
      'High Glossy'
    ],
    'Decorative Louvers Panel (6 × 250)': [
      'Texture',
      'Digital',
      'Glossy',
      'Roller Print',
      'Premium',
      'High Glossy'
    ],
  };

  /// Get all product names
  static List<String> getAllProductNames() {
    return [
      ...simpleProducts,
      ...productsWithVariants.keys,
    ];
  }

  /// Check if product should have variants
  static bool shouldHaveVariants(String productName) {
    return productsWithVariants.containsKey(productName);
  }

  /// Get variants for a product
  static List<String>? getVariantsForProduct(String productName) {
    return productsWithVariants[productName];
  }

  /// Create ProductModel list for initialization
  static List<ProductModel> createDefaultProducts() {
    List<ProductModel> products = [];
    DateTime now = DateTime.now();

    // Add simple products (no variants)
    for (String productName in simpleProducts) {
      products.add(ProductModel(
        id: productName.toLowerCase().replaceAll(' ', '_').replaceAll('(', '').replaceAll(')', '').replaceAll('×', 'x'),
        name: productName,
        category: 'Door Products',
        active: true,
        hasVariants: false,
        variants: null,
        createdAt: now,
      ));
    }

    // Add products with variants
    productsWithVariants.forEach((productName, variantNames) {
      List<VariantModel> variants = variantNames.map((variantName) {
        return VariantModel(
          id: variantName.toLowerCase().replaceAll(' ', '_'),
          name: variantName,
          active: true,
        );
      }).toList();

      products.add(ProductModel(
        id: productName.toLowerCase().replaceAll(' ', '_').replaceAll('(', '').replaceAll(')', '').replaceAll('×', 'x'),
        name: productName,
        category: 'Door Products',
        active: true,
        hasVariants: true,
        variants: variants,
        createdAt: now,
      ));
    });

    return products;
  }
}
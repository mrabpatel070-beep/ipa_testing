import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get products for a company
  Future<List<ProductModel>> getProducts(String companyId) async {
    try {
      final snapshot =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('products')
              .orderBy('name')
              .get();

      return snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error fetching products: $e');
      return [];
    }
  }

  /// Add new product
  Future<Map<String, dynamic>> addProduct({
    required String companyId,
    required String name,
    String category = 'Door Products',
    bool hasVariants = false,
    List<String>? initialVariantNames,
  }) async {
    try {
      final productRef =
          _firestore
              .collection('companies')
              .doc(companyId)
              .collection('products')
              .doc();

      // Convert variant names to VariantModel objects
      List<VariantModel>? variants;
      if (hasVariants &&
          initialVariantNames != null &&
          initialVariantNames.isNotEmpty) {
        variants =
            initialVariantNames.map((variantName) {
              return VariantModel(
                id: variantName.toLowerCase().replaceAll(' ', '_'),
                name: variantName,
                active: true,
              );
            }).toList();
      }

      final product = ProductModel(
        id: productRef.id,
        name: name,
        category: category,
        active: true,
        hasVariants: hasVariants,
        variants: variants,
        createdAt: DateTime.now(),
      );

      await productRef.set(product.toMap());

      return {
        'success': true,
        'message': 'Product added successfully',
        'productId': productRef.id,
      };
    } catch (e) {
      print('Error adding product: $e');
      return {'success': false, 'message': 'Failed to add product'};
    }
  }

  /// Update product name
  Future<Map<String, dynamic>> updateProductName({
    required String companyId,
    required String productId,
    required String newName,
  }) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId)
          .update({'name': newName});

      return {'success': true, 'message': 'Product name updated'};
    } catch (e) {
      print('Error updating product: $e');
      return {'success': false, 'message': 'Failed to update product'};
    }
  }

  /// Delete product
  Future<Map<String, dynamic>> deleteProduct({
    required String companyId,
    required String productId,
  }) async {
    try {
      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId)
          .delete();

      return {'success': true, 'message': 'Product deleted successfully'};
    } catch (e) {
      print('Error deleting product: $e');
      return {'success': false, 'message': 'Failed to delete product'};
    }
  }

  /// Add variant to product
  Future<Map<String, dynamic>> addVariant({
    required String companyId,
    required String productId,
    required String variantName,
  }) async {
    try {
      // Get current product
      final doc =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('products')
              .doc(productId)
              .get();

      if (!doc.exists) {
        return {'success': false, 'message': 'Product not found'};
      }

      final product = ProductModel.fromMap(doc.data()!, doc.id);

      // Create new variant
      final newVariant = VariantModel(
        id: variantName.toLowerCase().replaceAll(' ', '_'),
        name: variantName,
        active: true,
      );

      // Add to existing variants
      final updatedVariants = [...?product.variants, newVariant];

      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId)
          .update({
            'variants': updatedVariants.map((v) => v.toMap()).toList(),
            'hasVariants': true,
          });

      return {'success': true, 'message': 'Variant added successfully'};
    } catch (e) {
      print('Error adding variant: $e');
      return {'success': false, 'message': 'Failed to add variant'};
    }
  }

  /// Delete variant from product
  Future<Map<String, dynamic>> deleteVariant({
    required String companyId,
    required String productId,
    required String variantId,
  }) async {
    try {
      // Get current product
      final doc =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('products')
              .doc(productId)
              .get();

      if (!doc.exists) {
        return {'success': false, 'message': 'Product not found'};
      }

      final product = ProductModel.fromMap(doc.data()!, doc.id);

      // Remove variant
      final updatedVariants =
          product.variants?.where((v) => v.id != variantId).toList() ?? [];

      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId)
          .update({'variants': updatedVariants.map((v) => v.toMap()).toList()});

      return {'success': true, 'message': 'Variant deleted successfully'};
    } catch (e) {
      print('Error deleting variant: $e');
      return {'success': false, 'message': 'Failed to delete variant'};
    }
  }

  /// Update variant name
  Future<Map<String, dynamic>> updateVariantName({
    required String companyId,
    required String productId,
    required String variantId,
    required String newName,
  }) async {
    try {
      // Get current product
      final doc =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('products')
              .doc(productId)
              .get();

      if (!doc.exists) {
        return {'success': false, 'message': 'Product not found'};
      }

      final product = ProductModel.fromMap(doc.data()!, doc.id);

      // Update variant
      final updatedVariants =
          product.variants?.map((v) {
            if (v.id == variantId) {
              return VariantModel(id: v.id, name: newName, active: v.active);
            }
            return v;
          }).toList();

      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId)
          .update({
            'variants': updatedVariants?.map((v) => v.toMap()).toList(),
          });

      return {'success': true, 'message': 'Variant updated successfully'};
    } catch (e) {
      print('Error updating variant: $e');
      return {'success': false, 'message': 'Failed to update variant'};
    }
  }

  /// Toggle variant active status
  Future<Map<String, dynamic>> toggleVariantStatus({
    required String companyId,
    required String productId,
    required String variantId,
  }) async {
    try {
      // Get current product
      final doc =
          await _firestore
              .collection('companies')
              .doc(companyId)
              .collection('products')
              .doc(productId)
              .get();

      if (!doc.exists) {
        return {'success': false, 'message': 'Product not found'};
      }

      final product = ProductModel.fromMap(doc.data()!, doc.id);

      // Toggle variant status
      final updatedVariants =
          product.variants?.map((v) {
            if (v.id == variantId) {
              return VariantModel(id: v.id, name: v.name, active: !v.active);
            }
            return v;
          }).toList();

      await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId)
          .update({
            'variants': updatedVariants?.map((v) => v.toMap()).toList(),
          });

      return {'success': true, 'message': 'Variant status updated'};
    } catch (e) {
      print('Error toggling variant: $e');
      return {'success': false, 'message': 'Failed to update variant'};
    }
  }
}

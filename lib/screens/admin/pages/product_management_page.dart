import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../config/colors.dart';
import '../../../models/product_model.dart';
import '../../../providers/lead_provider.dart';
import '../../../services/firestore_service.dart';
import '../../../widgets/custom_text_field.dart';

/// 📦 PRODUCT MANAGEMENT PAGE
/// Full-featured product and variant management
class ProductManagementPage extends StatefulWidget {
  final String companyId;

  const ProductManagementPage({super.key, required this.companyId});

  @override
  State<ProductManagementPage> createState() => _ProductManagementPageState();
}

class _ProductManagementPageState extends State<ProductManagementPage> {
  final FirestoreService _firestoreService = FirestoreService();
  // Brand Orange (Unified Theme)
  final Color primaryColor = const Color(0xFFFF6D00);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Page Header
          _buildPageHeader(theme, isDark),
          const SizedBox(height: 24),

          // Product List
          Expanded(child: _buildProductList(theme, isDark)),
        ],
      ),
    );
  }

  Widget _buildPageHeader(ThemeData theme, bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmall = constraints.maxWidth < 600;

        if (isSmall) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Product Catalog',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage your products and variants',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _showAddProductDialog(widget.companyId, theme),
                icon: const Icon(Icons.add, size: 20),
                label: Text(
                  'Add Product',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Product Catalog',
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your products and variants',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: () => _showAddProductDialog(widget.companyId, theme),
              icon: const Icon(Icons.add, size: 20),
              label: Text(
                'Add Product',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 2,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProductList(ThemeData theme, bool isDark) {
    return StreamBuilder<List<ProductModel>>(
      stream: _firestoreService.getProductsStream(widget.companyId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: primaryColor));
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading products',
              style: GoogleFonts.outfit(color: theme.colorScheme.error),
            ),
          );
        }

        final products = snapshot.data ?? [];

        if (products.isEmpty) {
          return _buildEmptyState(theme);
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 20),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return _buildProductCard(product, widget.companyId, theme, isDark);
          },
        );
      },
    );
  }

  Widget _buildProductCard(
    ProductModel product,
    String companyId,
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          childrenPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color:
                  product.active
                      ? primaryColor.withOpacity(0.1)
                      : theme.disabledColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              product.active ? Icons.inventory_2 : Icons.inventory_2_outlined,
              color: product.active ? primaryColor : theme.disabledColor,
              size: 24,
            ),
          ),
          title: Text(
            product.name,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: theme.colorScheme.onSurface,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                product.category,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
              ),
              if (product.hasVariants)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(Icons.style, size: 12, color: primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        '${product.variants?.length ?? 0} variants',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          trailing: _buildPopupMenu(product, companyId, theme),
          children: [
            if (product.hasVariants && product.variants != null) ...[
              Divider(color: theme.dividerColor.withOpacity(0.1), height: 1),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'VARIANTS',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                      letterSpacing: 1,
                    ),
                  ),
                  TextButton.icon(
                    onPressed:
                        () => _showAddVariantDialog(product, companyId, theme),
                    icon: Icon(Icons.add, size: 16, color: primaryColor),
                    label: Text(
                      'Add Variant',
                      style: GoogleFonts.outfit(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 0),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...product.variants!.map(
                (variant) => _buildVariantItem(
                  product,
                  variant,
                  companyId,
                  theme,
                  isDark,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVariantItem(
    ProductModel product,
    VariantModel variant,
    String companyId,
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color:
                variant.active ? const Color(0xFF10B981) : theme.disabledColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              variant.name,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          InkWell(
            onTap:
                () =>
                    _showEditVariantDialog(product, variant, companyId, theme),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(Icons.edit, size: 18, color: primaryColor),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () => _deleteVariant(product, variant, companyId),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                Icons.delete_outline,
                size: 18,
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopupMenu(
    ProductModel product,
    String companyId,
    ThemeData theme,
  ) {
    return PopupMenuButton(
      icon: Icon(
        Icons.more_vert,
        color: theme.colorScheme.onSurface.withOpacity(0.6),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder:
          (context) => [
            PopupMenuItem(
              child: Row(
                children: [
                  Icon(
                    Icons.edit,
                    size: 18,
                    color: theme.colorScheme.onSurface,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Edit',
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              onTap:
                  () => Future.delayed(
                    Duration.zero,
                    () => _showEditProductDialog(product, companyId, theme),
                  ),
            ),
            PopupMenuItem(
              child: Row(
                children: [
                  Icon(
                    product.active ? Icons.visibility_off : Icons.visibility,
                    size: 18,
                    color: const Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    product.active ? 'Deactivate' : 'Activate',
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              onTap: () => _toggleProductStatus(product, companyId),
            ),
            PopupMenuItem(
              child: Row(
                children: [
                  Icon(Icons.delete, size: 18, color: theme.colorScheme.error),
                  const SizedBox(width: 12),
                  Text(
                    'Delete',
                    style: GoogleFonts.outfit(color: theme.colorScheme.error),
                  ),
                ],
              ),
              onTap:
                  () => Future.delayed(
                    Duration.zero,
                    () => _showDeleteConfirmation(product, companyId, theme),
                  ),
            ),
          ],
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 80,
            color: theme.disabledColor.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No Products Yet',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first product to get started',
            style: GoogleFonts.outfit(
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== DIALOGS ====================

  void _showAddProductDialog(String companyId, ThemeData theme) {
    final nameController = TextEditingController();
    final categoryController = TextEditingController(text: 'Door Products');
    bool hasVariants = false;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: Text(
                    'Add New Product',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CustomTextField(
                          controller: nameController,
                          label: 'Product Name',
                          prefixIcon: Icons.inventory_2,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          controller: categoryController,
                          label: 'Category',
                          prefixIcon: Icons.category,
                        ),
                        const SizedBox(height: 16),
                        CheckboxListTile(
                          title: Text(
                            'Has Variants',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Enable if product has sub-products',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.6,
                              ),
                            ),
                          ),
                          value: hasVariants,
                          onChanged:
                              (val) => setDialogState(
                                () => hasVariants = val ?? false,
                              ),
                          activeColor: primaryColor,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.outfit(color: Colors.grey),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);
                        final leadProvider = context.read<LeadProvider>();

                        if (nameController.text.trim().isEmpty) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Product name required',
                                style: GoogleFonts.outfit(),
                              ),
                              backgroundColor: AppColors.error,
                            ),
                          );
                          return;
                        }

                        final newProduct = ProductModel(
                          id: nameController.text.toLowerCase().replaceAll(
                            ' ',
                            '_',
                          ),
                          name: nameController.text.trim(),
                          category: categoryController.text.trim(),
                          active: true,
                          hasVariants: hasVariants,
                          variants: hasVariants ? [] : null,
                          createdAt: DateTime.now(),
                        );

                        final result = await _firestoreService.addProduct(
                          companyId: companyId,
                          product: newProduct,
                        );

                        if (navigator.mounted) navigator.pop();

                        if (result['success']) {
                          leadProvider.loadProducts(companyId);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Product Added',
                                style: GoogleFonts.outfit(),
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        } else {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                result['message'],
                                style: GoogleFonts.outfit(),
                              ),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Add Product',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
          ),
    );
  }

  void _showEditProductDialog(
    ProductModel product,
    String companyId,
    ThemeData theme,
  ) {
    final nameController = TextEditingController(text: product.name);
    final categoryController = TextEditingController(text: product.category);

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Edit Product',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: nameController,
                  label: 'Product Name',
                  prefixIcon: Icons.edit,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: categoryController,
                  label: 'Category',
                  prefixIcon: Icons.category,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.outfit(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  final leadProvider = context.read<LeadProvider>();

                  final updated = product.copyWith(
                    name: nameController.text.trim(),
                    category: categoryController.text.trim(),
                  );
                  final result = await _firestoreService.updateProduct(
                    companyId: companyId,
                    product: updated,
                  );

                  if (navigator.mounted) navigator.pop();

                  if (result['success']) {
                    leadProvider.loadProducts(companyId);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Product Updated',
                          style: GoogleFonts.outfit(),
                        ),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Update',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  void _showAddVariantDialog(
    ProductModel product,
    String companyId,
    ThemeData theme,
  ) {
    final variantController = TextEditingController();
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Add Variant',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            content: CustomTextField(
              controller: variantController,
              label: 'Name',
              hint: 'e.g. Texture, Digital',
              prefixIcon: Icons.style,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.outfit(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  final leadProvider = context.read<LeadProvider>();

                  if (variantController.text.trim().isEmpty) return;
                  final newVariant = VariantModel(
                    id: variantController.text.toLowerCase().replaceAll(
                      ' ',
                      '_',
                    ),
                    name: variantController.text.trim(),
                    active: true,
                  );
                  final List<VariantModel> updatedVariants = [
                    ...(product.variants ?? []),
                    newVariant,
                  ];
                  final updatedProduct = product.copyWith(
                    variants: updatedVariants,
                  );

                  final result = await _firestoreService.updateProduct(
                    companyId: companyId,
                    product: updatedProduct,
                  );

                  if (navigator.mounted) navigator.pop();

                  if (result['success']) {
                    leadProvider.loadProducts(companyId);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Variant Added',
                          style: GoogleFonts.outfit(),
                        ),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Add',
                  style: GoogleFonts.outfit(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  void _showEditVariantDialog(
    ProductModel product,
    VariantModel variant,
    String companyId,
    ThemeData theme,
  ) {
    final variantController = TextEditingController(text: variant.name);
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Edit Variant',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            content: CustomTextField(
              controller: variantController,
              label: 'Name',
              prefixIcon: Icons.style,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.outfit(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  final leadProvider = context.read<LeadProvider>();

                  if (variantController.text.trim().isEmpty) return;
                  if (variantController.text.trim() == variant.name) {
                    navigator.pop();
                    return;
                  }

                  final updatedVariants =
                      product.variants!.map((v) {
                        if (v.id == variant.id) {
                          return VariantModel(
                            id: v.id,
                            name: variantController.text.trim(),
                            active: v.active,
                          );
                        }
                        return v;
                      }).toList();

                  final updatedProduct = product.copyWith(
                    variants: updatedVariants,
                  );
                  final result = await _firestoreService.updateProduct(
                    companyId: companyId,
                    product: updatedProduct,
                  );

                  if (navigator.mounted) navigator.pop();

                  if (result['success']) {
                    leadProvider.loadProducts(companyId);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Variant Updated',
                          style: GoogleFonts.outfit(),
                        ),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Update',
                  style: GoogleFonts.outfit(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  void _showDeleteConfirmation(
    ProductModel product,
    String companyId,
    ThemeData theme,
  ) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Delete Product',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            content: Text(
              'Are you sure you want to delete "${product.name}"?',
              style: GoogleFonts.outfit(color: theme.colorScheme.onSurface),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.outfit(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  final leadProvider = context.read<LeadProvider>();

                  final result = await _firestoreService.deleteProduct(
                    companyId: companyId,
                    productId: product.id,
                  );

                  if (navigator.mounted) navigator.pop();

                  if (result['success']) {
                    leadProvider.loadProducts(companyId);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Product Deleted',
                          style: GoogleFonts.outfit(),
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Delete',
                  style: GoogleFonts.outfit(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _toggleProductStatus(
    ProductModel product,
    String companyId,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final leadProvider = context.read<LeadProvider>();

    final updated = product.copyWith(active: !product.active);
    final result = await _firestoreService.updateProduct(
      companyId: companyId,
      product: updated,
    );

    if (result['success']) {
      leadProvider.loadProducts(companyId);
      messenger.showSnackBar(
        SnackBar(content: Text(result['message'], style: GoogleFonts.outfit())),
      );
    }
  }

  Future<void> _deleteVariant(
    ProductModel product,
    VariantModel variant,
    String companyId,
  ) async {
    final leadProvider = context.read<LeadProvider>();

    final updatedVariants =
        product.variants!.where((v) => v.id != variant.id).toList();
    final updatedProduct = product.copyWith(variants: updatedVariants);
    final result = await _firestoreService.updateProduct(
      companyId: companyId,
      product: updatedProduct,
    );

    if (result['success']) {
      leadProvider.loadProducts(companyId);
    }
  }
}

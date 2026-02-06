import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/colors.dart';
import '../../models/product_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/custom_text_field.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authProvider = context.watch<AuthProvider>();

    final user = authProvider.currentUser;

    if (user == null || !user.isAdmin) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Access Denied',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildCommmandCenterHeader(isDark),

          // Use StreamBuilder for Real-Time Updates (Cache Fix)
          StreamBuilder<List<ProductModel>>(
            stream: _firestoreService.getProductsStream(user.companyId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFFFF6D00)),
                  ),
                );
              }

              if (snapshot.hasError) {
                return SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'Error loading products',
                      style: GoogleFonts.outfit(color: theme.colorScheme.error),
                    ),
                  ),
                );
              }

              final products = snapshot.data ?? [];

              if (products.isEmpty) {
                return _buildEmptyState(theme);
              }

              return SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final product = products[index];
                    return _buildProductCard(
                      product,
                      user.companyId,
                      theme,
                      isDark,
                    );
                  }, childCount: products.length),
                ),
              );
            },
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddProductDialog(user.companyId, theme),
        backgroundColor: const Color(0xFFFF6D00),
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Add Product',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCommmandCenterHeader(bool isDark) {
    return SliverAppBar(
      expandedHeight: 160.0,
      floating: true,
      pinned: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Deep Dark Base
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors:
                      isDark
                          ? [const Color(0xFF141414), const Color(0xFF0F0F0F)]
                          : [const Color(0xFF2C2C2C), const Color(0xFF1A1A1A)],
                ),
              ),
            ),
            // Subtle Glow Orb (Top Right)
            Positioned(
              top: -50,
              right: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF6D00).withValues(alpha: 0.15),
                ),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),
          ],
        ),
        title: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Product Management',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 24,
                shadows: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            Text(
              'Catalog & Inventory',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        centerTitle: false,
        titlePadding: const EdgeInsets.only(left: 20, bottom: 20),
      ),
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
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color:
                product.active
                    ? const Color(0xFFFF6D00).withValues(alpha: 0.1)
                    : theme.disabledColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            product.active ? Icons.inventory_2 : Icons.inventory_2_outlined,
            color:
                product.active ? const Color(0xFFFF6D00) : theme.disabledColor,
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
            Text(
              product.category,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            if (product.hasVariants)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(Icons.style, size: 12, color: const Color(0xFFFF6D00)),
                    const SizedBox(width: 4),
                    Text(
                      '${product.variants?.length ?? 0} variants',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: const Color(0xFFFF6D00),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Divider(color: theme.dividerColor.withValues(alpha: 0.1)),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'VARIANTS',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.5,
                          ),
                          letterSpacing: 1,
                        ),
                      ),
                      TextButton.icon(
                        onPressed:
                            () => _showAddVariantDialog(
                              product,
                              companyId,
                              theme,
                            ),
                        icon: const Icon(
                          Icons.add,
                          size: 16,
                          color: Color(0xFFFF6D00),
                        ),
                        label: Text(
                          'Add Variant',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFFFF6D00),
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
                    (variant) =>
                        _buildVariantItem(product, variant, companyId, theme),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVariantItem(
    ProductModel product,
    VariantModel variant,
    String companyId,
    ThemeData theme,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color: variant.active ? Colors.green : theme.disabledColor,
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
              child: Icon(
                Icons.edit,
                size: 18,
                color: theme.colorScheme.primary,
              ),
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
            backgroundColor: theme.cardColor,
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
                  backgroundColor: const Color(0xFFFF6D00),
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

  Widget _buildPopupMenu(
    ProductModel product,
    String companyId,
    ThemeData theme,
  ) {
    return PopupMenuButton(
      icon: Icon(
        Icons.more_vert,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
      ),
      color: theme.cardColor,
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
                    color: const Color(0xFFFF6D00),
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
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 80,
              color: theme.disabledColor.withValues(alpha: 0.2),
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
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Dialogs ---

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
                  backgroundColor: theme.cardColor,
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
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                          value: hasVariants,
                          onChanged:
                              (val) => setDialogState(
                                () => hasVariants = val ?? false,
                              ),
                          activeColor: const Color(0xFFFF6D00),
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
                        backgroundColor: const Color(0xFFFF6D00),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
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
            backgroundColor: theme.cardColor,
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
                  backgroundColor: const Color(0xFFFF6D00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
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
            backgroundColor: theme.cardColor,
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
                  backgroundColor: const Color(0xFFFF6D00),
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

  void _showDeleteConfirmation(
    ProductModel product,
    String companyId,
    ThemeData theme,
  ) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: theme.cardColor,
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

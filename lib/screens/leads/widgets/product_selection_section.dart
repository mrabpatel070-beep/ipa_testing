import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../models/lead_model.dart';
import '../../../../models/product_model.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../widgets/priority_badge.dart'; // Assume this exists or use standard mapping

class ProductSelectionSection extends StatelessWidget {
  final String selectedBusinessType;
  final List<ProductModel> products;
  final Map<String, String?> selectedProducts;
  final Set<String> expandedProducts;
  final String selectedInterestLevel;
  final Function(String) onBusinessTypeChanged;
  final Function(String, bool) onProductFlagged; // product Name, isSelected
  final Function(String, String?) onVariantSelected;
  final Function(String) onProductExpandToggle;
  final Function(String) onInterestLevelChanged;

  const ProductSelectionSection({
    super.key,
    required this.selectedBusinessType,
    required this.products,
    required this.selectedProducts,
    required this.expandedProducts,
    required this.selectedInterestLevel,
    required this.onBusinessTypeChanged,
    required this.onProductFlagged,
    required this.onVariantSelected,
    required this.onProductExpandToggle,
    required this.onInterestLevelChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBusinessTypeSelector(context),
        const SizedBox(height: 24),
        _buildInterestLevelSelector(context),
        const SizedBox(height: 24),
        _buildProductList(context),
      ],
    );
  }

  Widget _buildBusinessTypeSelector(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Business Type', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              BusinessType.all.map((type) {
                final isSelected = selectedBusinessType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: isSelected,
                  onSelected: (_) => onBusinessTypeChanged(type),
                  selectedColor: BusinessType.getColor(
                    type,
                  ).withValues(alpha: 0.2),
                  labelStyle: GoogleFonts.outfit(
                    color:
                        isSelected
                            ? BusinessType.getColor(type)
                            : theme.colorScheme.onSurface,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  backgroundColor: theme.cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color:
                          isSelected
                              ? BusinessType.getColor(type)
                              : Colors.grey.withValues(alpha: 0.3),
                    ),
                  ),
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildInterestLevelSelector(BuildContext context) {
    final theme = Theme.of(context);
    final levels = [
      'Hot',
      'Warm',
      'Cold',
      'Potential',
    ]; // Define logically or import constants

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Interest Level', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children:
              levels.map((level) {
                final isSelected = selectedInterestLevel == level;
                Color color;
                switch (level) {
                  case 'Hot':
                    color = Colors.red;
                    break;
                  case 'Warm':
                    color = Colors.orange;
                    break;
                  case 'Cold':
                    color = Colors.blue;
                    break;
                  default:
                    color = Colors.green;
                }

                return ChoiceChip(
                  label: Text(level),
                  selected: isSelected,
                  onSelected: (_) => onInterestLevelChanged(level),
                  selectedColor: color.withValues(alpha: 0.2),
                  labelStyle: GoogleFonts.outfit(
                    color: isSelected ? color : theme.colorScheme.onSurface,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  backgroundColor: theme.cardColor,
                  side: BorderSide(
                    color:
                        isSelected ? color : Colors.grey.withValues(alpha: 0.3),
                  ),
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildProductList(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Interested Products', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            final isSelected = selectedProducts.containsKey(product.name);
            final isExpanded = expandedProducts.contains(product.name);

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: theme.cardColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color:
                      isSelected
                          ? theme.colorScheme.primary
                          : Colors.grey.withValues(alpha: 0.1),
                ),
              ),
              child: Column(
                children: [
                  CheckboxListTile(
                    value: isSelected,
                    onChanged: (val) {
                      onProductFlagged(product.name, val ?? false);
                      // Auto expand if selected and has variants
                      if ((val ?? false) && product.hasVariants) {
                        if (!expandedProducts.contains(product.name)) {
                          onProductExpandToggle(product.name);
                        }
                      }
                    },
                    title: Text(
                      product.name,
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w500),
                    ),
                    activeColor: theme.colorScheme.primary,
                    secondary:
                        product.hasVariants
                            ? IconButton(
                              icon: Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                              ),
                              onPressed:
                                  () => onProductExpandToggle(product.name),
                            )
                            : null,
                  ),
                  if (isExpanded && product.hasVariants)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            product.variants!.map((variant) {
                              final currentVariant =
                                  selectedProducts[product.name];
                              final isVariantSelected =
                                  currentVariant == variant.name;
                              return ChoiceChip(
                                label: Text(variant.name),
                                selected: isVariantSelected,
                                onSelected: (selected) {
                                  if (selected) {
                                    onVariantSelected(
                                      product.name,
                                      variant.name,
                                    );
                                    // Ensure parent is selected
                                    if (!selectedProducts.containsKey(
                                      product.name,
                                    )) {
                                      onProductFlagged(product.name, true);
                                    }
                                  }
                                },
                                selectedColor: theme.colorScheme.primary
                                    .withValues(alpha: 0.2),
                                labelStyle: TextStyle(
                                  color:
                                      isVariantSelected
                                          ? theme.colorScheme.primary
                                          : null,
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

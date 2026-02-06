import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/product_service.dart';

/// Dialog to add a new product
class AddProductDialog extends StatefulWidget {
  final String companyId;

  const AddProductDialog({super.key, required this.companyId});

  @override
  State<AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<AddProductDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _variantsController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _variantsController.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    // Parse variants (comma-separated)
    final variants =
        _variantsController.text
            .split(',')
            .map((v) => v.trim())
            .where((v) => v.isNotEmpty)
            .toList();

    final result = await ProductService().addProduct(
      companyId: widget.companyId,
      name: _nameController.text.trim(),
      category: 'Door Products',
      hasVariants: variants.isNotEmpty,
      initialVariantNames: variants.isEmpty ? null : variants,
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (result['success']) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Add New Product',
        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Product Name',
                hintText: 'e.g., Cement',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter product name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _variantsController,
              decoration: const InputDecoration(
                labelText: 'Variants (optional)',
                hintText: '50kg, 25kg, 10kg',
                helperText: 'Separate multiple variants with commas',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _addProduct,
          child:
              _isLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Text('Add Product'),
        ),
      ],
    );
  }
}

/// Dialog to add a variant to existing product
class AddVariantDialog extends StatefulWidget {
  final String companyId;
  final String productId;
  final String productName;

  const AddVariantDialog({
    super.key,
    required this.companyId,
    required this.productId,
    required this.productName,
  });

  @override
  State<AddVariantDialog> createState() => _AddVariantDialogState();
}

class _AddVariantDialogState extends State<AddVariantDialog> {
  final _controller = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addVariant() async {
    if (_controller.text.trim().isEmpty) return;

    setState(() => _isLoading = true);

    final result = await ProductService().addVariant(
      companyId: widget.companyId,
      productId: widget.productId,
      variantName: _controller.text.trim(),
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (result['success']) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Add Variant to ${widget.productName}',
        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
      ),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'Variant Name',
          hintText: 'e.g., 50kg',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _addVariant,
          child:
              _isLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Text('Add'),
        ),
      ],
    );
  }
}

/// Dialog to edit product or variant name
class EditNameDialog extends StatefulWidget {
  final String companyId;
  final String productId;
  final String currentName;
  final String? variantToEdit; // null if editing product name
  final String title;

  const EditNameDialog({
    super.key,
    required this.companyId,
    required this.productId,
    required this.currentName,
    this.variantToEdit,
    required this.title,
  });

  @override
  State<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<EditNameDialog> {
  late final TextEditingController _controller;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_controller.text.trim().isEmpty ||
        _controller.text.trim() == widget.currentName) {
      return;
    }

    setState(() => _isLoading = true);

    final result =
        widget.variantToEdit == null
            ? await ProductService().updateProductName(
              companyId: widget.companyId,
              productId: widget.productId,
              newName: _controller.text.trim(),
            )
            : await ProductService().updateVariantName(
              companyId: widget.companyId,
              productId: widget.productId,
              variantId: widget.variantToEdit!.toLowerCase().replaceAll(
                ' ',
                '_',
              ),
              newName: _controller.text.trim(),
            );

    if (mounted) {
      setState(() => _isLoading = false);

      if (result['success']) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.title,
        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
      ),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'Name',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _save,
          child:
              _isLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Text('Save'),
        ),
      ],
    );
  }
}

/// Confirmation dialog for deletion
Future<bool> showDeleteConfirmation(
  BuildContext context,
  String title,
  String message,
) async {
  return await showDialog<bool>(
        context: context,
        builder:
            (context) => AlertDialog(
              title: Text(
                title,
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              ),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Delete'),
                ),
              ],
            ),
      ) ??
      false;
}

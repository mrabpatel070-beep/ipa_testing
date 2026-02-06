import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_dimens.dart';

class VisitingCardUploadSection extends StatelessWidget {
  final File? imageFile;
  final String? imageUrl;
  final bool isUploading;
  final double uploadProgress;
  final VoidCallback onUploadTap;

  const VisitingCardUploadSection({
    super.key,
    required this.imageFile,
    required this.imageUrl,
    required this.isUploading,
    required this.uploadProgress,
    required this.onUploadTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Visiting Card (Optional)', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: isUploading ? null : onUploadTap,
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(AppDimens.radiusM),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
            ),
            child: _buildContent(theme),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(ThemeData theme) {
    if (isUploading) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(value: uploadProgress),
          const SizedBox(height: 12),
          Text('Uploading... ${(uploadProgress * 100).toInt()}%'),
        ],
      );
    }

    if (imageFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppDimens.radiusM),
        child: Image.file(
          imageFile!,
          fit: BoxFit.cover,
          width: double.infinity,
        ),
      );
    }

    if (imageUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppDimens.radiusM),
        child: Image.network(
          imageUrl!,
          fit: BoxFit.cover,
          width: double.infinity,
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.camera_alt_rounded,
          size: 40,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 8),
        const Text('Tap to Scan Visiting Card'),
      ],
    );
  }
}

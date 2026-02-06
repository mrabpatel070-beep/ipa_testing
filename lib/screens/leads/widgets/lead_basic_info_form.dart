import 'package:flutter/material.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../core/responsiveness/screen_utils.dart';
import '../../../core/theme/app_dimens.dart';

class LeadBasicInfoForm extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController companyController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final FocusNode nameFocusNode;
  final FocusNode companyFocusNode;
  final FocusNode phoneFocusNode;
  final FocusNode emailFocusNode;

  const LeadBasicInfoForm({
    super.key,
    required this.nameController,
    required this.companyController,
    required this.phoneController,
    required this.emailController,
    required this.nameFocusNode,
    required this.companyFocusNode,
    required this.phoneFocusNode,
    required this.emailFocusNode,
  });

  @override
  Widget build(BuildContext context) {
    bool isWide =
        ScreenUtils.isTablet(context) || ScreenUtils.isDesktop(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRowOrColumn(
          isWide,
          children: [
            Expanded(
              flex: isWide ? 1 : 0,
              child: CustomTextField(
                controller: nameController,
                focusNode: nameFocusNode,
                label: 'Contact Name',
                hint: 'Enter full name',
                prefixIcon: Icons.person_outline_rounded,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter name';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => companyFocusNode.requestFocus(),
              ),
            ),
            if (isWide) const SizedBox(width: 16),
            if (!isWide) const SizedBox(height: 16),
            Expanded(
              flex: isWide ? 1 : 0,
              child: CustomTextField(
                controller: companyController,
                focusNode: companyFocusNode,
                label: 'Company Name',
                hint: 'Enter company/shop name',
                prefixIcon: Icons.business_rounded,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter company name';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => phoneFocusNode.requestFocus(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildRowOrColumn(
          isWide,
          children: [
            Expanded(
              flex: isWide ? 1 : 0,
              child: CustomTextField(
                controller: phoneController,
                focusNode: phoneFocusNode,
                label: 'Phone Number',
                hint: 'Enter 10-digit number',
                prefixIcon: Icons.phone_rounded,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter phone number';
                  }
                  if (value.length != 10) {
                    return 'Enter valid 10-digit number';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => emailFocusNode.requestFocus(),
              ),
            ),
            if (isWide) const SizedBox(width: 16),
            if (!isWide) const SizedBox(height: 16),
            Expanded(
              flex: isWide ? 1 : 0,
              child: CustomTextField(
                controller: emailController,
                focusNode: emailFocusNode,
                label: 'Email (Optional)',
                hint: 'Enter email address',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final emailRegex = RegExp(
                      r'^[a-zA-Z0-9.]+@[a-zA-Z0-9]+\.[a-zA-Z]+',
                    );
                    if (!emailRegex.hasMatch(value)) {
                      return 'Enter valid email';
                    }
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRowOrColumn(bool isWide, {required List<Widget> children}) {
    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
    }
    return Column(children: children);
  }
}

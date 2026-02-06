import 'package:flutter/material.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../core/responsiveness/screen_utils.dart';

class LeadLocationForm extends StatelessWidget {
  final TextEditingController cityController;
  final TextEditingController stateController;
  final FocusNode cityFocusNode;
  final FocusNode stateFocusNode;
  final VoidCallback onCityTap;

  const LeadLocationForm({
    super.key,
    required this.cityController,
    required this.stateController,
    required this.cityFocusNode,
    required this.stateFocusNode,
    required this.onCityTap,
  });

  @override
  Widget build(BuildContext context) {
    bool isWide =
        ScreenUtils.isTablet(context) || ScreenUtils.isDesktop(context);

    return _buildRowOrColumn(
      isWide,
      children: [
        Expanded(
          flex: isWide ? 1 : 0,
          child: GestureDetector(
            onTap: onCityTap,
            child: AbsorbPointer(
              child: CustomTextField(
                controller: cityController,
                focusNode: cityFocusNode,
                label: 'City',
                hint: 'Select City',
                prefixIcon: Icons.location_city_rounded,
                suffixIcon: const Icon(Icons.arrow_drop_down_circle_outlined),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please select city';
                  }
                  return null;
                },
              ),
            ),
          ),
        ),
        if (isWide) const SizedBox(width: 16),
        if (!isWide) const SizedBox(height: 16),
        Expanded(
          flex: isWide ? 1 : 0,
          child: CustomTextField(
            controller: stateController,
            focusNode: stateFocusNode,
            label: 'State',
            hint: 'Auto-filled from city',
            prefixIcon: Icons.map_rounded,
            readOnly: true, // State is auto-filled
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'State is required';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRowOrColumn(bool isWide, {required List<Widget> children}) {
    if (isWide) {
      return Row(children: children);
    }
    return Column(children: children);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Make sure this is imported
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/glass_container.dart';
import '../core/widgets/glass_text_field.dart';
import '../core/widgets/glass_button.dart';
import '../core/constants/indian_locations.dart';

class LeadFormScreen extends StatefulWidget {
  const LeadFormScreen({super.key});

  @override
  State<LeadFormScreen> createState() => _LeadFormScreenState();
}

class _LeadFormScreenState extends State<LeadFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  String? _selectedState;

  @override
  void initState() {
    super.initState();
    // Auto-detect state when city allows it (User types)
    _cityController.addListener(_onCityChanged);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _onCityChanged() {
    final city = _cityController.text;
    if (city.isEmpty) return;

    // Attempt to find state for the entered city
    final state = IndianLocations.getStateForCity(city);
    if (state != null && state != _selectedState) {
      setState(() => _selectedState = state);
    }
  }

  bool _isSubmitting = false;

  void _resetForm() {
    // Clear all text controllers
    _nameController.clear();
    _companyController.clear();
    _emailController.clear();
    _phoneController.clear();
    _cityController.clear();

    // Reset state variable
    setState(() {
      _selectedState = null;
    });

    // Reset form validation state
    _formKey.currentState?.reset();

    // Unfocus any focused fields
    FocusScope.of(context).unfocus();

    // Show success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text('Form reset successfully!')),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.green.shade600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(gradient: AppColors.bgGradient(context)),
          child: SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'New Lead',
                            style: AppTypography.displayLarge.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Capture customer details quickly',
                            style: AppTypography.bodyLarge.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 32),
                          GlassTextField(
                            label: 'Full Name',
                            hint: 'Enter customer name',
                            controller: _nameController,
                            autofocus: true,
                            prefixIcon: const Icon(Icons.person_outline),
                            validator:
                                (v) =>
                                    v?.isEmpty ?? true
                                        ? 'Name is required'
                                        : null,
                            autofillHint:
                                AutofillHints.name, // This is a String constant
                          ),
                          const SizedBox(height: 20),
                          GlassTextField(
                            label: 'Company',
                            hint: 'Company or organization',
                            controller: _companyController,
                            prefixIcon: const Icon(Icons.business_outlined),
                            validator:
                                (v) =>
                                    v?.isEmpty ?? true
                                        ? 'Company is required'
                                        : null,
                            autofillHint:
                                AutofillHints
                                    .organizationName, // Fixed: organizationName instead of organization
                          ),
                          const SizedBox(height: 20),
                          GlassTextField(
                            label: 'Email',
                            hint: 'email@example.com',
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            prefixIcon: const Icon(Icons.email_outlined),
                            validator: (v) {
                              if (v?.isNotEmpty ?? false) {
                                if (!v!.contains('@'))
                                  return 'Invalid email format';
                              }
                              return null;
                            },
                            autofillHint:
                                AutofillHints
                                    .email, // This is a String constant
                          ),
                          const SizedBox(height: 20),
                          GlassTextField(
                            label: 'Phone Number',
                            hint: '+1 234 567 8900',
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            prefixIcon: const Icon(Icons.phone_outlined),
                            autofillHint: AutofillHints.telephoneNumber,
                          ),
                          const SizedBox(height: 20),
                          _buildStateDropdown(),
                          const SizedBox(height: 20),
                          _buildCityField(),
                          const SizedBox(height: 40),
                          GlassButton(
                            label: 'Save Lead',
                            icon: Icons.check,
                            isLoading: _isSubmitting,
                            onPressed: _submitForm,
                          ),
                          const SizedBox(height: 12),
                          GlassButton(
                            label: 'Cancel',
                            variant: ButtonVariant.ghost,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStateDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'State',
          style: AppTypography.labelLarge.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        GlassContainer(
          borderRadius: 16,
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 4,
          ), // Reduced vertical padding
          child: DropdownButtonFormField<String>(
            value: _selectedState,
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              icon: Icon(Icons.map_outlined),
            ),
            hint: Text(
              'Select State',
              style: AppTypography.bodyLarge.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
            dropdownColor: Colors.grey[900], // Dark background for dropdown
            style: AppTypography.bodyLarge.copyWith(
              color: AppColors.textPrimary,
            ),
            icon: const Icon(
              Icons.arrow_drop_down,
              color: AppColors.textPrimary,
            ),
            items:
                IndianLocations.states.map((state) {
                  return DropdownMenuItem(value: state, child: Text(state));
                }).toList(),
            onChanged: (val) {
              setState(() {
                _selectedState = val;
                // If the currently entered city is NOT in the new selected state, clear it?
                // Or let the user decide. Clearing might be annoying if accidental click.
                // Keeping it is safer, but highlighting validity is better.
                // For now, we leave the city text as is.
              });
            },
            validator: (v) => v == null ? 'State is required' : null,
          ),
        ),
      ],
    );
  }

  Widget _buildCityField() {
    return GlassTextField(
      label: 'City',
      hint: 'Select City',
      controller: _cityController,
      prefixIcon: const Icon(Icons.location_city_outlined),
      validator: (v) => v?.isEmpty ?? true ? 'City is required' : null,
      readOnly: true, // Prevent keyboard from opening
      onTap: _showCityPicker, // Open bottom sheet
    );
  }

  void _showCityPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => _CitySearchSheet(
            selectedState: _selectedState,
            onCitySelected: (city) {
              _cityController.text = city;
              // Auto-select state if not selected
              final state = IndianLocations.getStateForCity(city);
              if (state != null) {
                setState(() => _selectedState = state);
              }
              Navigator.pop(context);
            },
          ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return GlassContainer(
      borderRadius: 0,
      customBorderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(24),
        bottomRight: Radius.circular(24),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          IconButton(
            icon: const Icon(
              Icons.clear_all_rounded,
              color: AppColors.textPrimary,
            ),
            tooltip: 'Clear Form',
            onPressed: () {
              showDialog(
                context: context,
                builder:
                    (context) => AlertDialog(
                      title: const Text('Clear Form?'),
                      content: const Text(
                        'Are you sure you want to clear all filled data?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _resetForm();
                          },
                          child: const Text(
                            'Clear',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
              );
            },
          ),
          const Spacer(),
          Text(
            TimeOfDay.now().format(context),
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(seconds: 1)); // Simulate API
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: GlassContainer(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.successAccent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                'Lead saved successfully',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    Navigator.pop(context);
  }
}

class _CitySearchSheet extends StatefulWidget {
  final String? selectedState;
  final ValueChanged<String> onCitySelected;

  const _CitySearchSheet({this.selectedState, required this.onCitySelected});

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  final _searchController = TextEditingController();
  List<String> _filteredCities = [];

  @override
  void initState() {
    super.initState();
    _filterCities('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterCities(String query) {
    setState(() {
      if (widget.selectedState != null) {
        _filteredCities =
            IndianLocations.getCitiesForState(widget.selectedState!)
                .where(
                  (city) => city.toLowerCase().contains(query.toLowerCase()),
                )
                .toList();
      } else {
        _filteredCities =
            IndianLocations.data.values
                .expand((cities) => cities)
                .where(
                  (city) => city.toLowerCase().contains(query.toLowerCase()),
                )
                .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder:
          (_, scrollController) => Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 20,
                  offset: Offset(0, -5),
                ),
              ],
            ),
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: GlassTextField(
                    label: 'Search City',
                    hint: 'Type here to search...',
                    controller: _searchController,
                    prefixIcon: const Icon(Icons.search),
                    onChanged: _filterCities,
                    autofocus: false,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: _filteredCities.length,
                    itemBuilder: (context, index) {
                      final city = _filteredCities[index];
                      return ListTile(
                        title: Text(
                          city,
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        onTap: () => widget.onCitySelected(city),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

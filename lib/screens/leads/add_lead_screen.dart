import 'dart:io';
import 'dart:ui'; // For ImageFilter

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:firebase_storage/firebase_storage.dart'; // For UploadTask
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/lead_model.dart';
import '../../models/product_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../services/storage_service.dart';
import '../../services/followup_scheduler.dart';
import '../../core/constants/indian_locations.dart';
import '../../config/colors.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class AddLeadScreen extends StatefulWidget {
  final LeadModel? existingLead;

  const AddLeadScreen({super.key, this.existingLead});

  @override
  State<AddLeadScreen> createState() => _AddLeadScreenState();
}

class _AddLeadScreenState extends State<AddLeadScreen>
    with AutomaticKeepAliveClientMixin {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _stateController = TextEditingController();
  final _cityController = TextEditingController();
  final _notesController = TextEditingController();
  final _followUpController = TextEditingController();

  // Focus Nodes for Autocomplete
  final _stateFocusNode = FocusNode();
  final _cityFocusNode = FocusNode();

  // Focus Nodes for other fields
  final _nameFocusNode = FocusNode();
  final _companyFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _phoneNumberFocusNode = FocusNode();

  // State
  String _selectedBusinessType = BusinessType.retailer; // Default to retailer
  Map<String, String?> _selectedProductsWithVariants = {};
  DateTime? _selectedFollowUpDate;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 7, minute: 0); // Default 7 AM
  bool _enableReminder = true; // Default to true
  bool _isSubmitting = false;
  bool _productsLoaded = false;

  // New States
  String _selectedInterestLevel = 'Potential'; // Default to Potential (Green)
  File? _visitingCardImage;
  String? _uploadedVisitingCardUrl;
  bool _isUploadingImage = false;
  double _uploadProgress = 0.0;
  UploadTask? _activeUploadTask;

  // New State for independent expansion
  final Set<String> _expandedProducts = {};

  String? _selectedState;

  final StorageService _storageService = StorageService();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // Optimization: Check provided products first
    final leadProvider = context.read<LeadProvider>();
    if (leadProvider.products.isNotEmpty) {
      _productsLoaded = true;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeScreen();
    });

    // Auto-detect state when city changes (User types)
    _cityController.addListener(_onCityChanged);

    // Clear _selectedState when state text is manually erased
    _stateController.addListener(_onStateTextChanged);
  }

  void _onStateTextChanged() {
    // If user manually clears the state text, clear the selected state
    if (_stateController.text.isEmpty && _selectedState != null) {
      setState(() {
        _selectedState = null;
      });
    }
  }

  void _onCityChanged() {
    final city = _cityController.text;
    if (city.isEmpty) return;

    // Attempt to find state for the entered city
    final state = IndianLocations.getStateForCity(city);
    if (state != null && state != _selectedState) {
      print('Auto-detected state: $state for city: $city');
      setState(() {
        _selectedState = state;
        _stateController.text = state;
      });
    }
  }

  Future<void> _initializeScreen() async {
    await _loadProducts();
    if (widget.existingLead != null) {
      _populateExistingLead();
    }
  }

  void _resetForm() {
    // Clear all text controllers
    _nameController.clear();
    _companyController.clear();
    _phoneController.clear();
    _emailController.clear();
    _stateController.clear();
    _cityController.clear();
    _notesController.clear();
    _followUpController.clear();

    // Reset ALL state variables to initial values
    setState(() {
      _selectedBusinessType = BusinessType.retailer;
      _selectedProductsWithVariants = {};
      _selectedFollowUpDate = null;
      _selectedState = null; // Important: clear selected state
      _selectedInterestLevel = 'Potential';
      _visitingCardImage = null;
      _uploadedVisitingCardUrl = null;
      _selectedTime = const TimeOfDay(hour: 7, minute: 0);
      _enableReminder = true;
      _expandedProducts.clear(); // Clear expanded product states
    });

    // Reset form validation state
    _formKey.currentState?.reset();

    // Unfocus any focused fields to hide keyboard
    FocusScope.of(context).unfocus();

    // Force a complete rebuild by triggering initState logic
    _loadProducts();

    // Show confirmation with success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Form reset successfully - Ready for new lead!'),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.green.shade600,
      ),
    );
  }

  Future<void> _loadProducts() async {
    final authProvider = context.read<AuthProvider>();
    final leadProvider = context.read<LeadProvider>();
    final theme = Theme.of(context);

    if (authProvider.currentUser != null) {
      try {
        await leadProvider.loadProducts(authProvider.currentUser!.companyId);
        if (mounted) {
          setState(() => _productsLoaded = true);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _productsLoaded = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to load products: ${e.toString()}'),
              backgroundColor: theme.colorScheme.error,
            ),
          );
        }
      }
    }
  }

  void _populateExistingLead() {
    final lead = widget.existingLead!;
    _nameController.text = lead.name;
    _companyController.text = lead.company;
    _phoneController.text = lead.phone;
    _emailController.text = lead.email ?? '';
    _cityController.text = lead.city;
    // Populate state using exact match or auto-detect from city
    if (lead.state.isNotEmpty) {
      _selectedState = lead.state;
      _stateController.text = lead.state;
    } else {
      final detectedState = IndianLocations.getStateForCity(lead.city);
      _selectedState = detectedState;
      if (detectedState != null) {
        _stateController.text = detectedState;
      }
    }
    _notesController.text = lead.notes;
    // Handle Priority Migration in UI just in case
    if (BusinessType.all.contains(lead.priority)) {
      _selectedBusinessType = lead.priority;
    } else {
      // Ideally handled in Model, but safe fallback
      _selectedBusinessType = BusinessType.other;
    }

    _selectedFollowUpDate = lead.followUpDate;

    // New fields population
    if (lead.interestLevel != null) {
      _selectedInterestLevel = lead.interestLevel!;
    }
    if (lead.visitingCardUrl != null) {
      _uploadedVisitingCardUrl = lead.visitingCardUrl;
    }

    if (_selectedFollowUpDate != null) {
      _followUpController.text = DateFormat(
        'dd/MM/yyyy',
      ).format(_selectedFollowUpDate!);

      // Extract time from followUpDate
      _selectedTime = TimeOfDay.fromDateTime(_selectedFollowUpDate!);
    }

    for (String interest in lead.interests) {
      if (interest.contains(' - ')) {
        var parts = interest.split(' - ');
        _selectedProductsWithVariants[parts[0]] = parts[1];
      } else {
        _selectedProductsWithVariants[interest] = null;
      }
      // Auto expand populated products
      if (interest.contains(' - ')) {
        _expandedProducts.add(interest.split(' - ')[0]);
      } else {
        _expandedProducts.add(interest);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _stateController.dispose();
    _cityController.dispose();
    _notesController.dispose();
    _followUpController.dispose();
    _stateFocusNode.dispose();
    _cityFocusNode.dispose();
    _nameFocusNode.dispose();
    _companyFocusNode.dispose();
    _emailFocusNode.dispose();
    _phoneNumberFocusNode.dispose();
    super.dispose();
  }

  // Image Upload Logic with ML Kit Document Scanner
  Future<void> _pickAndUploadImage() async {
    try {
      // Configure Document Scanner
      final options = DocumentScannerOptions(
        documentFormat: DocumentFormat.jpeg,
        mode: ScannerMode.filter,
        pageLimit: 1,
        isGalleryImport: false, // Force camera for consistent quality
      );

      final documentScanner = DocumentScanner(options: options);
      final result = await documentScanner.scanDocument();

      if (result.images.isNotEmpty) {
        final scannedImageFile = File(result.images.first);

        if (mounted) {
          setState(() {
            _visitingCardImage = scannedImageFile; // Temporary display
            _isUploadingImage = true;
            _uploadProgress = 0.0;
          });
        }

        // Compress Image
        final compressedFile = await _compressImage(scannedImageFile);
        final fileToUpload = compressedFile ?? scannedImageFile;

        // Start Upload directly
        final uploadTask = await _storageService.uploadImageTask(
          fileToUpload,
          folder: 'visiting_cards',
        );

        if (uploadTask != null) {
          setState(() {
            _activeUploadTask = uploadTask;
          });

          // Listen to progress
          uploadTask.snapshotEvents.listen(
                (TaskSnapshot snapshot) {
              if (mounted) {
                setState(() {
                  _uploadProgress =
                      snapshot.bytesTransferred / snapshot.totalBytes;
                });
              }
            },
            onError: (e) {
              if (mounted) {
                setState(() {
                  _isUploadingImage = false;
                  _activeUploadTask = null;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Upload failed: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          );

          // Await completion
          final TaskSnapshot completedSnapshot = await uploadTask;
          final String downloadUrl =
          await completedSnapshot.ref.getDownloadURL();

          if (mounted) {
            setState(() {
              _uploadedVisitingCardUrl = downloadUrl;
              _isUploadingImage = false;
              _activeUploadTask = null;
              // Update local file to the compressed one if available, or scanned one
              _visitingCardImage = fileToUpload;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Visiting card uploaded!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
          _activeUploadTask = null;
        });
        // Handle "canceled" specifically if checking plugin output,
        // but generic error handler is fine for now.
        // The plugin usually throws specific PlatformException on cancel or just returns empty.
        // Checking if it was just a cancellation to avoid error noise:
        if (!e.toString().contains('canceled')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Scanner failed: ${e.toString().replaceAll('Exception: ', '')}',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<File?> _compressImage(File file) async {
    try {
      final filePath = file.absolute.path;
      final lastIndex = filePath.lastIndexOf(RegExp(r'.jp'));
      final splitName = filePath.substring(0, (lastIndex));
      final outPath = '${splitName}_out.jpg';

      var result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        outPath,
        quality: 70, // Adjust quality as needed
        rotate: 0, // Keep original rotation from scanner
      );

      if (result != null) {
        return File(result.path);
      }
      return null;
    } catch (e) {
      print('Compression error: $e');
      return null;
    }
  }

  // Show bottom sheet with all cities
  void _showAllCitiesBottomSheet() {
    // 1. Close any open keyboard first
    FocusScope.of(context).unfocus();

    // 2. Small delay so system keyboard fully closes
    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) _openCityBottomSheet();
    });
  }

  void _openCityBottomSheet() {
    final cities =
    _selectedState != null
        ? IndianLocations.getCitiesForState(_selectedState!)
        : IndianLocations.data.values.expand((cities) => cities).toList()
      ..sort();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String searchQuery = '';
        // 3. Open keyboard only when user taps search
        final FocusNode searchFocus = FocusNode();

        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredCities =
            searchQuery.isEmpty
                ? cities
                : cities
                .where(
                  (city) => city.toLowerCase().contains(
                searchQuery.toLowerCase(),
              ),
            )
                .toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryOrange.withOpacity(0.1),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_city_rounded),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _selectedState != null
                                    ? 'Cities in $_selectedState'
                                    : 'All Cities',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Search field
                        GestureDetector(
                          onTap: () {
                            searchFocus.requestFocus();
                          },
                          child: TextField(
                            focusNode: searchFocus,
                            autofocus: false, // Prevent auto-opening
                            decoration: InputDecoration(
                              hintText: 'Search cities...',
                              prefixIcon: const Icon(Icons.search),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            onChanged: (value) {
                              setModalState(() {
                                searchQuery = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  // City list
                  Expanded(
                    child:
                    filteredCities.isEmpty
                        ? const Center(child: Text('No cities found'))
                        : ListView.builder(
                      itemCount: filteredCities.length,
                      itemBuilder: (context, index) {
                        final city = filteredCities[index];
                        return ListTile(
                          leading: const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.primaryOrange,
                          ),
                          title: Text(city),
                          onTap: () {
                            setState(() {
                              _cityController.text = city;
                              // Auto-fill state
                              final state =
                              IndianLocations.getStateForCity(city);
                              if (state != null) {
                                _selectedState = state;
                                _stateController.text = state;
                              }
                            });
                            Navigator.pop(context);
                            // Move focus to next field
                            _emailFocusNode.requestFocus();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitForm() async {
    final theme = Theme.of(context);
    if (!_formKey.currentState!.validate()) return;

    // Validate image upload if in progress? (Optional, maybe block submit or just let it go without image)
    if (_isUploadingImage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait for image upload to complete'),
        ),
      );
      return;
    }

    if (_selectedProductsWithVariants.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select at least one product'),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } // Removed return to allow validation of logic below to show message if needed. But logic dictates we should return.
    if (_selectedProductsWithVariants.isEmpty) return;

    if (_selectedFollowUpDate == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a follow-up date'),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    final leadProvider = context.read<LeadProvider>();
    for (var entry in _selectedProductsWithVariants.entries) {
      final product = leadProvider.products.firstWhere(
            (p) => p.name == entry.key,
        orElse:
            () => ProductModel(
          id: '',
          name: entry.key,
          category: '',
          hasVariants: false,
          createdAt: DateTime.now(),
        ),
      );
      if (product.hasVariants &&
          product.hasActiveVariants &&
          entry.value == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select variant for ${product.name}'),
            backgroundColor: theme.colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    setState(() => _isSubmitting = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final user = authProvider.currentUser;

      if (user == null) {
        throw Exception('User not authenticated');
      }

      List<String> interests = [];
      _selectedProductsWithVariants.forEach((product, variant) {
        if (variant != null && variant.isNotEmpty) {
          interests.add('$product - $variant');
        } else {
          interests.add(product);
        }
      });

      LeadModel lead = LeadModel(
        id: widget.existingLead?.id ?? '',
        name: _nameController.text.trim(),
        company: _companyController.text.trim(),
        phone: _phoneController.text.trim(),
        email:
        _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),

        city: _cityController.text.trim(),
        state: _selectedState ?? '',
        interests: interests,
        priority: _selectedBusinessType,
        notes: _notesController.text.trim(),
        // Merge selected time into follow-up date
        followUpDate:
        _selectedFollowUpDate != null
            ? DateTime(
          _selectedFollowUpDate!.year,
          _selectedFollowUpDate!.month,
          _selectedFollowUpDate!.day,
          _selectedTime.hour,
          _selectedTime.minute,
        )
            : null,
        addedBy: user.uid,
        addedByName: user.name,
        createdAt: widget.existingLead?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        interestLevel: _selectedInterestLevel,
        visitingCardUrl: _uploadedVisitingCardUrl,
      );

      String? newLeadId;
      bool success;

      if (widget.existingLead != null) {
        success = await leadProvider.updateLead(
          companyId: user.companyId,
          leadId: widget.existingLead!.id,
          lead: lead,
        );
        newLeadId = widget.existingLead!.id; // Use existing ID
      } else {
        newLeadId = await leadProvider.addLead(
          companyId: user.companyId,
          lead: lead,
        );
        success = newLeadId != null;
      }

      // Schedule Follow-up Notification with WorkManager
      if (success &&
          newLeadId != null &&
          _enableReminder &&
          _selectedFollowUpDate != null) {
        try {
          final scheduler = FollowUpScheduler();

          await scheduler.scheduleFollowUp(
            lead: LeadModel(
              id: newLeadId,
              name: lead.name,
              company: lead.company,
              phone: lead.phone,
              email: lead.email,
              city: lead.city,
              state: lead.state,
              interests: lead.interests,
              priority: lead.priority,
              notes: lead.notes,
              followUpDate: _selectedFollowUpDate,
              addedBy: lead.addedBy,
              addedByName: lead.addedByName,
              createdAt: lead.createdAt,
              updatedAt: lead.updatedAt,
              interestLevel: lead.interestLevel,
              visitingCardUrl: lead.visitingCardUrl,
            ),
            userId: user.uid,
            companyId: user.companyId,
            notificationTime: _selectedTime,
          );
          print(
            '✅ Follow-up scheduled for ${lead.name} at ${_selectedTime.format(context)}',
          );
        } catch (e) {
          print('⚠️ Failed to schedule follow-up: $e');
        }
      }

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existingLead != null
                  ? 'Lead updated successfully!'
                  : 'Lead added successfully!',
              style: GoogleFonts.outfit(),
            ),
            backgroundColor: Colors.green, // Keep green for success
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        await Future.delayed(const Duration(milliseconds: 500));

        if (!mounted) return;
        if (Navigator.canPop(context)) {
          Navigator.pop(context, true);
        } else {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil('/home', (route) => false);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(leadProvider.errorMessage ?? 'Failed to save lead'),
            backgroundColor: const Color(
              0xFFFF6D00,
            ), // Orange for error/warning distinct from red
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final gradientColors =
    isDark
        ? [const Color(0xFF1E1E1E), const Color(0xFF000000)]
        : [const Color(0xFFFFFFFF), const Color(0xFFF5F7FA)];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          // 1. Premium Gradient Header
          SliverAppBar(
            expandedHeight: 100.0,
            floating: false,
            pinned: true,
            stretch: true,
            backgroundColor: theme.scaffoldBackgroundColor,
            elevation: 0,

            actions: [
              // Clear/Reset Form Button
              if (widget.existingLead == null) // Only show for new leads
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: IconButton(
                    icon: Icon(
                      Icons.clear_all_rounded,
                      color: theme.colorScheme.onSurface,
                    ),
                    tooltip: 'Clear Form',
                    onPressed: () {
                      // Show confirmation dialog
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
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: IconButton(
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: theme.colorScheme.onSurface,
                  ),
                  tooltip: 'Reload Products',
                  onPressed: _loadProducts,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: true,
              titlePadding: const EdgeInsets.only(bottom: 16),
              title: Text(
                widget.existingLead != null ? 'Edit Lead' : 'New Visitor',
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),

          // 2. Form Content
          SliverToBoxAdapter(
            child: Form(
              key: _formKey,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Visitor Information Card
                    _buildSectionHeader('Visitor Details', theme),
                    const SizedBox(height: 12),
                    _buildGlassCard(
                      theme: theme,
                      isDark: isDark,
                      child: Column(
                        children: [
                          CustomTextField(
                            controller: _nameController,
                            focusNode: _nameFocusNode,
                            label: 'Name',
                            hint: 'John Doe',
                            prefixIcon: Icons.person_outline_rounded,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted:
                                (_) => _companyFocusNode.requestFocus(),
                            validator:
                                (value) =>
                            value!.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _companyController,
                            focusNode: _companyFocusNode,
                            label: 'Company',
                            hint: 'Business Name',
                            prefixIcon: Icons.business_rounded,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted:
                                (_) => _cityFocusNode.requestFocus(),
                            validator:
                                (value) =>
                            value!.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 16),

                          CustomTextField(
                            controller: _phoneController,
                            focusNode: _phoneNumberFocusNode,
                            label: 'Phone Number',
                            hint: '9876543210',
                            prefixIcon: Icons.phone_rounded,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            maxLength: 10,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onFieldSubmitted:
                                (_) => _cityFocusNode.requestFocus(),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Phone Number is Required';
                              }
                              if (value.trim().length != 10) {
                                return 'Phone number must be exactly 10 digits';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildCityField(),
                          const SizedBox(height: 16),
                          _buildStateDropdown(enabled: !isDark),
                          const SizedBox(height: 16),
                          EmailTextField(
                            controller: _emailController,
                            focusNode: _emailFocusNode,
                            isRequired: false,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Business Type (Moved here)
                    _buildSectionHeader('Business Type', theme),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children:
                        BusinessType.all
                            .map(
                              (type) => _buildBusinessTypeChip(type, theme),
                        )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Products Selection
                    _buildSectionHeader('Interested In', theme),
                    const SizedBox(height: 12),
                    _buildGlassCard(
                      theme: theme,
                      isDark: isDark,
                      child: Consumer<LeadProvider>(
                        builder: (context, leadProvider, _) {
                          if (!_productsLoaded || leadProvider.isLoading) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.colorScheme.secondary,
                                ),
                              ),
                            );
                          }
                          if (leadProvider.products.isEmpty) {
                            return _buildEmptyState(theme);
                          }
                          return _buildProductGrid(
                            leadProvider.products,
                            theme,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Interest Level
                    _buildSectionHeader('Interest Level', theme),
                    const SizedBox(height: 12),
                    _buildInterestLevelSelector(theme),
                    const SizedBox(height: 24),

                    // Visiting Card Upload
                    _buildSectionHeader(
                      'For Future Reference (Optional)',
                      theme,
                    ),
                    const SizedBox(height: 12),
                    _buildVisitingCardUpload(theme, isDark),
                    const SizedBox(height: 24),

                    // Additional Info
                    _buildSectionHeader('Notes & Follow-up', theme),
                    const SizedBox(height: 12),
                    _buildGlassCard(
                      theme: theme,
                      isDark: isDark,
                      child: Column(
                        children: [
                          NotesTextField(
                            controller: _notesController,
                            maxLength: 500,
                          ),
                          const SizedBox(height: 16),
                          DatePickerTextField(
                            controller: _followUpController,
                            label: 'Follow-up Date',
                            hint: 'Select Date',
                            initialDate: _selectedFollowUpDate,
                            firstDate: DateTime.now(),
                            onDateSelected: (date) {
                              setState(() => _selectedFollowUpDate = date);
                            },
                          ),
                          if (_selectedFollowUpDate != null)
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Enable Reminder',
                                style: GoogleFonts.outfit(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: Text(
                                'Get notified at 7:00 AM',
                                style: GoogleFonts.outfit(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.5,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                              value: _enableReminder,
                              activeColor: theme.colorScheme.primary,
                              onChanged:
                                  (val) =>
                                  setState(() => _enableReminder = val),
                            ),

                          if (_enableReminder && _selectedFollowUpDate != null)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.access_time_rounded,
                                color: theme.colorScheme.primary,
                              ),
                              title: Text(
                                'Reminder Time',
                                style: GoogleFonts.outfit(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: Text(
                                _selectedTime.format(context),
                                style: GoogleFonts.outfit(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              trailing: Icon(
                                Icons.edit_rounded,
                                size: 16,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                              onTap: () async {
                                final TimeOfDay? picked = await showTimePicker(
                                  context: context,
                                  initialTime: _selectedTime,
                                );
                                if (picked != null && picked != _selectedTime) {
                                  setState(() {
                                    _selectedTime = picked;
                                  });
                                }
                              },
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Submit Button (Moved inside ScrollView to avoid Nav Bar overlap)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 0.0,
                      ), // Already inside padding
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: CustomButton(
                          text:
                          _isUploadingImage
                              ? 'Waiting For Image Upload'
                              : widget.existingLead != null
                              ? 'Update Lead'
                              : 'Submit Lead',
                          isLoading: _isSubmitting,
                          icon:
                          _isUploadingImage
                              ? Icons.hourglass_empty_rounded
                              : widget.existingLead != null
                              ? Icons.save_as_rounded
                              : Icons.check_circle_rounded,
                          onPressed: () => _submitForm(),
                          backgroundColor:
                          _isUploadingImage
                              ? Colors.grey
                              : const Color(0xFFFF6D00),
                        ),
                      ),
                    ),

                    const SizedBox(height: 120), // Bottom Spacing
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      // Removed floatingActionButton to prevent overlap
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildGlassCard({
    required Widget child,
    required ThemeData theme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
          isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color:
            isDark
                ? Colors.black.withValues(alpha: 0.2)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 40,
            color: const Color(
              0xFFFF6D00,
            ).withValues(alpha: 0.5), // Orange Icon
          ),
          const SizedBox(height: 8),
          Text(
            'No products loaded',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid(List<ProductModel> products, ThemeData theme) {
    // 1. Separate Hero Product
    final heroName = 'UPVC Panel';
    final heroProduct = products.firstWhere(
          (p) => p.name == heroName,
      orElse:
          () => ProductModel(
        id: 'upvc_panel_dummy',
        name: 'UPVC Panel',
        category: 'Door Products',
        createdAt: DateTime.now(),
        hasVariants: false,
        variants: null,
      ),
    );
    final bool hasHero = products.any((p) => p.name == heroName);

    // 2. Filter other products
    final otherProducts = products.where((p) => p.name != heroName).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Compact Wrap Layout for all other products
        if (otherProducts.isNotEmpty) ...[
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 10,
              alignment: WrapAlignment.start,
              children:
              otherProducts.map((product) {
                return _buildCompactProductChip(product, theme);
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Hero Product at the bottom (Full Width)
        if (hasHero) _buildHeroProduct(heroProduct, theme),
      ],
    );
  }

  Widget _buildCompactProductChip(ProductModel product, ThemeData theme) {
    bool isSelected = _selectedProductsWithVariants.containsKey(product.name);
    bool hasVariants = product.hasVariants && product.activeVariants.isNotEmpty;
    bool isExpanded = _expandedProducts.contains(product.name);

    return IntrinsicWidth(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color:
          isSelected
              ? const Color(0xFFFF6D00).withValues(alpha: 0.1)
              : theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
            isSelected
                ? const Color(0xFFFF6D00)
                : theme.dividerColor.withValues(alpha: 0.2),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedProductsWithVariants.remove(product.name);
                    _expandedProducts.remove(product.name);
                  } else {
                    _selectedProductsWithVariants[product.name] = null;
                    if (hasVariants) _expandedProducts.add(product.name);
                  }
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        product.name,
                        style: GoogleFonts.outfit(
                          fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                          color:
                          isSelected
                              ? const Color(0xFFFF6D00)
                              : theme.colorScheme.onSurface,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (hasVariants) ...[
                      const SizedBox(width: 4),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 16,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isExpanded && hasVariants)
              _buildCompactVariants(product, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactVariants(ProductModel product, ThemeData theme) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor.withValues(alpha: 0.5),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children:
        product.activeVariants.map((variant) {
          String? selectedVariant =
          _selectedProductsWithVariants[product.name];
          bool variantSelected = selectedVariant == variant.name;

          return ChoiceChip(
            label: Text(
              variant.name,
              style: GoogleFonts.outfit(fontSize: 11),
            ),
            selected: variantSelected,
            visualDensity: VisualDensity.compact,
            selectedColor: const Color(0xFFFF6D00).withValues(alpha: 0.2),
            backgroundColor: theme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _selectedProductsWithVariants[product.name] =
                      variant.name;
                } else {
                  _selectedProductsWithVariants[product.name] = null;
                }
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildHeroProduct(ProductModel product, ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      // Removed fixed height to allow expansion
      child: _buildProductCard(product, theme, isHero: true),
    );
  }

  Widget _buildProductCard(
      ProductModel product,
      ThemeData theme, {
        required bool isHero,
      }) {
    bool isSelected = _selectedProductsWithVariants.containsKey(product.name);
    bool hasVariants = product.hasVariants && product.activeVariants.isNotEmpty;
    bool isExpanded = _expandedProducts.contains(product.name);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color:
        isSelected
            ? const Color(0xFFFF6D00).withValues(alpha: 0.1)
            : theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
          isSelected
              ? const Color(0xFFFF6D00)
              : theme.dividerColor.withValues(alpha: 0.15),
          width: isSelected || isHero ? 1.5 : 1,
        ),
        boxShadow:
        isSelected
            ? [
          BoxShadow(
            color: const Color(0xFFFF6D00).withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ]
            : [],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedProductsWithVariants.remove(product.name);
                  _expandedProducts.remove(product.name);
                } else {
                  _selectedProductsWithVariants[product.name] = null;
                  if (hasVariants) _expandedProducts.add(product.name);
                }
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontWeight:
                        isSelected || isHero
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color:
                        isSelected
                            ? const Color(0xFFFF6D00)
                            : theme.colorScheme.onSurface,
                        fontSize: isHero ? 18 : 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (hasVariants) ...[
                    const SizedBox(width: 4),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 18,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (isExpanded && hasVariants) _buildVariantsSection(product, theme),
        ],
      ),
    );
  }

  Widget _buildVariantsSection(ProductModel product, ThemeData theme) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor.withValues(alpha: 0.5),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children:
        product.activeVariants.map((variant) {
          String? selectedVariant =
          _selectedProductsWithVariants[product.name];
          bool variantSelected = selectedVariant == variant.name;

          return ChoiceChip(
            label: Text(
              variant.name,
              style: GoogleFonts.outfit(fontSize: 11),
            ),
            selected: variantSelected,
            visualDensity: VisualDensity.compact,
            selectedColor: const Color(0xFFFF6D00).withValues(alpha: 0.2),
            backgroundColor: theme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _selectedProductsWithVariants[product.name] =
                      variant.name;
                } else {
                  _selectedProductsWithVariants[product.name] = null;
                }
              });
            },
          );
        }).toList(),
      ),
    );
  }

  // Interest Level Selector
  Widget _buildInterestLevelSelector(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildColorOption('Strong', Colors.red, theme),
        _buildColorOption('Potential', Colors.green, theme),
        _buildColorOption('Weak', Colors.blue, theme),
      ],
    );
  }

  Widget _buildColorOption(String level, Color color, ThemeData theme) {
    bool isSelected = _selectedInterestLevel == level;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedInterestLevel = level);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(4), // Border space
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
          boxShadow:
          isSelected
              ? [
            BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 8,
              spreadRadius: 2,
            ),
          ]
              : [],
        ),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child:
          isSelected
              ? const Icon(Icons.check, color: Colors.white, size: 24)
              : null,
        ),
      ),
    );
  }

  // Visiting Card Upload
  Widget _buildVisitingCardUpload(ThemeData theme, bool isDark) {
    return Column(
      children: [
        InkWell(
          onTap: _isUploadingImage ? null : _pickAndUploadImage,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: 0.2),
                style: BorderStyle.solid,
              ),
            ),
            child:
            _isUploadingImage && _visitingCardImage != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Blurred Image
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Image.file(
                      _visitingCardImage!,
                      fit: BoxFit.cover,
                    ),
                  ),
                  // Progress Overlay
                  Container(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${(_uploadProgress * 100).toStringAsFixed(0)}%',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: 100,
                          child: LinearProgressIndicator(
                            value: _uploadProgress,
                            backgroundColor: Colors.white24,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              const Color(0xFFFF6D00),
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            _activeUploadTask?.cancel();
                            setState(() {
                              _isUploadingImage = false;
                              _activeUploadTask = null;
                              _visitingCardImage = null;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
                : _uploadedVisitingCardUrl != null
                ? Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    _uploadedVisitingCardUrl!,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _uploadedVisitingCardUrl = null;
                        _visitingCardImage = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            )
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.camera_alt_rounded,
                  size: 48,
                  color: theme.colorScheme.primary.withValues(
                    alpha: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Scan Visiting Card",
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface.withValues(
                      alpha: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBusinessTypeChip(String type, ThemeData theme) {
    bool isSelected = _selectedBusinessType == type;
    Color typeColor = BusinessType.getColor(type);
    IconData typeIcon = BusinessType.getIcon(type);

    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              typeIcon,
              size: 16,
              color: isSelected ? Colors.white : typeColor,
            ),
            const SizedBox(width: 8),
            Text(type),
          ],
        ),
        selected: isSelected,
        onSelected: (bool selected) {
          setState(() {
            _selectedBusinessType = type;
          });
        },
        backgroundColor: theme.cardColor,
        selectedColor: typeColor,
        labelStyle: GoogleFonts.outfit(
          color: isSelected ? Colors.white : theme.colorScheme.onSurface,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color:
            isSelected
                ? Colors.transparent
                : theme.dividerColor.withValues(alpha: 0.2),
          ),
        ),
        showCheckmark: false,
      ),
    );
  }

  Widget _buildStateDropdown({bool enabled = true}) {
    return RawAutocomplete<String>(
      textEditingController: _stateController,
      focusNode: _stateFocusNode,
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text.isEmpty) {
          return IndianLocations.states.toList();
        }
        final query = textEditingValue.text.toLowerCase();
        return IndianLocations.states
            .where((state) => state.toLowerCase().contains(query))
            .toList();
      },
      onSelected: (String selection) {
        setState(() {
          _selectedState = selection;
          // Clear city if state changes manually to prevent mismatch
          if (_cityController.text.isNotEmpty) {
            final cityState = IndianLocations.getStateForCity(
              _cityController.text,
            );
            if (cityState != selection) {
              _cityController.clear();
            }
          }
        });
        // Hide keyboard after selection
        FocusScope.of(context).unfocus();
      },
      fieldViewBuilder: (
          BuildContext context,
          TextEditingController textEditingController,
          FocusNode focusNode,
          VoidCallback onFieldSubmitted,
          ) {
        return CustomTextField(
          controller: textEditingController,
          focusNode: focusNode,
          label: 'State',
          hint: 'Select State',
          prefixIcon: Icons.map_outlined,
          suffixIcon: IconButton(
            icon: const Icon(
              Icons.arrow_drop_down,
              color: AppColors.textPrimary,
            ),
            onPressed: () {
              if (!focusNode.hasFocus) {
                focusNode.requestFocus();
              }
            },
          ),
          validator: (value) => value!.trim().isEmpty ? 'Required' : null,
          onFieldSubmitted: (_) => onFieldSubmitted(),
        );
      },
      optionsViewBuilder: (
          BuildContext context,
          AutocompleteOnSelected<String> onSelected,
          Iterable<String> options,
          ) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4.0,
            color: Colors.transparent,
            child: Container(
              width: 300,
              constraints: const BoxConstraints(maxHeight: 250),
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lightGrey),
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (BuildContext context, int index) {
                  final String option = options.elementAt(index);
                  return InkWell(
                    onTap: () => onSelected(option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(
                        option,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCityField() {
    return CustomTextField(
      controller: _cityController,
      focusNode: _cityFocusNode,
      label: 'City',
      hint: 'Tap to select city',
      prefixIcon: Icons.location_city_rounded,
      suffixIcon: const Icon(
        Icons.list_rounded,
        color: AppColors.primaryOrange,
      ),
      textCapitalization: TextCapitalization.words,
      readOnly: true, // Make read-only
      onTap: _showAllCitiesBottomSheet, // Open bottom sheet on tap
      validator: (value) => value!.trim().isEmpty ? 'Required' : null,
    );
  }
}

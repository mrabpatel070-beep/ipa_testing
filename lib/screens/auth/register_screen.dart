import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/colors.dart';
import '../../services/auth_service.dart';
import '../../widgets/custom_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _companyIdController = TextEditingController(text: 'woodwin');

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  int _currentStep = 0; // 0: Identity, 1: Security

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _companyIdController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0) {
      // Inline validation for visible fields
      // Validating just the Step 1 fields requires ensuring they are the ones in form
      // Since AnimatedSwitcher switches them out, validate() works naturally on visible fields.
      if (!_formKey.currentState!.validate()) {
        return; // Inline errors will show automatically
      }
      setState(() => _currentStep = 1);
    } else {
      _handleRegister();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep = 0);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      // Custom validation for password match (though validator handles it too)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Passwords do not match',
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Check company
      DocumentSnapshot companyDoc =
          await FirebaseFirestore.instance
              .collection('companies')
              .doc(_companyIdController.text.trim())
              .get();

      if (!companyDoc.exists) {
        if (mounted) {
          // Field error for company ID logic could be set manually, but Snack is okay for business logic failure
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invalid Company ID', style: GoogleFonts.outfit()),
              backgroundColor: AppColors.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final emailExists = await _authService.checkEmailExists(
        _emailController.text.trim(),
      );
      if (emailExists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Email already exists',
                style: GoogleFonts.outfit(),
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      // Register
      final result = await _authService.registerUser(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        role: 'staff',
        companyId: _companyIdController.text.trim(),
      );

      setState(() => _isLoading = false);

      if (mounted) {
        if (result['success']) {
          _showSuccessDialog();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'], style: GoogleFonts.outfit()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e', style: GoogleFonts.outfit()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  'Welcome!',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Text(
              'Your account has been created successfully.',
              style: GoogleFonts.outfit(fontSize: 14),
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFD50000),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Login Now',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkTheme = Theme.of(context);
    final isDark = checkTheme.brightness == Brightness.dark;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // 1. Background Gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors:
                    isDark
                        ? [const Color(0xFF1E1E1E), const Color(0xFF000000)]
                        : [const Color(0xFFFFF3E0), const Color(0xFFFAFAFA)],
              ),
            ),
          ),

          // 2. Abstract Shapes
          Positioned(
            top: -100,
            left: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE65100).withValues(alpha: 0.05),
              ),
            ),
          ),

          // 3. Centered Card with Stepper
          Center(
            child: SingleChildScrollView(
              // Using physics to avoid bounce
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: checkTheme.cardColor.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 40,
                        offset: const Offset(0, 10),
                      ),
                    ],
                    border: Border.all(
                      color:
                          isDark
                              ? Colors.white10
                              : Colors.black.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header
                        Text(
                          'Join LeadBook',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: checkTheme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Progress Indicator
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildStepIndicator(0, 'Identity'),
                            Container(
                              width: 40,
                              height: 1,
                              color: AppColors.lightGrey,
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            _buildStepIndicator(1, 'Security'),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Stepper Content - Wrapped in AnimatedSize for smooth resizing
                        AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            layoutBuilder: (
                              Widget? currentChild,
                              List<Widget> previousChildren,
                            ) {
                              return Stack(
                                alignment: Alignment.topCenter,
                                children: <Widget>[
                                  ...previousChildren,
                                  if (currentChild != null) currentChild,
                                ],
                              );
                            },
                            transitionBuilder: (child, animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                            child:
                                _currentStep == 0
                                    ? Column(
                                      key: const ValueKey(0),
                                      children: [
                                        _buildTextField(
                                          _nameController,
                                          'Full Name',
                                          Icons.person_outline,
                                          hint: 'Enter your full name',
                                        ),
                                        const SizedBox(height: 16),
                                        _buildTextField(
                                          _emailController,
                                          'Email',
                                          Icons.email_outlined,
                                          isEmail: true,
                                          hint: 'Enter your email',
                                        ),
                                        const SizedBox(height: 16),
                                        _buildTextField(
                                          _companyIdController,
                                          'Company ID',
                                          Icons.business_rounded,
                                          isReadOnly: true,
                                          hint: 'Your company ID',
                                          tooltip: 'Default Company ID',
                                        ),
                                      ],
                                    )
                                    : Column(
                                      key: const ValueKey(1),
                                      children: [
                                        _buildTextField(
                                          _passwordController,
                                          'Password',
                                          Icons.lock_outline,
                                          isPassword: true,
                                          hint: 'Create a password',
                                        ),
                                        const SizedBox(height: 16),
                                        _buildTextField(
                                          _confirmPasswordController,
                                          'Confirm Password',
                                          Icons.lock_outline,
                                          isPassword: true,
                                          isConfirm: true,
                                          hint: 'Repeat password',
                                        ),
                                        const SizedBox(height: 16),
                                        // Info Box
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.secondaryYellow
                                                .withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.shield_outlined,
                                                size: 18,
                                                color: AppColors.darkGrey,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Secure your account with a strong password.',
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Navigation Buttons
                        Row(
                          children: [
                            if (_currentStep > 0)
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _prevStep,
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    size: 20,
                                  ),
                                  label: Text(
                                    'Back',
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                      horizontal: 8,
                                    ), // Reduced padding
                                    side: const BorderSide(
                                      color: AppColors.primaryRed,
                                      width: 2,
                                    ),
                                    foregroundColor: AppColors.primaryRed,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              )
                            else
                              Expanded(
                                child: TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text(
                                    'Login instead',
                                    style: GoogleFonts.outfit(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),

                            const SizedBox(
                              width: 12,
                            ), // Reduced spacing from 16 to 12

                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                onPressed: _isLoading ? null : _nextStep,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFD50000),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child:
                                    _isLoading
                                        ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                        : Text(
                                          _currentStep == 0
                                              ? 'Next Step'
                                              : 'Create Account',
                                          style: GoogleFonts.outfit(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Copyright
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                '© 2024 LeadBook Enterprise. All rights reserved.',
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(int step, String label) {
    final isActive = _currentStep >= step;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFE65100) : Colors.transparent,
            border: Border.all(
              color: isActive ? const Color(0xFFE65100) : AppColors.lightGrey,
            ),
            shape: BoxShape.circle,
          ),
          child: Center(
            child:
                isActive
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                      '${step + 1}',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 10,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? const Color(0xFFE65100) : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isEmail = false,
    bool isPassword = false,
    bool isConfirm = false,
    bool isReadOnly = false,
    String? tooltip,
    String? hint,
  }) {
    return CustomTextField(
      controller: controller,
      label: label,
      hint: hint ?? '', // Use hint instead of prefix
      prefixIcon: icon,
      // prefixText removed as per request
      keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.text,
      obscureText:
          isPassword
              ? (isConfirm ? _obscureConfirmPassword : _obscurePassword)
              : false,
      readOnly: isReadOnly,
      suffixIcon:
          isPassword
              ? IconButton(
                icon: Icon(
                  (isConfirm ? _obscureConfirmPassword : _obscurePassword)
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    if (isConfirm) {
                      _obscureConfirmPassword = !_obscureConfirmPassword;
                    } else {
                      _obscurePassword = !_obscurePassword;
                    }
                  });
                },
              )
              : (tooltip != null
                  ? Tooltip(
                    message: tooltip,
                    child: const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Colors.grey,
                    ),
                  )
                  : null),
      validator: (value) {
        if (value == null || value.isEmpty) return '$label is required';
        if (isEmail && !value.contains('@')) return 'Invalid email address';
        if (isPassword && value.length < 6) return 'Password must be 6+ chars';
        if (isConfirm && value != _passwordController.text)
          return 'Passwords do not match';
        return null; // Inline validation returns string on error
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/user_model.dart';
import '../../../services/admin_service.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/custom_text_field.dart';
import '../user_detail_screen.dart';

class StaffTab extends StatefulWidget {
  final String companyId;

  const StaffTab({super.key, required this.companyId});

  @override
  State<StaffTab> createState() => _StaffTabState();
}

class _StaffTabState extends State<StaffTab> {
  // Use the requested orange color
  final Color primaryColor = const Color(0xFFFF6D00);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Team Members',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddStaffDialog(widget.companyId),
                icon: const Icon(Icons.add),
                label: const Text('Add Staff'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance
                    .collection('companies')
                    .doc(widget.companyId)
                    .collection('users')
                    .where('role', isEqualTo: 'staff')
                    .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text('No staff members', style: GoogleFonts.outfit()),
                    ],
                  ),
                );
              }

              // Client-side sorting
              final sortedDocs =
                  snapshot.data!.docs.toList()..sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>;
                    final bData = b.data() as Map<String, dynamic>;
                    return (aData['name'] ?? '')
                        .toString()
                        .toLowerCase()
                        .compareTo(
                          (bData['name'] ?? '').toString().toLowerCase(),
                        );
                  });

              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                itemCount: sortedDocs.length,
                itemBuilder: (context, index) {
                  final doc = sortedDocs[index];
                  final userData = doc.data() as Map<String, dynamic>;
                  if (!userData.containsKey('uid')) {
                    userData['uid'] = doc.id;
                  }
                  final userModel = UserModel.fromMap(userData);

                  return Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: primaryColor.withOpacity(0.1),
                        child: Text(
                          userModel.name.isNotEmpty
                              ? userModel.name[0].toUpperCase()
                              : '?',
                          style: GoogleFonts.outfit(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        userModel.name,
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        userModel.email,
                        style: GoogleFonts.outfit(fontSize: 12),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'view') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => UserDetailScreen(
                                      user: userModel,
                                      companyId: widget.companyId,
                                    ),
                              ),
                            );
                          } else if (value == 'reset') {
                            _showResetPasswordDialog(
                              userModel,
                              widget.companyId,
                            );
                          } else if (value == 'delete') {
                            _showDeleteStaffDialog(userModel, widget.companyId);
                          }
                        },
                        itemBuilder:
                            (context) => [
                              PopupMenuItem(
                                value: 'view',
                                child: Row(
                                  children: [
                                    const Icon(Icons.visibility, size: 18),
                                    const SizedBox(width: 12),
                                    Text(
                                      'View Details',
                                      style: GoogleFonts.outfit(),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'reset',
                                child: Row(
                                  children: [
                                    const Icon(Icons.lock_reset, size: 18),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Reset Password',
                                      style: GoogleFonts.outfit(),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Delete User',
                                      style: GoogleFonts.outfit(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => UserDetailScreen(
                                  user: userModel,
                                  companyId: widget.companyId,
                                ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // --- Dialogs ---

  void _showAddStaffDialog(String companyId) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        bool isLoading = false;

        return StatefulBuilder(
          builder:
              (context, setState) => AlertDialog(
                title: Text(
                  'Add Staff Member',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
                content: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomTextField(
                        controller: nameController,
                        label: 'Full Name',
                        prefixIcon: Icons.person,
                        validator:
                            (value) =>
                                value!.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: emailController,
                        label: 'Email',
                        prefixIcon: Icons.email,
                        keyboardType: TextInputType.emailAddress,
                        validator:
                            (value) =>
                                value!.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: passwordController,
                        label: 'Password',
                        prefixIcon: Icons.lock,
                        obscureText: true,
                        validator: (value) {
                          if (value!.trim().isEmpty) return 'Required';
                          if (value.length < 8) return 'Min 8 characters';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed:
                        isLoading
                            ? null
                            : () async {
                              if (!formKey.currentState!.validate()) return;
                              setState(() => isLoading = true);

                              try {
                                final authService = AuthService();
                                final result = await authService.registerUser(
                                  email: emailController.text.trim(),
                                  password: passwordController.text.trim(),
                                  name: nameController.text.trim(),
                                  role: 'staff',
                                  companyId: companyId,
                                );

                                if (!context.mounted) return;
                                setState(() => isLoading = false);
                                Navigator.pop(context);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      result['message'] ??
                                          'Staff added successfully',
                                    ),
                                    backgroundColor:
                                        result['success']
                                            ? Colors.green
                                            : Colors.red,
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                setState(() => isLoading = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                    ),
                    child:
                        isLoading
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Text('Add Staff'),
                  ),
                ],
              ),
        );
      },
    );
  }

  void _showResetPasswordDialog(UserModel user, String companyId) {
    final passwordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        bool isLoading = false;

        return StatefulBuilder(
          builder:
              (context, setState) => AlertDialog(
                title: Text(
                  'Reset Password',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
                content: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user.name,
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: passwordController,
                        label: 'New Password',
                        prefixIcon: Icons.lock,
                        obscureText: true,
                        validator: (value) {
                          if (value!.trim().isEmpty) return 'Required';
                          if (value.length < 8) return 'Min 8 characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: confirmPasswordController,
                        label: 'Confirm Password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        validator: (value) {
                          if (value!.trim().isEmpty) return 'Required';
                          if (value != passwordController.text)
                            return 'Passwords do not match';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed:
                        isLoading
                            ? null
                            : () async {
                              if (!formKey.currentState!.validate()) return;
                              setState(() => isLoading = true);

                              try {
                                final adminService = AdminService();
                                final result = await adminService
                                    .resetStaffPassword(
                                      userId: user.uid,
                                      newPassword:
                                          passwordController.text.trim(),
                                      companyId: companyId,
                                    );

                                if (!context.mounted) return;
                                setState(() => isLoading = false);
                                Navigator.pop(context);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      result['message'] ??
                                          'Password reset successfully',
                                    ),
                                    backgroundColor:
                                        result['success']
                                            ? Colors.green
                                            : Colors.red,
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                setState(() => isLoading = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                    child:
                        isLoading
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Text('Reset Password'),
                  ),
                ],
              ),
        );
      },
    );
  }

  void _showDeleteStaffDialog(UserModel user, String companyId) {
    showDialog(
      context: context,
      builder: (context) {
        bool isLoading = false;

        return StatefulBuilder(
          builder:
              (context, setState) => AlertDialog(
                title: Text(
                  'Delete User',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Are you sure you want to delete this user?',
                      style: GoogleFonts.outfit(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.name,
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                    ),
                    Text(user.email, style: GoogleFonts.outfit(fontSize: 12)),
                    const SizedBox(height: 12),
                    Text(
                      '⚠️ This action cannot be undone.',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed:
                        isLoading
                            ? null
                            : () async {
                              setState(() => isLoading = true);

                              try {
                                final adminService = AdminService();
                                final result = await adminService.deleteStaff(
                                  userId: user.uid,
                                  companyId: companyId,
                                );

                                if (!context.mounted) return;
                                setState(() => isLoading = false);
                                Navigator.pop(context);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      result['message'] ??
                                          'User deleted successfully',
                                    ),
                                    backgroundColor:
                                        result['success']
                                            ? Colors.green
                                            : Colors.red,
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                setState(() => isLoading = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child:
                        isLoading
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Text(
                              'Delete User',
                              style: TextStyle(color: Colors.white),
                            ),
                  ),
                ],
              ),
        );
      },
    );
  }
}

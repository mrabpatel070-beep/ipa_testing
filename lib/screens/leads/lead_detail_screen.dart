import 'dart:io' show File;

import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/lead_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../services/catalog_service.dart';
import '../../core/responsiveness/responsive_layout.dart';
import '../../core/responsiveness/screen_utils.dart';
import '../../core/theme/app_dimens.dart';
import 'add_lead_screen.dart';

class LeadDetailScreen extends StatefulWidget {
  final LeadModel lead;

  const LeadDetailScreen({super.key, required this.lead});

  @override
  State<LeadDetailScreen> createState() => _LeadDetailScreenState();
}

class _LeadDetailScreenState extends State<LeadDetailScreen> {
  late LeadModel _lead;

  @override
  void initState() {
    super.initState();
    _lead = widget.lead;
  }

  // --- Actions ---

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri url = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  Future<void> _openWhatsAppChat(
    BuildContext context,
    String phoneNumber,
  ) async {
    final theme = Theme.of(context);
    try {
      String formattedPhone = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
      const String countryCode = '91';
      if (!formattedPhone.startsWith(countryCode)) {
        if (formattedPhone.length == 10) {
          formattedPhone = countryCode + formattedPhone;
        }
      }

      final String message =
          'Hi ${_lead.name}, thank you for your interest in our products!';
      final url = Uri.parse(
        'https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}',
      );

      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw Exception('Cannot open WhatsApp');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open WhatsApp: $e'),
            backgroundColor: const Color(0xFFFF6D00), // Orange
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _sendEmail(String email) async {
    final String subject = 'Follow-up regarding our products';
    final String body =
        'Hi ${_lead.name},\n\nThank you for your interest in our products. We would love to discuss how we can help you.\n\nBest regards,\nLeadBook Team';

    // Manually construct the query to force %20 for spaces instead of +
    final String query =
        'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';

    final Uri url = Uri(scheme: 'mailto', path: email, query: query);

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      } else {
        // Fallback: try launching directly as canLaunchUrl is sometimes strict on Windows
        await launchUrl(url);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not launch email app: $e'),
            backgroundColor: const Color(0xFFFF6D00),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _shareCatalogs(BuildContext context) async {
    final theme = Theme.of(context);
    OverlayEntry? overlayEntry;
    List<File>? pdfFiles;

    try {
      // Show loading
      overlayEntry = OverlayEntry(
        builder:
            (context) => Container(
              color: Colors.black54,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: Color(0xFFFF6D00)),
                      const SizedBox(height: 20),
                      Text(
                        'Preparing catalogs...',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      );
      Overlay.of(context).insert(overlayEntry);

      pdfFiles = await CatalogService.getAllPdfs();

      overlayEntry.remove();
      overlayEntry = null;

      if (pdfFiles.isEmpty) {
        throw Exception('No PDFs found');
      }

      final xFiles = pdfFiles.map((file) => XFile(file.path)).toList();
      await Share.shareXFiles(
        xFiles,
        text: 'Hi ${_lead.name}, here is our product catalog!',
      );
    } catch (e) {
      overlayEntry?.remove();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFFF6D00),
          ),
        );
      }
    } finally {
      if (pdfFiles != null) await CatalogService.cleanupTempFiles(pdfFiles);
    }
  }

  Future<void> _showLogActivityModal(BuildContext context) async {
    final leadProvider = context.read<LeadProvider>();
    final authProvider = context.read<AuthProvider>();

    // Temporary state for the modal
    String note = '';
    DateTime? nextFollowUp = _lead.followUpDate;
    LeadStatus tempStatus = _lead.status;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              padding: EdgeInsets.fromLTRB(24, 24, 24, keyboardHeight + 24),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Header
                  Text(
                    'Log Activity',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Note Input
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Interaction Note',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            maxLines: 4,
                            onChanged: (val) => note = val,
                            decoration: InputDecoration(
                              hintText:
                                  'What happened? Call summary, meeting notes, etc.',
                              filled: true,
                              fillColor: theme.cardColor,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Status Selection
                          Text(
                            'Lead Status',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children:
                                LeadStatus.values.map((status) {
                                  final isSelected = tempStatus == status;
                                  return ChoiceChip(
                                    label: Text(status.label),
                                    selected: isSelected,
                                    onSelected: (selected) {
                                      if (selected) {
                                        setModalState(() {
                                          tempStatus = status;
                                        });
                                      }
                                    },
                                    selectedColor: status.color.withValues(
                                      alpha: 0.2,
                                    ),
                                    labelStyle: GoogleFonts.outfit(
                                      color:
                                          isSelected
                                              ? status.color
                                              : theme.colorScheme.onSurface,
                                      fontWeight:
                                          isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                    ),
                                    side:
                                        isSelected
                                            ? BorderSide(color: status.color)
                                            : BorderSide(
                                              color: theme.dividerColor,
                                            ),
                                  );
                                }).toList(),
                          ),

                          const SizedBox(height: 24),

                          // Next Follow Up (Only if not closed or confirmed, typically)
                          // But user might want to confirm AND set a follow up (e.g. onboardng call)
                          if (tempStatus != LeadStatus.closed) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Next Follow-Up',
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.7),
                                  ),
                                ),
                                TextButton.icon(
                                  icon: const Icon(
                                    Icons.calendar_today,
                                    size: 16,
                                  ),
                                  label: Text(
                                    nextFollowUp != null
                                        ? DateFormat(
                                          'dd MMM yyyy',
                                        ).format(nextFollowUp!)
                                        : 'Set Date',
                                  ),
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate:
                                          nextFollowUp ?? DateTime.now(),
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now().add(
                                        const Duration(days: 365),
                                      ),
                                      builder: (context, child) {
                                        return Theme(
                                          data: Theme.of(context).copyWith(
                                            colorScheme: ColorScheme.light(
                                              primary: const Color(0xFFFF6D00),
                                              onPrimary: Colors.white,
                                              surface: theme.cardColor,
                                              onSurface:
                                                  theme.colorScheme.onSurface,
                                            ),
                                          ),
                                          child: child!,
                                        );
                                      },
                                    );
                                    if (picked != null) {
                                      setModalState(() {
                                        nextFollowUp = picked;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Save Button
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          Navigator.pop(context); // Close modal first

                          // Create History Log
                          final log = FollowUpLog(
                            id:
                                DateTime.now().millisecondsSinceEpoch
                                    .toString(),
                            date: DateTime.now(),
                            note: note,
                            addedBy: authProvider.currentUser!.uid,
                            addedByName: authProvider.currentUser!.name,
                            nextFollowUpDate: nextFollowUp,
                            statusChange:
                                tempStatus != _lead.status
                                    ? tempStatus.label
                                    : null,
                          );

                          // Update Lead
                          final updatedLead = _lead.copyWith(
                            status: tempStatus,
                            followUpDate: nextFollowUp,
                            followUpHistory: [..._lead.followUpHistory, log],
                            updatedAt: DateTime.now(),
                          );

                          await leadProvider.updateLead(
                            companyId: authProvider.currentUser!.companyId,
                            leadId: _lead.id,
                            lead: updatedLead,
                          );

                          if (mounted) {
                            setState(() {
                              _lead = updatedLead;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Activity logged successfully'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6D00),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Save Activity',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

  Future<void> _deleteLead(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'Delete Lead',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Are you sure you want to delete this lead? This action cannot be undone.',
            style: GoogleFonts.outfit(),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancel',
                style: GoogleFonts.outfit(color: Colors.grey),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Delete',
                style: GoogleFonts.outfit(
                  color: const Color(0xFFFF6D00),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      final authProvider = context.read<AuthProvider>();
      final leadProvider = context.read<LeadProvider>();
      bool success = await leadProvider.deleteLead(
        companyId: authProvider.currentUser!.companyId,
        leadId: _lead.id,
      );
      if (context.mounted) {
        if (success) {
          Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete'),
              backgroundColor: Color(0xFFFF6D00),
            ),
          );
        }
      }
    }
  }

  Color _getInterestColor(String? level) {
    if (level == null) return Colors.grey;
    switch (level) {
      case 'Strong':
        return Colors.red;
      case 'Potential':
        return Colors.green;
      case 'Weak':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobile: _buildMobileLayout(context),
      tablet: _buildDesktopLayout(
        context,
      ), // Share desktop layout for tablet for now, or refine
      desktop: _buildDesktopLayout(context),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context, theme),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickActionsSection(context, theme),
                  const SizedBox(height: 24),
                  _buildStatusSection(context, theme, isDark),
                  const SizedBox(height: 24),
                  _buildContactDetailsSection(theme, isDark),
                  const SizedBox(height: 24),
                  if (_lead.visitingCardUrl != null) ...[
                    _buildVisitingCardSection(theme),
                    const SizedBox(height: 24),
                  ],
                  _buildProductInterestsSection(theme, isDark),
                  const SizedBox(height: 24),
                  if (_lead.notes.isNotEmpty) ...[
                    _buildNotesSection(theme, isDark),
                    const SizedBox(height: 24),
                  ],
                  _buildActivityLogSection(context, theme),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_lead.name),
        centerTitle: false,
        elevation: 0,
        backgroundColor: theme.cardColor,
        foregroundColor: theme.colorScheme.onSurface,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddLeadScreen(existingLead: _lead),
                ),
              );
              if (result == true) {
                if (context.mounted) {
                  // Trigger data refresh if needed, usually setState is enough if passing updated lead back
                  // But here we rely on pop(true)
                  // Ideally we reload lead from provider or existingLead logic
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deleteLead(context),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Column: Contact Info, Quick Actions, Status
          Expanded(
            flex: 4,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderInfoDesktop(theme),
                  const SizedBox(height: 24),
                  _buildQuickActionsSection(context, theme),
                  const SizedBox(height: 24),
                  _buildStatusSection(context, theme, isDark),
                  const SizedBox(height: 24),
                  _buildContactDetailsSection(theme, isDark),
                  const SizedBox(height: 24),
                  if (_lead.visitingCardUrl != null)
                    _buildVisitingCardSection(theme),
                ],
              ),
            ),
          ),
          // Vertical Divider
          Container(width: 1, color: theme.dividerColor),
          // Right Column: Activity Log, Notes, Interests
          Expanded(
            flex: 6,
            child: Container(
              color:
                  isDark
                      ? Colors.black.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.05),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProductInterestsSection(theme, isDark),
                    const SizedBox(height: 24),
                    if (_lead.notes.isNotEmpty) ...[
                      _buildNotesSection(theme, isDark),
                      const SizedBox(height: 24),
                    ],
                    _buildActivityLogSection(context, theme),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Decomposed Sections ---
  Widget _buildSliverAppBar(BuildContext context, ThemeData theme) {
    return SliverAppBar(
      expandedHeight: 180.0,
      floating: false,
      pinned: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: _buildGradientHeaderBackground(),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.white),
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddLeadScreen(existingLead: _lead),
              ),
            );
            if (result == true) {
              if (context.mounted) {
                Navigator.pop(context, true);
              }
            }
          },
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.white),
          onPressed: () => _deleteLead(context),
        ),
      ],
    );
  }

  Widget _buildGradientHeaderBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFFF6D00).withValues(alpha: 0.8),
            const Color(0xFFFF9E40).withValues(alpha: 0.6),
          ],
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.5)],
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _lead.name,
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (_lead.interestLevel != null)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _getInterestColor(_lead.interestLevel),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                // Business Type Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _lead.priority, // Business Type
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Lead Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _lead.status.color,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    _lead.status.label.toUpperCase(),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.business, color: Colors.white70, size: 16),
                const SizedBox(width: 6),
                Text(
                  _lead.company,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderInfoDesktop(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _lead.company,
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _lead.status.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _lead.status.color),
              ),
              child: Text(
                _lead.status.label.toUpperCase(),
                style: GoogleFonts.outfit(
                  color: _lead.status.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _lead.priority,
          style: GoogleFonts.outfit(
            fontSize: 14,
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsSection(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Quick Actions', theme),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildQuickAction(
              context,
              icon: Icons.phone,
              label: 'Call',
              color: Colors.green,
              onTap: () => _makePhoneCall(_lead.phone),
              theme: theme,
            ),
            const SizedBox(width: 12),
            _buildQuickAction(
              context,
              icon: FontAwesomeIcons.whatsapp,
              label: 'WhatsApp',
              color: const Color(0xFF25D366),
              onTap: () => _openWhatsAppChat(context, _lead.phone),
              theme: theme,
              isFontAwesome: true,
            ),
            const SizedBox(width: 12),
            _buildQuickAction(
              context,
              icon: Icons.email_outlined,
              label: 'Email',
              color: Colors.blueAccent,
              onTap:
                  () => _lead.email != null ? _sendEmail(_lead.email!) : null,
              theme: theme,
              isDisabled: _lead.email == null,
            ),
            const SizedBox(width: 12),
            _buildQuickAction(
              context,
              icon: Icons.picture_as_pdf,
              label: 'PDF',
              color: Colors.redAccent,
              onTap: () => _shareCatalogs(context),
              theme: theme,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusSection(
    BuildContext context,
    ThemeData theme,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Current Status', theme),
        const SizedBox(height: 12),
        _buildGlassCard(
          theme: theme,
          isDark: isDark,
          child: Column(
            children: [
              _buildTimelineItem(
                icon: Icons.calendar_today,
                title: 'Follow-Up Date',
                subtitle:
                    _lead.followUpDate != null
                        ? DateFormat('dd MMM yyyy').format(_lead.followUpDate!)
                        : 'Not set',
                color: const Color(0xFFFF6D00),
                isLast: false,
                theme: theme,
                onTap: () => _showLogActivityModal(context),
                trailing: const Icon(
                  Icons.edit_calendar,
                  size: 16,
                  color: Color(0xFFFF6D00),
                ),
              ),
              _buildTimelineItem(
                icon: Icons.access_time,
                title: 'Created On',
                subtitle: DateFormat(
                  'dd MMM yyyy, hh:mm a',
                ).format(_lead.createdAt),
                color: Colors.blue,
                isLast: _lead.updatedAt == _lead.createdAt,
                theme: theme,
              ),
              if (_lead.updatedAt != _lead.createdAt)
                _buildTimelineItem(
                  icon: Icons.update,
                  title: 'Last Updated',
                  subtitle: DateFormat(
                    'dd MMM yyyy, hh:mm a',
                  ).format(_lead.updatedAt),
                  color: Colors.green,
                  isLast: true,
                  theme: theme,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactDetailsSection(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Details', theme),
        const SizedBox(height: 12),
        _buildGlassCard(
          theme: theme,
          isDark: isDark,
          child: Column(
            children: [
              if (_lead.interestLevel != null) ...[
                _buildDetailRow(
                  Icons.flag_rounded,
                  "Interest Level",
                  _lead.interestLevel!,
                  theme,
                ),
                const SizedBox(height: 16),
              ],
              _buildDetailRow(
                Icons.phone_outlined,
                'Phone',
                _lead.phone,
                theme,
              ),
              if (_lead.email != null) ...[
                const SizedBox(height: 16),
                _buildDetailRow(
                  Icons.email_outlined,
                  'Email',
                  _lead.email!,
                  theme,
                ),
              ],
              const SizedBox(height: 16),
              _buildDetailRow(
                Icons.location_city_outlined,
                'City',
                _lead.city,
                theme,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVisitingCardSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Visiting Card', theme),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            color: theme.cardColor,
            width: double.infinity,
            child: Image.network(
              _lead.visitingCardUrl!,
              fit: BoxFit.contain,
              height: 200,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  height: 200,
                  alignment: Alignment.center,
                  child: CircularProgressIndicator(
                    value:
                        loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                    color: const Color(0xFFFF6D00),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 200,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image,
                    color: Colors.grey,
                    size: 48,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductInterestsSection(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Product Interests', theme),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              _lead.interests
                  .map(
                    (interest) => Chip(
                      label: Text(interest),
                      labelStyle: GoogleFonts.outfit(
                        color: isDark ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                      backgroundColor: theme.cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: theme.dividerColor.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildNotesSection(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Notes', theme),
        const SizedBox(height: 12),
        _buildGlassCard(
          theme: theme,
          isDark: isDark,
          child: SizedBox(
            width: double.infinity,
            child: Text(
              _lead.notes,
              style: GoogleFonts.outfit(
                fontSize: 15,
                height: 1.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityLogSection(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Activity Log', theme),
        const SizedBox(height: 12),
        if (_lead.followUpHistory.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.cardColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(width: 1, color: theme.dividerColor),
            ),
            child: Column(
              children: [
                Icon(Icons.history, color: theme.disabledColor, size: 32),
                const SizedBox(height: 8),
                Text(
                  'No activity recorded yet',
                  style: GoogleFonts.outfit(
                    color: theme.disabledColor,
                    fontSize: 14,
                  ),
                ),
                TextButton(
                  onPressed: () => _showLogActivityModal(context),
                  child: const Text('Log First Activity'),
                ),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _lead.followUpHistory.length,
            itemBuilder: (context, index) {
              final log =
                  _lead.followUpHistory[_lead.followUpHistory.length -
                      1 -
                      index];
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF6D00),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.scaffoldBackgroundColor,
                              width: 2,
                            ),
                          ),
                        ),
                        if (index != _lead.followUpHistory.length - 1)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: theme.dividerColor.withValues(alpha: 0.5),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 24.0),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    DateFormat(
                                      'dd MMM yyyy, hh:mm a',
                                    ).format(log.date),
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: theme.disabledColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (log.statusChange != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(
                                          log.statusChange!,
                                        ).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'Changed to ${log.statusChange}',
                                        style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: _getStatusColor(
                                            log.statusChange!,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (log.note.isNotEmpty)
                                Text(
                                  log.note,
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                )
                              else
                                Text(
                                  'Status update',
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontStyle: FontStyle.italic,
                                    color: theme.disabledColor,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.person_outline,
                                    size: 12,
                                    color: theme.disabledColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    log.addedByName,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: theme.disabledColor,
                                    ),
                                  ),
                                  if (log.nextFollowUpDate != null) ...[
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.event_repeat,
                                      size: 12,
                                      color: theme.disabledColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Next: ${DateFormat('dd MMM').format(log.nextFollowUpDate!)}',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: theme.disabledColor,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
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

  // --- Helper Widgets ---

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Text(
      title.toUpperCase(),
      style: GoogleFonts.outfit(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
      ),
    );
  }

  Widget _buildGlassCard({
    required Widget child,
    required ThemeData theme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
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

  Widget _buildQuickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required ThemeData theme,
    bool isDisabled = false,
    bool isFontAwesome = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:
                      isDisabled
                          ? Colors.grey.withValues(alpha: 0.1)
                          : color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child:
                    isFontAwesome
                        ? FaIcon(
                          icon,
                          color: isDisabled ? Colors.grey : color,
                          size: 22,
                        )
                        : Icon(
                          icon,
                          color: isDisabled ? Colors.grey : color,
                          size: 22,
                        ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      isDisabled
                          ? theme.disabledColor
                          : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isLast,
    required ThemeData theme,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 30, // Connect line
                  color: theme.dividerColor.withValues(alpha: 0.3),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        subtitle,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (trailing != null) trailing,
                    ],
                  ),
                  if (!isLast) const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String title,
    String value,
    ThemeData theme,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: const Color(0xFFFF6D00)),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    if (status == 'Confirmed') return Colors.green;
    if (status == 'Closed') return Colors.red;
    return Colors.blue;
  }
}

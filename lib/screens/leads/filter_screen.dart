import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/lead_model.dart';
import 'package:intl/intl.dart';

class LeadFilterPanel extends StatefulWidget {
  final String? initialpriority;
  final LeadStatus? initialStatus;
  final DateTimeRange? initialDateRange;
  final Function(String? priority, LeadStatus? status, DateTimeRange? dateRange)
  onApply;
  final VoidCallback onReset;

  const LeadFilterPanel({
    super.key,
    this.initialpriority,
    this.initialStatus,
    this.initialDateRange,
    required this.onApply,
    required this.onReset,
  });

  @override
  State<LeadFilterPanel> createState() => _LeadFilterPanelState();
}

class _LeadFilterPanelState extends State<LeadFilterPanel> {
  String? _selectedPriority;
  LeadStatus? _selectedStatus;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _selectedPriority = widget.initialpriority;
    _selectedStatus = widget.initialStatus;
    _selectedDateRange = widget.initialDateRange;
  }

  void _handleReset() {
    setState(() {
      _selectedPriority = null;
      _selectedStatus = null;
      _selectedDateRange = null;
    });
    widget.onReset();
  }

  void _handleApply() {
    widget.onApply(_selectedPriority, _selectedStatus, _selectedDateRange);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      color: theme.scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filters',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                TextButton(
                  onPressed: _handleReset,
                  child: Text(
                    'Reset',
                    style: GoogleFonts.outfit(
                      color: const Color(0xFFFF6D00),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.dividerColor),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Status Filter
                _buildSectionHeader(theme, 'Lead Status'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children:
                      LeadStatus.values.map((status) {
                        final isSelected = _selectedStatus == status;
                        return ChoiceChip(
                          label: Text(status.label),
                          labelStyle: GoogleFonts.outfit(
                            color:
                                isSelected
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedStatus = selected ? status : null;
                            });
                          },
                          selectedColor: status.color,
                          backgroundColor: theme.cardColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color:
                                  isSelected
                                      ? Colors.transparent
                                      : theme.dividerColor,
                            ),
                          ),
                        );
                      }).toList(),
                ),

                const SizedBox(height: 24),

                // Business Type (Priority) Filter
                _buildSectionHeader(theme, 'Business Type'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children:
                      [
                        'Dealer',
                        'Sub-Dealer',
                        'Engineer',
                        'Architect',
                        'Individual/Home Owner',
                      ].map((type) {
                        // TODO: Revisit if specific business types are defined in an Enum or constant list
                        final isSelected = _selectedPriority == type;
                        return ChoiceChip(
                          label: Text(type),
                          labelStyle: GoogleFonts.outfit(
                            color:
                                isSelected
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedPriority = selected ? type : null;
                            });
                          },
                          selectedColor: const Color(0xFFFF6D00),
                          backgroundColor: theme.cardColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color:
                                  isSelected
                                      ? Colors.transparent
                                      : theme.dividerColor,
                            ),
                          ),
                        );
                      }).toList(),
                ),

                const SizedBox(height: 24),

                // Date Range Filter
                _buildSectionHeader(theme, 'Date Range'),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      initialDateRange: _selectedDateRange,
                      builder: (context, child) {
                        return Theme(
                          data: theme.copyWith(
                            colorScheme: theme.colorScheme.copyWith(
                              primary: const Color(0xFFFF6D00),
                              onPrimary: Colors.white,
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedDateRange = picked;
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: theme.disabledColor,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _selectedDateRange == null
                              ? 'Select Date Range'
                              : '${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.start)} - ${DateFormat('MMM dd, yyyy').format(_selectedDateRange!.end)}',
                          style: GoogleFonts.outfit(
                            color:
                                _selectedDateRange == null
                                    ? theme.disabledColor
                                    : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        if (_selectedDateRange != null)
                          IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () {
                              setState(() {
                                _selectedDateRange = null;
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Apply Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _handleApply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6D00),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Apply Filters',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Text(
      title.toUpperCase(),
      style: GoogleFonts.outfit(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: theme.disabledColor,
        letterSpacing: 1.2,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:intl/intl.dart'; // Removed
import '../../../widgets/custom_text_field.dart';
import '../../../core/responsiveness/screen_utils.dart';

class LeadFollowUpForm extends StatelessWidget {
  final TextEditingController followUpController;
  final TextEditingController notesController;
  final DateTime? selectedDate;
  final TimeOfDay selectedTime;
  final bool enableReminder;
  final Function(DateTime) onDateSelected;
  final Function(TimeOfDay) onTimeSelected;
  final Function(bool) onReminderChanged;

  const LeadFollowUpForm({
    super.key,
    required this.followUpController,
    required this.notesController,
    required this.selectedDate,
    required this.selectedTime,
    required this.enableReminder,
    required this.onDateSelected,
    required this.onTimeSelected,
    required this.onReminderChanged,
  });

  @override
  Widget build(BuildContext context) {
    bool isWide =
        ScreenUtils.isTablet(context) || ScreenUtils.isDesktop(context);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField(
          controller: notesController,
          label: 'Notes / Remarks',
          hint: 'Enter discussion details...',
          prefixIcon: Icons.note_alt_outlined,
          maxLines: 3,
        ),
        const SizedBox(height: 16),

        // Reminder Toggle
        SwitchListTile(
          value: enableReminder,
          onChanged: onReminderChanged,
          title: Text(
            'Enable Follow-up Reminder',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
          ),
          activeColor: theme.colorScheme.secondary,
          contentPadding: EdgeInsets.zero,
        ),

        if (enableReminder) ...[
          const SizedBox(height: 8),
          _buildRowOrColumn(
            isWide,
            children: [
              Expanded(
                flex: isWide ? 1 : 0,
                child: GestureDetector(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          selectedDate ??
                          DateTime.now().add(const Duration(days: 1)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      onDateSelected(date);
                    }
                  },
                  child: AbsorbPointer(
                    child: CustomTextField(
                      controller: followUpController,
                      label: 'Follow-up Date',
                      hint: 'Select Date',
                      prefixIcon: Icons.calendar_month_rounded,
                      validator: (value) {
                        if (enableReminder &&
                            (value == null || value.isEmpty)) {
                          return 'Select follow-up date';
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
                child: GestureDetector(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (time != null) {
                      onTimeSelected(time);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.withOpacity(0.5)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 12),
                            Text(
                              selectedTime.format(context),
                              style: GoogleFonts.outfit(fontSize: 16),
                            ),
                          ],
                        ),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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

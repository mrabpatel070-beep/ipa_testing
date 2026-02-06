import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/lead_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lead_provider.dart';
import '../../widgets/lead_card.dart';

class FollowUpLeadsScreen extends StatefulWidget {
  const FollowUpLeadsScreen({super.key});

  @override
  State<FollowUpLeadsScreen> createState() => _FollowUpLeadsScreenState();
}

class _FollowUpLeadsScreenState extends State<FollowUpLeadsScreen> {
  late DateTime _selectedDate;
  late DateTime _focusedMonth; // Tracks which month is currently visible
  bool _isCalendarVisible = false; // Hidden by default
  final Color primaryColor = const Color(0xFFFF6D00);
  Stream<List<LeadModel>>? _leadsStream;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  void _changeMonth(int offset) {
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + offset,
      );
    });
  }

  void _toggleCalendar() {
    setState(() {
      _isCalendarVisible = !_isCalendarVisible;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = context.watch<AuthProvider>();
    final leadProvider = context.watch<LeadProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Initialize stream once
    _leadsStream ??= leadProvider.getLeadsStream(
      user.companyId,
      userId: user.isAdmin ? null : user.uid,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Follow-Up Leads',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Icon(
                _isCalendarVisible
                    ? Icons.expand_less_rounded
                    : Icons.calendar_month_rounded,
                key: ValueKey(_isCalendarVisible),
              ),
            ),
            tooltip: _isCalendarVisible ? 'Close Calendar' : 'Open Calendar',
            onPressed: _toggleCalendar,
          ),
        ],
      ),
      body: StreamBuilder<List<LeadModel>>(
        stream: _leadsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error loading leads'));
          }

          final allLeads = snapshot.data ?? [];

          // Identify dates with follow-ups for dots
          final Set<String> activeDates =
              allLeads
                  .where((l) => l.followUpDate != null)
                  .map((l) => DateFormat('yyyy-MM-dd').format(l.followUpDate!))
                  .toSet();

          // Filter leads for selected date
          final filteredLeads =
              allLeads.where((lead) {
                if (lead.followUpDate == null) return false;
                final followUp = lead.followUpDate!;
                return followUp.year == _selectedDate.year &&
                    followUp.month == _selectedDate.month &&
                    followUp.day == _selectedDate.day;
              }).toList();

          return Column(
            children: [
              // Collapsible Month View Calendar
              AnimatedSize(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child:
                    _isCalendarVisible
                        ? Container(
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(24),
                              bottomRight: Radius.circular(24),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            children: [
                              // Month Navigation Header
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.chevron_left_rounded,
                                      ),
                                      onPressed: () => _changeMonth(-1),
                                      color: theme.iconTheme.color,
                                    ),
                                    Text(
                                      DateFormat(
                                        'MMMM yyyy',
                                      ).format(_focusedMonth),
                                      style: GoogleFonts.outfit(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.chevron_right_rounded,
                                      ),
                                      onPressed: () => _changeMonth(1),
                                      color: theme.iconTheme.color,
                                    ),
                                  ],
                                ),
                              ),

                              // Weekday Labels
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children:
                                      [
                                            'MON',
                                            'TUE',
                                            'WED',
                                            'THU',
                                            'FRI',
                                            'SAT',
                                            'SUN',
                                          ]
                                          .map(
                                            (day) => Expanded(
                                              child: Center(
                                                child: Text(
                                                  day,
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: theme
                                                        .colorScheme
                                                        .onSurface
                                                        .withOpacity(0.4),
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Days Grid
                              _buildCalendarGrid(context, activeDates),

                              // Jump to Today
                              TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    final now = DateTime.now();
                                    _selectedDate = now;
                                    _focusedMonth = DateTime(
                                      now.year,
                                      now.month,
                                    );
                                  });
                                },
                                icon: Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                  color: primaryColor,
                                ),
                                label: Text(
                                  'Jump to Today',
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                        : const SizedBox.shrink(),
              ),

              // Stylish Date Header Tape
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      primaryColor.withOpacity(0.1),
                      theme.scaffoldBackgroundColor,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: theme.dividerColor.withOpacity(0.1),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.event_note_rounded,
                        color: primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isSameDay(_selectedDate, DateTime.now())
                              ? "Today's Schedule"
                              : "Schedule For",
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                        Text(
                          DateFormat('EEEE, MMM d').format(_selectedDate),
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // List Content
              Expanded(
                child:
                    filteredLeads.isEmpty
                        ? LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(32),
                                        decoration: BoxDecoration(
                                          color: primaryColor.withOpacity(0.08),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.task_alt_rounded,
                                          size: 64,
                                          color: primaryColor.withOpacity(0.5),
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      Text(
                                        'All Caught Up!',
                                        style: GoogleFonts.outfit(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 40,
                                        ),
                                        child: Text(
                                          'No follow-ups scheduled for ${DateFormat('MMM d').format(_selectedDate)}. Enjoy your free time!',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.outfit(
                                            fontSize: 16,
                                            height: 1.5,
                                            color: theme.colorScheme.onSurface
                                                .withOpacity(0.5),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                        : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          physics: const BouncingScrollPhysics(),
                          itemCount: filteredLeads.length,
                          itemBuilder: (context, index) {
                            final lead = filteredLeads[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: LeadCard(
                                lead: lead,
                                showAddedBy: true,
                                onTap: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/lead-detail',
                                    arguments: {'lead': lead},
                                  );
                                },
                              ),
                            );
                          },
                        ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCalendarGrid(BuildContext context, Set<String> activeDates) {
    final theme = Theme.of(context);
    final daysInMonth = DateUtils.getDaysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    final firstDayOfMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month,
      1,
    );

    // Determine weekday offset (Mon=1, Sun=7). We want Mon to be first.
    final int weekdayOffset = firstDayOfMonth.weekday - 1;

    final List<Widget> dayWidgets = [];

    // Empty slots
    for (int i = 0; i < weekdayOffset; i++) {
      dayWidgets.add(const SizedBox());
    }

    // Actual days
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_focusedMonth.year, _focusedMonth.month, day);
      final isSelected = _isSameDay(date, _selectedDate);
      final isToday = _isSameDay(date, DateTime.now());
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      final hasEvents = activeDates.contains(dateKey);

      dayWidgets.add(
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedDate = date;
            });
          },
          child: Container(
            margin: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color:
                  isSelected
                      ? primaryColor
                      : (isToday
                          ? primaryColor.withOpacity(0.1)
                          : Colors.transparent),
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  day.toString(),
                  style: GoogleFonts.outfit(
                    color:
                        isSelected
                            ? Colors.white
                            : (isToday
                                ? primaryColor
                                : theme.colorScheme.onSurface),
                    fontWeight:
                        isSelected || isToday
                            ? FontWeight.bold
                            : FontWeight.w500,
                  ),
                ),
                if (hasEvents)
                  Positioned(
                    bottom: 6,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color:
                            isSelected ? Colors.white : const Color(0xFF4CAF50),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? primaryColor : theme.cardColor,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 7,
        childAspectRatio: 1.0,
        children: dayWidgets,
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

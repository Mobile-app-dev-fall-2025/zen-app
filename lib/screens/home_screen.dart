import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';

import '../theme.dart';
import 'journal_screen.dart';
import 'mood_tracker_screen.dart';
import 'resources_screen.dart';
import 'reminders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showFeatures = true;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Header(),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: _CoreConceptCard(),
              ),
              const SizedBox(height: 16),

              if (user != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: MoodCalendarCard(userId: user.uid),
                ),

              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _FeatureSection(
                  showFeatures: _showFeatures,
                  onToggle: () =>
                      setState(() => _showFeatures = !_showFeatures),
                  onOpenMood: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MoodTrackerScreen(),
                      ),
                    );
                  },
                  onOpenJournal: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const JournalScreen()),
                    );
                  },
                  onOpenResources: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ResourcesScreen(),
                      ),
                    );
                  },
                  onOpenReminders: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const RemindersScreen(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 24),

              const SizedBox(height: 24),
              if (user != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextButton.icon(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.headerGradientStart, AppColors.headerGradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mental Zen',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Mental Wellness Journal',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoreConceptCard extends StatelessWidget {
  const _CoreConceptCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Core Concept',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.accentBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mental Zen offers a private, secure harbor for your thoughts and emotions, providing gentle insights through structured journaling and mood tracking to help users understand their inner world and cultivate lasting mental wellness.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.9),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class MoodCalendarCard extends StatefulWidget {
  final String userId;

  const MoodCalendarCard({super.key, required this.userId});

  @override
  State<MoodCalendarCard> createState() => _MoodCalendarCardState();
}

class _MoodCalendarCardState extends State<MoodCalendarCard> {
  late DateTime _focusedDay;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final moodsRef = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .collection('moods')
        .orderBy('timestamp', descending: false)
        .limit(365); // last year; adjust if you like

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mood Calendar',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.accentBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'See how your mood changes over the month.',
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: moodsRef.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              // Map: day (YYYY-MM-DD) -> list of scores
              final Map<DateTime, List<int>> moodsByDay = {};
              for (final doc in docs) {
                final data = doc.data();
                final ts = data['timestamp'] as Timestamp?;
                final score = data['score'] as int?;
                if (ts == null || score == null) continue;

                final date = ts.toDate();
                final dayKey = DateTime(
                  date.year,
                  date.month,
                  date.day,
                ); // strip time

                moodsByDay.putIfAbsent(dayKey, () => []);
                moodsByDay[dayKey]!.add(score);
              }

              // Average score per day
              final Map<DateTime, double> avgByDay = {};
              moodsByDay.forEach((day, scores) {
                final avg =
                    scores.reduce((a, b) => a + b) / scores.length.toDouble();
                avgByDay[day] = avg;
              });

              return Column(
                children: [
                  TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2100, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: CalendarFormat.month,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: theme.textTheme.titleMedium!.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                      leftChevronIcon: const Icon(Icons.chevron_left),
                      rightChevronIcon: const Icon(Icons.chevron_right),
                    ),
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: theme.textTheme.labelSmall!.copyWith(
                        color: Colors.white70,
                      ),
                      weekendStyle: theme.textTheme.labelSmall!.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    calendarStyle: CalendarStyle(
                      outsideDaysVisible: false,
                      defaultTextStyle: theme.textTheme.bodyMedium!.copyWith(
                        color: Colors.white,
                      ),
                      weekendTextStyle: theme.textTheme.bodyMedium!.copyWith(
                        color: Colors.white,
                      ),
                      selectedDecoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accentBlue,
                      ),
                      todayDecoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentYellow,
                          width: 1.6,
                        ),
                      ),
                    ),
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, focusedDay) {
                        final key = DateTime(day.year, day.month, day.day);
                        final avgScore = avgByDay[key];

                        final bgColor = avgScore == null
                            ? null
                            : _moodColor(avgScore);

                        return _buildDayCircle(
                          context: context,
                          day: day.day,
                          background: bgColor,
                        );
                      },
                      todayBuilder: (context, day, focusedDay) {
                        final key = DateTime(day.year, day.month, day.day);
                        final avgScore = avgByDay[key];
                        final bgColor = avgScore == null
                            ? null
                            : _moodColor(avgScore);

                        return _buildDayCircle(
                          context: context,
                          day: day.day,
                          background: bgColor,
                          borderColor: AppColors.accentYellow,
                        );
                      },
                      selectedBuilder: (context, day, focusedDay) {
                        final key = DateTime(day.year, day.month, day.day);
                        final avgScore = avgByDay[key];
                        final bgColor = avgScore == null
                            ? AppColors.accentBlue
                            : _moodColor(avgScore);

                        return _buildDayCircle(
                          context: context,
                          day: day.day,
                          background: bgColor,
                          borderColor: Colors.white.withOpacity(0.9),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  _MoodLegend(),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDayCircle({
    required BuildContext context,
    required int day,
    Color? background,
    Color? borderColor,
  }) {
    final theme = Theme.of(context);
    return Center(
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: background ?? Colors.white.withOpacity(0.04),
          border: borderColor != null
              ? Border.all(color: borderColor, width: 1.4)
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '$day',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white),
        ),
      ),
    );
  }

  // Map average mood 1–5 to color
  Color _moodColor(double score) {
    if (score <= 1.5) {
      return const Color(0xFFDC2626); // very low - red
    } else if (score <= 2.5) {
      return const Color(0xFFF97316); // low - orange
    } else if (score <= 3.5) {
      return const Color(0xFFEAB308); // okay - yellow
    } else if (score <= 4.5) {
      return const Color(0xFF22C55E); // good - green
    } else {
      return const Color(0xFF22D3EE); // great - teal
    }
  }
}

class _MoodLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget dot(Color color, String label) {
      return Row(
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: Colors.white70),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        dot(const Color(0xFFDC2626), 'Very low'),
        dot(const Color(0xFFF97316), 'Low'),
        dot(const Color(0xFFEAB308), 'Okay'),
        dot(const Color(0xFF22C55E), 'Good'),
        dot(const Color(0xFF22D3EE), 'Great'),
      ],
    );
  }
}

class _FeatureSection extends StatelessWidget {
  final bool showFeatures;
  final VoidCallback onToggle;
  final VoidCallback onOpenMood;
  final VoidCallback onOpenJournal;
  final VoidCallback onOpenResources;
  final VoidCallback onOpenReminders;

  const _FeatureSection({
    required this.showFeatures,
    required this.onToggle,
    required this.onOpenMood,
    required this.onOpenJournal,
    required this.onOpenResources,
    required this.onOpenReminders,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.accentBlue,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Daily Checklist',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(
                    showFeatures
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
          if (showFeatures)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  FeatureCard(
                    weekLabel: '1',
                    title: 'Set your current mood for today',
                    onTap: onOpenMood,
                  ),
                  FeatureCard(
                    weekLabel: '2',
                    title: 'New Journal Entry',
                    onTap: onOpenJournal,
                  ),
                  FeatureCard(
                    weekLabel: '3',
                    title: 'Set Reminders',
                    isLong: true,
                    onTap: onOpenReminders,
                  ),
                  FeatureCard(
                    weekLabel: '4',
                    title: 'Mindfulness Resources',
                    onTap: onOpenResources,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class FeatureCard extends StatelessWidget {
  final String weekLabel;
  final String title;
  final bool isLong;
  final VoidCallback? onTap;

  const FeatureCard({
    super.key,
    required this.weekLabel,
    required this.title,
    this.isLong = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parts = isLong ? _splitTitle() : [title];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accentBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                weekLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < parts.length; i++) ...[
                    if (i == 0)
                      Text(
                        parts[i],
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    else
                      Text(
                        parts[i],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withOpacity(0.9),
                          height: 1.3,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _splitTitle() {
    final idx = title.indexOf(':');
    if (idx == -1) return [title];
    final heading = title.substring(0, idx);
    final body = title.substring(idx + 1).trim();
    return [heading, body];
  }
}

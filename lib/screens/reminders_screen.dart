import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text('Sign in to set gentle wellness reminders.'),
          ),
        ),
      );
    }

    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('settings')
        .doc('reminders');

    return Scaffold(
      appBar: AppBar(title: const Text('Wellness Reminders')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: docRef.snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};
          final model = ReminderSettings.fromMap(data);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Set light, supportive nudges for journaling, breathing and affirmations. You\'re always in control and can switch them off anytime.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 20),
              ReminderRow(
                title: 'Journal check-in',
                description: 'A short prompt to reflect on your day.',
                value: model.journalEnabled,
                time: model.journalTime,
                onChanged: (enabled) =>
                    _update(docRef, {'journalEnabled': enabled}),
                onTimeChanged: (time) => _update(docRef, {
                  'journalHour': time.hour,
                  'journalMinute': time.minute,
                }),
              ),
              const SizedBox(height: 12),
              ReminderRow(
                title: 'Breathing break',
                description: 'A quick breathing exercise to reset.',
                value: model.breathingEnabled,
                time: model.breathingTime,
                onChanged: (enabled) =>
                    _update(docRef, {'breathingEnabled': enabled}),
                onTimeChanged: (time) => _update(docRef, {
                  'breathingHour': time.hour,
                  'breathingMinute': time.minute,
                }),
              ),
              const SizedBox(height: 12),
              ReminderRow(
                title: 'Affirmation',
                description: 'A kind reminder that you\'re doing your best.',
                value: model.affirmationEnabled,
                time: model.affirmationTime,
                onChanged: (enabled) =>
                    _update(docRef, {'affirmationEnabled': enabled}),
                onTimeChanged: (time) => _update(docRef, {
                  'affirmationHour': time.hour,
                  'affirmationMinute': time.minute,
                }),
              ),
              const SizedBox(height: 20),
              Text(
                'Note: This screen only stores your preferences securely in Firestore. To actually deliver notifications, plug these times into local notifications or Firebase Cloud Messaging on each device.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.white70),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _update(
    DocumentReference<Map<String, dynamic>> docRef,
    Map<String, Object> data,
  ) async {
    await docRef.set(data, SetOptions(merge: true));
  }
}

class ReminderSettings {
  final bool journalEnabled;
  final TimeOfDay journalTime;
  final bool breathingEnabled;
  final TimeOfDay breathingTime;
  final bool affirmationEnabled;
  final TimeOfDay affirmationTime;

  ReminderSettings({
    required this.journalEnabled,
    required this.journalTime,
    required this.breathingEnabled,
    required this.breathingTime,
    required this.affirmationEnabled,
    required this.affirmationTime,
  });

  factory ReminderSettings.fromMap(Map<String, dynamic> map) {
    bool readBool(String key) => (map[key] as bool?) ?? false;

    TimeOfDay readTime(String hourKey, String minuteKey, int defaultHour) {
      final h = (map[hourKey] as int?) ?? defaultHour;
      final m = (map[minuteKey] as int?) ?? 0;
      return TimeOfDay(hour: h, minute: m);
    }

    return ReminderSettings(
      journalEnabled: readBool('journalEnabled'),
      journalTime: readTime('journalHour', 'journalMinute', 20),
      breathingEnabled: readBool('breathingEnabled'),
      breathingTime: readTime('breathingHour', 'breathingMinute', 15),
      affirmationEnabled: readBool('affirmationEnabled'),
      affirmationTime: readTime('affirmationHour', 'affirmationMinute', 9),
    );
  }
}

class ReminderRow extends StatelessWidget {
  final String title;
  final String description;
  final bool value;
  final TimeOfDay time;
  final ValueChanged<bool> onChanged;
  final ValueChanged<TimeOfDay> onTimeChanged;

  const ReminderRow({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.time,
    required this.onChanged,
    required this.onTimeChanged,
  });

  @override
  Widget build(BuildContext context) {
    String formatTime(TimeOfDay t) {
      final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
      final minute = t.minute.toString().padLeft(2, '0');
      final suffix = t.period == DayPeriod.am ? 'AM' : 'PM';
      return '$hour:$minute $suffix';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: time,
                    );
                    if (picked != null) onTimeChanged(picked);
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.schedule, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        formatTime(time),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

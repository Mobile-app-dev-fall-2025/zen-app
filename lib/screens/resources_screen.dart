import 'package:flutter/material.dart';

class ResourcesScreen extends StatelessWidget {
  const ResourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const resources = [
      _Resource(
        title: '1-minute grounding',
        description:
            'Pause, notice five things you can see, four you can touch, three you can hear, two you can smell and one you can taste.',
        tag: 'Anxiety / overwhelm',
      ),
      _Resource(
        title: 'Box breathing (4·4·4·4)',
        description:
            'Inhale for 4 seconds, hold for 4, exhale for 4, hold for 4. Repeat 4–6 times to calm your nervous system.',
        tag: 'Stress reset',
      ),
      _Resource(
        title: 'Evening reflection',
        description:
            'Write down one thing that was hard today, one thing you\'re grateful for, and one thing you\'re proud of.',
        tag: 'Gentle journaling',
      ),
      _Resource(
        title: 'Self-compassion check-in',
        description:
            'If a friend felt the way you feel right now, what would you say to them? Write that message to yourself.',
        tag: 'Inner critic',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Mindfulness Resources')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: resources.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final r = resources[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  r.tag,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                Text(
                  r.description,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Resource {
  final String title;
  final String description;
  final String tag;

  const _Resource({
    required this.title,
    required this.description,
    required this.tag,
  });
}

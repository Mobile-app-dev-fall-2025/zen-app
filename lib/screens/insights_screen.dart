import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import 'mood_tracker_screen.dart';

// Analytics screen
// NOTE: Does not analyze journal text content for privacy reasons.
// The only thing analyzed is consistency (whether an entry was added or not) and overall mood score.

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  static const int _daysToAnalyze = 30;
  static const int _daysForLineChart = 14;

  late final DateTime _today;
  late final DateTime _from;

  @override
  void initState() {
    super.initState();
    _today = _dateOnly(DateTime.now());
    _from = _today.subtract(const Duration(days: _daysToAnalyze - 1));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Insights & Analytics')),
      body: user == null
          ? const Center(child: Text('Sign in to view your insights.'))
          : FutureBuilder<_InsightsData>(
              future: _loadInsightsData(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load your insights right now.\n\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final data = snapshot.data;
                if (data == null || data.moods.isEmpty) {
                  return _EmptyInsights(
                    onOpenMood: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const MoodTrackerScreen(),
                        ),
                      );
                    },
                  );
                }

                final result = _InsightsEngine(
                  now: _today,
                ).compute(moods: data.moods, journalDays: data.journalDays);

                return _InsightsBody(
                  result: result,
                  moods: data.moods,
                  from: _from,
                  today: _today,
                );
              },
            ),
    );
  }

  Future<_InsightsData> _loadInsightsData(String userId) async {
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
    final moodsRef = userRef
        .collection('moods')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(_from))
        .orderBy('timestamp', descending: false);

    final journalRef = userRef
        .collection('journalEntries')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(_from))
        .orderBy('timestamp', descending: false);

    final moodsSnap = await moodsRef.get();
    final journalSnap = await journalRef.get();

    final moods = moodsSnap.docs
        .map((d) {
          final data = d.data();
          final score = (data['score'] as num?)?.toInt() ?? 3;
          final ts = data['timestamp'] as Timestamp?;
          final date = ts?.toDate();
          if (date == null) return null;
          return _MoodPoint(date: date, score: score.clamp(1, 5));
        })
        .whereType<_MoodPoint>()
        .toList(growable: false);

    final journalDays = journalSnap.docs
        .map((d) {
          final ts = (d.data())['timestamp'] as Timestamp?;
          final date = ts?.toDate();
          if (date == null) return null;
          return _dateOnly(date);
        })
        .whereType<DateTime>()
        .toSet();

    return _InsightsData(moods: moods, journalDays: journalDays);
  }
}

class _EmptyInsights extends StatelessWidget {
  final VoidCallback onOpenMood;

  const _EmptyInsights({required this.onOpenMood});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insights, size: 56, color: AppColors.accentBlue),
            const SizedBox(height: 12),
            Text(
              'No insights yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Add a few mood entries to unlock trends, streaks, and gentle insights.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onOpenMood,
              icon: const Icon(Icons.emoji_emotions_outlined),
              label: const Text('Track a mood'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightsBody extends StatelessWidget {
  final _InsightsResult result;
  final List<_MoodPoint> moods;
  final DateTime from;
  final DateTime today;

  const _InsightsBody({
    required this.result,
    required this.moods,
    required this.from,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final lineSeries = _dailySeries(moods, today, days: 14);
    final moodCounts = result.moodCounts;
    final insightLines = _buildGentleInsights(result);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle('Quick stats'),
          const SizedBox(height: 10),
          _StatGrid(result: result),
          const SizedBox(height: 18),
          _SectionTitle('Trends (last 14 days)'),
          const SizedBox(height: 10),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily mood average',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: _LineChart(points: lineSeries),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mood distribution',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: _BarChart(
                    values: [
                      moodCounts[1] ?? 0,
                      moodCounts[2] ?? 0,
                      moodCounts[3] ?? 0,
                      moodCounts[4] ?? 0,
                      moodCounts[5] ?? 0,
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '1 = very low … 5 = great',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: Colors.white54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionTitle('Gentle insights'),
          const SizedBox(height: 10),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in insightLines) ...[
                  _InsightRow(text: line),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: child,
    );
  }
}

class _StatGrid extends StatelessWidget {
  final _InsightsResult result;

  const _StatGrid({required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GridView.count(
      crossAxisCount: 2,
      childAspectRatio: 1.9,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _StatCard(
          label: 'Streak',
          value: '${result.streakDays}d',
          icon: Icons.local_fire_department_outlined,
        ),
        _StatCard(
          label: '7-day avg',
          value: result.avg7 == 0 ? '—' : result.avg7.toStringAsFixed(1),
          icon: Icons.show_chart,
        ),
        _StatCard(
          label: 'Most common',
          value: result.mostCommonScore == null
              ? '—'
              : '${result.mostCommonScore} ${emojis[result.mostCommonScore!]?.symbol ?? ''}',
          icon: Icons.emoji_emotions_outlined,
        ),
        _StatCard(
          label: 'Trend',
          value: result.weeklyDelta == null
              ? '—'
              : (result.weeklyDelta! >= 0
                    ? '+${result.weeklyDelta!.toStringAsFixed(1)}'
                    : result.weeklyDelta!.toStringAsFixed(1)),
          icon: Icons.trending_up,
          valueStyle: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: result.weeklyDelta == null
                ? Colors.white
                : (result.weeklyDelta! >= 0
                      ? const Color(0xFF7CFFB2)
                      : const Color(0xFFFF9AA8)),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final TextStyle? valueStyle;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.accentBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style:
                      valueStyle ??
                      theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final String text;

  const _InsightRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.auto_awesome, size: 18, color: AppColors.accentBlue),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.9),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

// Analytics engine

class _MoodPoint {
  final DateTime date;
  final int score;

  const _MoodPoint({required this.date, required this.score});
}

class _InsightsData {
  final List<_MoodPoint> moods;
  final Set<DateTime> journalDays;

  const _InsightsData({required this.moods, required this.journalDays});
}

class _InsightsResult {
  final int streakDays;
  final double avg7;
  final double avg30;
  final Map<int, int> moodCounts;
  final int? mostCommonScore;
  final double? weeklyDelta;
  final double? journalingDelta;
  final int? bestWeekday; // 1..7

  const _InsightsResult({
    required this.streakDays,
    required this.avg7,
    required this.avg30,
    required this.moodCounts,
    required this.mostCommonScore,
    required this.weeklyDelta,
    required this.journalingDelta,
    required this.bestWeekday,
  });
}

class _InsightsEngine {
  final DateTime now;

  const _InsightsEngine({required this.now});

  _InsightsResult compute({
    required List<_MoodPoint> moods,
    required Set<DateTime> journalDays,
  }) {
    final moodByDay = <DateTime, List<int>>{};
    for (final m in moods) {
      final d = _dateOnly(m.date);
      (moodByDay[d] ??= []).add(m.score);
    }

    final dailyAvg = <DateTime, double>{};
    for (final e in moodByDay.entries) {
      final values = e.value;
      dailyAvg[e.key] = values.reduce((a, b) => a + b) / values.length;
    }

    double avgOverDays(int days) {
      final start = now.subtract(Duration(days: days - 1));
      final values = <double>[];
      for (int i = 0; i < days; i++) {
        final d = _dateOnly(start.add(Duration(days: i)));
        final v = dailyAvg[d];
        if (v != null) values.add(v);
      }
      if (values.isEmpty) return 0;
      return values.reduce((a, b) => a + b) / values.length;
    }

    int streak() {
      int s = 0;
      DateTime d = now;
      while (dailyAvg.containsKey(d)) {
        s++;
        d = d.subtract(const Duration(days: 1));
      }
      return s;
    }

    Map<int, int> counts() {
      final map = <int, int>{};
      for (final m in moods) {
        map[m.score] = (map[m.score] ?? 0) + 1;
      }
      return map;
    }

    int? mostCommon(Map<int, int> counts) {
      if (counts.isEmpty) return null;
      int? best;
      int bestCount = -1;
      for (final e in counts.entries) {
        if (e.value > bestCount) {
          bestCount = e.value;
          best = e.key;
        }
      }
      return best;
    }

    double? weeklyDelta() {
      // this week: last 7 days incl today
      // last week: 7 days before that
      final thisWeekStart = now.subtract(const Duration(days: 6));
      final lastWeekStart = now.subtract(const Duration(days: 13));
      final lastWeekEnd = now.subtract(const Duration(days: 7));

      double avgRange(DateTime start, DateTime end) {
        final values = <double>[];
        DateTime d = start;
        while (!d.isAfter(end)) {
          final v = dailyAvg[d];
          if (v != null) values.add(v);
          d = d.add(const Duration(days: 1));
        }
        if (values.isEmpty) return 0;
        return values.reduce((a, b) => a + b) / values.length;
      }

      final a = avgRange(thisWeekStart, now);
      final b = avgRange(lastWeekStart, lastWeekEnd);
      if (a == 0 && b == 0) return null;
      return a - b;
    }

    double? journalDelta() {
      if (journalDays.isEmpty) return null;
      final on = <double>[];
      final off = <double>[];
      for (final e in dailyAvg.entries) {
        if (journalDays.contains(e.key)) {
          on.add(e.value);
        } else {
          off.add(e.value);
        }
      }
      if (on.isEmpty || off.isEmpty) return null;
      double avg(List<double> xs) => xs.reduce((a, b) => a + b) / xs.length;
      return avg(on) - avg(off);
    }

    int? bestWeekday() {
      // weekday 1..7
      final sums = <int, double>{};
      final cnts = <int, int>{};
      for (final e in dailyAvg.entries) {
        final wd = e.key.weekday;
        sums[wd] = (sums[wd] ?? 0) + e.value;
        cnts[wd] = (cnts[wd] ?? 0) + 1;
      }
      if (cnts.isEmpty) return null;
      int? best;
      double bestAvg = -1;
      for (final wd in cnts.keys) {
        final a = sums[wd]! / cnts[wd]!;
        if (a > bestAvg) {
          bestAvg = a;
          best = wd;
        }
      }
      return best;
    }

    final c = counts();
    return _InsightsResult(
      streakDays: streak(),
      avg7: avgOverDays(7),
      avg30: avgOverDays(30),
      moodCounts: c,
      mostCommonScore: mostCommon(c),
      weeklyDelta: weeklyDelta(),
      journalingDelta: journalDelta(),
      bestWeekday: bestWeekday(),
    );
  }
}

List<String> _buildGentleInsights(_InsightsResult r) {
  final lines = <String>[];

  if (r.streakDays > 0) {
    lines.add(
      'You’ve logged your mood ${r.streakDays} day${r.streakDays == 1 ? '' : 's'} in a row.',
    );
  }

  if (r.avg7 > 0) {
    lines.add('Your 7-day mood average is ${r.avg7.toStringAsFixed(1)}.');
  }
  if (r.avg30 > 0) {
    lines.add('Your 30-day mood average is ${r.avg30.toStringAsFixed(1)}.');
  }

  if (r.weeklyDelta != null && r.weeklyDelta!.abs() >= 0.2) {
    final d = r.weeklyDelta!;
    lines.add(
      d >= 0
          ? 'Your mood is trending up this week (+${d.toStringAsFixed(1)} vs last week).'
          : 'Your mood is trending down this week (${d.toStringAsFixed(1)} vs last week).',
    );
  }

  if (r.bestWeekday != null) {
    lines.add(
      'Your strongest days tend to be ${_weekdayName(r.bestWeekday!)}.',
    );
  }

  if (r.journalingDelta != null && r.journalingDelta!.abs() >= 0.2) {
    final d = r.journalingDelta!;
    lines.add(
      d >= 0
          ? 'On days you journal, your mood is higher on average (+${d.toStringAsFixed(1)}).'
          : 'On days you journal, your mood is a bit lower on average (${d.toStringAsFixed(1)}).',
    );
  }

  if (lines.isEmpty) {
    lines.add('Keep tracking your mood to unlock more insights.');
  }

  // Remove any accidental blank entries.
  return lines.where((e) => e.trim().isNotEmpty).toList(growable: false);
}

String _weekdayName(int weekday) {
  switch (weekday) {
    case 1:
      return 'Monday';
    case 2:
      return 'Tuesday';
    case 3:
      return 'Wednesday';
    case 4:
      return 'Thursday';
    case 5:
      return 'Friday';
    case 6:
      return 'Saturday';
    case 7:
      return 'Sunday';
    default:
      return 'this day';
  }
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

List<double> _dailySeries(
  List<_MoodPoint> moods,
  DateTime today, {
  required int days,
}) {
  // Build daily averages; return a fixed-length series aligned to [today-days+1 .. today]
  final moodByDay = <DateTime, List<int>>{};
  for (final m in moods) {
    final d = _dateOnly(m.date);
    (moodByDay[d] ??= []).add(m.score);
  }
  final start = today.subtract(Duration(days: days - 1));
  final series = <double>[];
  for (int i = 0; i < days; i++) {
    final d = _dateOnly(start.add(Duration(days: i)));
    final list = moodByDay[d];
    if (list == null || list.isEmpty) {
      series.add(double.nan);
    } else {
      series.add(list.reduce((a, b) => a + b) / list.length);
    }
  }
  return series;
}

// Charts

class _LineChart extends StatelessWidget {
  final List<double> points;

  const _LineChart({required this.points});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _LineChartPainter(points: points));
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> points;

  _LineChartPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final paintLine = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final paintGrid = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1;

    // grid
    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paintGrid);
    }

    // map mood avg (1..5) to y
    double toY(double v) {
      final clamped = v.clamp(1.0, 5.0);
      final t = (clamped - 1) / 4; // 0..1
      return size.height * (1 - t);
    }

    final validIdx = <int>[];
    for (int i = 0; i < points.length; i++) {
      if (!points[i].isNaN) validIdx.add(i);
    }
    if (validIdx.length < 2) return;

    final path = Path();
    for (int j = 0; j < validIdx.length; j++) {
      final i = validIdx[j];
      final x = size.width * (i / math.max(1, points.length - 1));
      final y = toY(points[i]);
      if (j == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paintLine);

    // draw dots
    final dotPaint = Paint()
      ..color = const Color(0xFF3F8CFF)
      ..style = PaintingStyle.fill;
    for (final i in validIdx) {
      final x = size.width * (i / math.max(1, points.length - 1));
      final y = toY(points[i]);
      canvas.drawCircle(Offset(x, y), 3.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _BarChart extends StatelessWidget {
  final List<int> values;

  const _BarChart({required this.values});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _BarChartPainter(values: values));
  }
}

class _BarChartPainter extends CustomPainter {
  final List<int> values;

  _BarChartPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = values.isEmpty ? 0 : values.reduce(math.max);
    if (maxVal == 0) {
      final t = TextPainter(
        text: TextSpan(
          text: 'No data yet',
          style: TextStyle(color: Colors.white.withOpacity(0.6)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(
        canvas,
        Offset((size.width - t.width) / 2, (size.height - t.height) / 2),
      );
      return;
    }

    final barPaint = Paint()
      ..color = const Color(0xFF3F8CFF)
      ..style = PaintingStyle.fill;

    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.fill;

    final n = values.length;
    final gap = 10.0;
    final totalGap = gap * (n - 1);
    final barW = (size.width - totalGap) / n;

    for (int i = 0; i < n; i++) {
      final x = i * (barW + gap);
      final h = (values[i] / maxVal) * size.height;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, barW, h),
        const Radius.circular(8),
      );

      final rBg = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 0, barW, size.height),
        const Radius.circular(8),
      );
      canvas.drawRRect(rBg, bgPaint);
      canvas.drawRRect(r, barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.values != values;
  }
}

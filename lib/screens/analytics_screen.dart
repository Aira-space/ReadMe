import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../logic/analytics_service.dart';
import '../widgets/common.dart';
import 'home_shell.dart';

/// Reading Analytics Screen (UI mockup 6).
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.data});

  final LibraryData data;

  @override
  Widget build(BuildContext context) {
    final a = ReadingAnalytics.from(books: data.books, records: data.records);
    final months = a.completedPerMonth.keys.toList();
    final categories = a.booksPerCategory.entries.toList()
      ..sort((x, y) => y.value.compareTo(x.value));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Reading Analytics',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        // Two rows of two tiles. Each tile takes the height its content
        // needs, so it never overflows on small screens or large fonts.
        Row(
          children: [
            Expanded(
              child: StatCard(
                  label: 'Books Completed',
                  value: '${a.completed}',
                  icon: Icons.check_circle_outline,
                  color: AppTheme.completedColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                  label: 'Pages Read',
                  value: '${a.pagesRead}',
                  icon: Icons.description_outlined),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: StatCard(
                  label: 'Reading Streak',
                  value: '${a.readingStreak} ${a.readingStreak == 1 ? 'day' : 'days'}',
                  icon: Icons.local_fire_department_outlined,
                  color: Colors.deepOrange),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                  label: 'Completion Rate',
                  value: '${(a.completionRate * 100).round()}%',
                  icon: Icons.pie_chart_outline,
                  color: AppTheme.readingColor),
            ),
          ],
        ),
        const SectionTitle('Reading Progress'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: a.completionRate,
                        strokeWidth: 12,
                        color: AppTheme.completedColor,
                        backgroundColor: Colors.grey.shade200,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${a.totalBooks}',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                        const Text('Total Books', style: TextStyle(fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _legend(ReadingStatus.completed, a.completed, a.totalBooks),
                    _legend(ReadingStatus.reading, a.reading, a.totalBooks),
                    _legend(ReadingStatus.unread, a.unread, a.totalBooks),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Books Completed (last 6 months)'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: SimpleBarChart(
            labels: [for (final m in months) monthLabel(m.month)],
            values: [for (final m in months) a.completedPerMonth[m]!],
          ),
        ),
        const SectionTitle('Books by Category'),
        if (categories.isEmpty)
          Text('No books yet.', style: TextStyle(color: Colors.grey.shade600))
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(width: 110, child: Text(c.key)),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: c.value / a.totalBooks,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(6),
                            color: AppTheme.primary,
                            backgroundColor: Colors.grey.shade200,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${c.value}'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _legend(ReadingStatus s, int count, int total) {
    final pct = total == 0 ? 0 : (count / total * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.circle, size: 12, color: statusColor(s)),
          const SizedBox(width: 8),
          Expanded(child: Text(s.label)),
          Text('$count ($pct%)'),
        ],
      ),
    );
  }
}

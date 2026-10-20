import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../logic/analytics_service.dart';
import '../logic/recommendation_engine.dart';
import '../services/app_scope.dart';
import '../widgets/common.dart';
import 'book/book_detail_screen.dart';
import 'home_shell.dart';

/// Dashboard Screen (UI mockup 3): library overview, recommendations
/// ("Recommended for You") and recent activity. Also acts as the
/// motivational dashboard from the flowchart.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.data,
    required this.onSeeLibrary,
  });

  final LibraryData data;
  final VoidCallback onSeeLibrary;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).auth.currentUser;
    final name = (user?.displayName?.isNotEmpty ?? false)
        ? user!.displayName!
        : 'Reader';
    final stats =
        ReadingAnalytics.from(books: data.books, records: data.records);
    final rec = RecommendationEngine().recommend(
      history: RecommendationEngine.historyFrom(data.books),
      collection: data.books,
    );
    final recent = data.books.take(5).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text('${_greeting()}, $name!',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text(_motivation(stats),
            style: TextStyle(color: Colors.grey.shade600)),
        const SizedBox(height: 16),

        // Library overview card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primary, AppTheme.primaryDark],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Library Overview',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _overview('${stats.totalBooks}', 'Total Books'),
                  _overview('${stats.completed}', 'Completed'),
                  _overview('${stats.reading}', 'Reading'),
                  _overview('${(stats.completionRate * 100).round()}%',
                      'Completion'),
                ],
              ),
            ],
          ),
        ),

        // Rule-Based Reading Recommendation
        SectionTitle(
          rec.mostReadCategory == null
              ? 'Recommended for You'
              : 'Recommended for You · ${rec.mostReadCategory}',
        ),
        if (rec.mostReadCategory == null)
          const _InfoCard(
            'Start reading or complete a book and ReadMe will recommend '
            'books from your favourite category.',
          )
        else if (rec.recommendations.isEmpty)
          _InfoCard(
            'You have finished every ${rec.mostReadCategory} book you own. '
            'Great job!',
          )
        else
          SizedBox(
            height: 175,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: rec.recommendations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final r = rec.recommendations[i];
                return GestureDetector(
                  onTap: () =>
                      AppScope.push(context, BookDetailScreen(bookId: r.book.id)),
                  child: SizedBox(
                    width: 95,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BookCover(book: r.book, width: 80),
                        const SizedBox(height: 6),
                        Text(r.book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12)),
                        Text(r.reason,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

        // Recent activity
        SectionTitle(
          'Recent Activity',
          action: TextButton(
              onPressed: onSeeLibrary, child: const Text('View All')),
        ),
        if (recent.isEmpty)
          const EmptyState(
            icon: Icons.auto_stories_outlined,
            message: 'Your library is empty.\nTap "Add Book" to add your first book.',
          )
        else
          for (final b in recent)
            BookTile(
              book: b,
              onTap: () => AppScope.push(context, BookDetailScreen(bookId: b.id)),
            ),
      ],
    );
  }

  String _motivation(ReadingAnalytics s) {
    if (s.readingStreak >= 3) {
      return 'You are on a ${s.readingStreak}-day reading streak. Keep it up!';
    }
    if (s.reading > 0) return 'Keep reading, you are doing great.';
    if (s.totalBooks > 0) return 'Pick a book and start reading today!';
    return 'Keep reading, keep growing.';
  }

  Widget _overview(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline, color: AppTheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

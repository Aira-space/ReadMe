import '../core/constants.dart';
import '../models/book.dart';
import '../models/reading_goal.dart';
import '../models/reading_record.dart';

/// Reading analytics calculated from the user's books and reading records.
class ReadingAnalytics {
  final int totalBooks;
  final int unread;
  final int reading;
  final int completed;
  final int pagesRead;
  final Map<String, int> booksPerCategory;

  /// Books completed in each of the last 6 months (oldest first).
  /// Key = DateTime(year, month).
  final Map<DateTime, int> completedPerMonth;

  /// Consecutive days (up to today) with at least one reading update.
  final int readingStreak;

  const ReadingAnalytics({
    required this.totalBooks,
    required this.unread,
    required this.reading,
    required this.completed,
    required this.pagesRead,
    required this.booksPerCategory,
    required this.completedPerMonth,
    required this.readingStreak,
  });

  double get completionRate => totalBooks == 0 ? 0 : completed / totalBooks;

  factory ReadingAnalytics.from({
    required List<Book> books,
    required List<ReadingRecord> records,
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();

    var unread = 0, reading = 0, completed = 0, pages = 0;
    final perCategory = <String, int>{};
    for (final b in books) {
      switch (b.status) {
        case ReadingStatus.unread:
          unread++;
        case ReadingStatus.reading:
          reading++;
          pages += b.currentPage;
        case ReadingStatus.completed:
          completed++;
          pages += b.totalPages > 0 ? b.totalPages : b.currentPage;
      }
      perCategory[b.category] = (perCategory[b.category] ?? 0) + 1;
    }

    // Last 6 months, oldest first.
    final perMonth = <DateTime, int>{};
    for (var i = 5; i >= 0; i--) {
      perMonth[DateTime(today.year, today.month - i)] = 0;
    }
    for (final b in books) {
      final d = b.dateCompleted;
      if (b.status != ReadingStatus.completed || d == null) continue;
      final key = DateTime(d.year, d.month);
      if (perMonth.containsKey(key)) perMonth[key] = perMonth[key]! + 1;
    }

    return ReadingAnalytics(
      totalBooks: books.length,
      unread: unread,
      reading: reading,
      completed: completed,
      pagesRead: pages,
      booksPerCategory: perCategory,
      completedPerMonth: perMonth,
      readingStreak: _streak(records, today),
    );
  }

  static int _streak(List<ReadingRecord> records, DateTime today) {
    final days = <DateTime>{
      for (final r in records)
        if (r.date != null) DateTime(r.date!.year, r.date!.month, r.date!.day),
    };
    var day = DateTime(today.year, today.month, today.day);
    // Allow the streak to continue if the user has not read yet today.
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (days.contains(day)) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }
}

/// Progress towards a [ReadingGoal].
class GoalProgress {
  final ReadingGoal goal;
  final int booksCompleted;

  const GoalProgress(this.goal, this.booksCompleted);

  double get fraction =>
      goal.targetBooks == 0 ? 0.0 : (booksCompleted / goal.targetBooks).clamp(0.0, 1.0);

  bool get achieved => booksCompleted >= goal.targetBooks;

  factory GoalProgress.from(ReadingGoal goal, List<Book> books) {
    final count = books
        .where((b) =>
            b.status == ReadingStatus.completed && goal.contains(b.dateCompleted))
        .length;
    return GoalProgress(goal, count);
  }
}

/// Simple achievement badges shown on the Goals screen
/// (Achievement entity in the ERD).
class Achievement {
  final String title;
  final String description;
  final bool earned;

  const Achievement(this.title, this.description, this.earned);

  static List<Achievement> evaluate(ReadingAnalytics a) {
    return [
      Achievement('First Book', 'Complete your first book', a.completed >= 1),
      Achievement('Bookworm', 'Complete 10 books', a.completed >= 10),
      Achievement('7-Day Streak', 'Read 7 days in a row', a.readingStreak >= 7),
      Achievement('Collector', 'Have 25 books in your library', a.totalBooks >= 25),
      Achievement('Page Turner', 'Read 1,000 pages', a.pagesRead >= 1000),
    ];
  }
}

import '../core/constants.dart';
import '../models/book.dart';

class Recommendation {
  final Book book;

  /// Short explanation shown to the user (keeps the rules transparent).
  final String reason;

  const Recommendation(this.book, this.reason);
}

class RecommendationResult {
  /// The user's most frequently read category, or null if there is no
  /// reading history yet.
  final String? mostReadCategory;

  /// How many books of each category the user has read.
  final Map<String, int> categoryFrequency;

  final List<Recommendation> recommendations;

  const RecommendationResult({
    required this.mostReadCategory,
    required this.categoryFrequency,
    required this.recommendations,
  });
}

/// Implementation of Algorithm 3.2 (Rule-Based Reading Recommendation).
///
/// Rules (Table 3.4):
/// * Book belongs to the most frequently read category -> eligible
/// * Status = Unread -> higher recommendation priority
/// * Status = Currently Reading -> "continue reading" recommendation
/// * Status = Completed -> excluded
class RecommendationEngine {
  /// [history] is the user's reading history (books they have started or
  /// finished). [collection] is the whole personal library.
  RecommendationResult recommend({
    required List<Book> history,
    required List<Book> collection,
  }) {
    // Step 1-2: count the frequency of each category in the reading history.
    final frequency = <String, int>{};
    for (final book in history) {
      frequency[book.category] = (frequency[book.category] ?? 0) + 1;
    }

    if (frequency.isEmpty) {
      return RecommendationResult(
        mostReadCategory: null,
        categoryFrequency: frequency,
        recommendations: const [],
      );
    }

    // Step 3: category with the highest frequency.
    // Ties are broken alphabetically so the result is always the same.
    final sorted = frequency.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    final mostRead = sorted.first.key;

    // Step 4-6: books in that category that are not completed.
    final unread = <Recommendation>[];
    final reading = <Recommendation>[];
    for (final book in collection) {
      if (book.category != mostRead) continue;
      if (book.status == ReadingStatus.completed) continue;

      if (book.status == ReadingStatus.unread) {
        unread.add(Recommendation(book, 'Unread $mostRead book you own'));
      } else {
        reading.add(Recommendation(book, 'Continue reading'));
      }
    }

    // Unread books first (higher priority), then continue-reading books.
    return RecommendationResult(
      mostReadCategory: mostRead,
      categoryFrequency: Map.fromEntries(sorted),
      recommendations: [...unread, ...reading],
    );
  }

  /// Default definition of reading history used by the app: every book the
  /// user has started (Currently Reading) or finished (Completed).
  static List<Book> historyFrom(List<Book> collection) {
    return collection
        .where((b) => b.status != ReadingStatus.unread)
        .toList();
  }
}

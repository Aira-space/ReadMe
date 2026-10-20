import '../core/constants.dart';
import '../models/book.dart';
import 'levenshtein.dart';

/// Outcome of the Intelligent Duplicate Detection Algorithm (Table 3.3).
enum DuplicateType {
  /// ISBN matches exactly -> "Duplicate Book Detected".
  exactIsbn,

  /// Title similarity >= 90% AND author similarity >= 90%
  /// -> "Potential Duplicate Book Detected".
  potential,

  /// No match -> save new book record.
  none,
}

class DuplicateResult {
  final DuplicateType type;
  final Book? matchedBook;
  final double titleSimilarity;
  final double authorSimilarity;

  const DuplicateResult({
    required this.type,
    this.matchedBook,
    this.titleSimilarity = 0,
    this.authorSimilarity = 0,
  });

  const DuplicateResult.none() : this(type: DuplicateType.none);

  bool get isDuplicate => type != DuplicateType.none;

  String get headline {
    switch (type) {
      case DuplicateType.exactIsbn:
        return 'Duplicate Book Detected';
      case DuplicateType.potential:
        return 'Potential Duplicate Book Detected';
      case DuplicateType.none:
        return 'Book Added Successfully';
    }
  }

  String get message {
    switch (type) {
      case DuplicateType.exactIsbn:
        return 'A book with the same ISBN already exists in your library.';
      case DuplicateType.potential:
        return 'The book may already exist in your personal collection.';
      case DuplicateType.none:
        return 'No duplicate found.';
    }
  }
}

/// Implementation of Algorithm 3.1 (Intelligent Duplicate Detection).
class DuplicateDetector {
  DuplicateDetector({this.threshold = kSimilarityThreshold});

  /// Similarity threshold in percent (default 90%).
  final double threshold;

  /// Text normalisation (Section 3.5.6):
  /// 1. convert to lowercase
  /// 2. ignore punctuation marks
  /// 3. remove unnecessary spaces (trim + collapse repeated spaces)
  static String normalizeText(String input) {
    final lower = input.toLowerCase();
    final noPunctuation = lower.replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), '');
    return noPunctuation.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// ISBN normalisation: remove spaces and hyphens, uppercase the 'X' check
  /// digit used by ISBN-10.
  static String normalizeIsbn(String input) {
    return input.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  }

  /// Checks [title], [author] and [isbn] against every book in [existing].
  ///
  /// [excludeBookId] skips one record, used when editing a book so it is not
  /// compared with itself.
  DuplicateResult check({
    required String title,
    required String author,
    required String isbn,
    required List<Book> existing,
    String? excludeBookId,
  }) {
    final newTitle = normalizeText(title);
    final newAuthor = normalizeText(author);
    final newIsbn = normalizeIsbn(isbn);

    for (final book in existing) {
      if (excludeBookId != null && book.id == excludeBookId) continue;

      final bookTitle = normalizeText(book.title);
      final bookAuthor = normalizeText(book.author);
      final bookIsbn = normalizeIsbn(book.isbn);

      // Stage 1: exact ISBN comparison.
      if (newIsbn.isNotEmpty && newIsbn == bookIsbn) {
        return DuplicateResult(
          type: DuplicateType.exactIsbn,
          matchedBook: book,
          titleSimilarity: similarityScore(newTitle, bookTitle),
          authorSimilarity: similarityScore(newAuthor, bookAuthor),
        );
      }

      // Stage 2: Levenshtein similarity of normalised title and author.
      final titleSim = similarityScore(newTitle, bookTitle);
      final authorSim = similarityScore(newAuthor, bookAuthor);

      if (titleSim >= threshold && authorSim >= threshold) {
        return DuplicateResult(
          type: DuplicateType.potential,
          matchedBook: book,
          titleSimilarity: titleSim,
          authorSimilarity: authorSim,
        );
      }
    }

    return const DuplicateResult.none();
  }
}

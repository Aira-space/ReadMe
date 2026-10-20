/// Shared constants used across the ReadMe application.
library;

/// Reading status values (Chapter 3: Unread, Currently Reading, Completed).
enum ReadingStatus {
  unread('Unread'),
  reading('Currently Reading'),
  completed('Completed');

  const ReadingStatus(this.label);
  final String label;

  static ReadingStatus fromName(String? name) {
    return ReadingStatus.values.firstWhere(
      (s) => s.name == name,
      orElse: () => ReadingStatus.unread,
    );
  }
}

/// Physical condition of a book (Book.Condition in the ERD).
const List<String> kBookConditions = [
  'New',
  'Like New',
  'Good',
  'Fair',
  'Poor',
];

/// Book categories (Category entity in the ERD).
const List<String> kBookCategories = [
  'Fantasy',
  'Mystery',
  'Romance',
  'Science Fiction',
  'Thriller',
  'Horror',
  'Self-Help',
  'Biography',
  'History',
  'Business',
  'Religion',
  'Education',
  'Technology',
  'Children',
  'Comics',
  'Other',
];

/// Similarity threshold for the Intelligent Duplicate Detection Algorithm
/// (Section 3.5.6: 90%).
const double kSimilarityThreshold = 90.0;

/// Firestore collection names.
class Collections {
  static const users = 'users';
  static const books = 'books';
  static const readingRecords = 'readingRecords';
  static const goals = 'goals';
}

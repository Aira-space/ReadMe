import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

/// Book entity (ERD: BookID, UserID, Title, Author, ISBN, CategoryID,
/// Condition, DateAdded) plus the current reading state so the library can
/// be shown without loading every Reading Record.
class Book {
  final String id;
  final String userId;
  final String title;
  final String author;
  final String isbn;
  final String category;
  final String condition;

  /// Physical seal (thesis 4.2.4): true = Sealed, false = Unsealed.
  final bool sealed;

  /// Cover photo version. 0 = no photo; otherwise the time the photo was
  /// last changed (the photo itself is stored in users/{uid}/covers/{bookId}).
  final int coverVersion;
  final ReadingStatus status;
  final int totalPages;
  final int currentPage;
  final int rating; // 0 = not rated, 1-5 stars
  final String notes;
  final DateTime? dateAdded;
  final DateTime? dateStarted;
  final DateTime? dateCompleted;

  const Book({
    this.id = '',
    this.userId = '',
    required this.title,
    required this.author,
    this.isbn = '',
    this.category = 'Other',
    this.condition = 'Good',
    this.sealed = false,
    this.coverVersion = 0,
    this.status = ReadingStatus.unread,
    this.totalPages = 0,
    this.currentPage = 0,
    this.rating = 0,
    this.notes = '',
    this.dateAdded,
    this.dateStarted,
    this.dateCompleted,
  });

  /// True when the user has added a cover photo.
  bool get hasCover => coverVersion > 0;

  /// Reading progress between 0.0 and 1.0.
  double get progress {
    if (status == ReadingStatus.completed) return 1.0;
    if (totalPages <= 0) return 0.0;
    return (currentPage / totalPages).clamp(0.0, 1.0);
  }

  factory Book.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Book(
      id: doc.id,
      userId: d['userId'] as String? ?? '',
      title: d['title'] as String? ?? '',
      author: d['author'] as String? ?? '',
      isbn: d['isbn'] as String? ?? '',
      category: d['category'] as String? ?? 'Other',
      condition: d['condition'] as String? ?? 'Good',
      sealed: d['sealed'] as bool? ?? false,
      coverVersion: (d['coverVersion'] as num?)?.toInt() ?? 0,
      status: ReadingStatus.fromName(d['status'] as String?),
      totalPages: (d['totalPages'] as num?)?.toInt() ?? 0,
      currentPage: (d['currentPage'] as num?)?.toInt() ?? 0,
      rating: (d['rating'] as num?)?.toInt() ?? 0,
      notes: d['notes'] as String? ?? '',
      dateAdded: _toDate(d['dateAdded']),
      dateStarted: _toDate(d['dateStarted']),
      dateCompleted: _toDate(d['dateCompleted']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'author': author,
      'isbn': isbn,
      'category': category,
      'condition': condition,
      'sealed': sealed,
      'coverVersion': coverVersion,
      'status': status.name,
      'totalPages': totalPages,
      'currentPage': currentPage,
      'rating': rating,
      'notes': notes,
      'dateAdded': dateAdded != null
          ? Timestamp.fromDate(dateAdded!)
          : FieldValue.serverTimestamp(),
      'dateStarted':
          dateStarted != null ? Timestamp.fromDate(dateStarted!) : null,
      'dateCompleted':
          dateCompleted != null ? Timestamp.fromDate(dateCompleted!) : null,
    };
  }

  Book copyWith({
    String? id,
    String? userId,
    String? title,
    String? author,
    String? isbn,
    String? category,
    String? condition,
    bool? sealed,
    int? coverVersion,
    ReadingStatus? status,
    int? totalPages,
    int? currentPage,
    int? rating,
    String? notes,
    DateTime? dateAdded,
    DateTime? dateStarted,
    DateTime? dateCompleted,
    bool clearDateStarted = false,
    bool clearDateCompleted = false,
  }) {
    return Book(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      author: author ?? this.author,
      isbn: isbn ?? this.isbn,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      sealed: sealed ?? this.sealed,
      coverVersion: coverVersion ?? this.coverVersion,
      status: status ?? this.status,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      dateAdded: dateAdded ?? this.dateAdded,
      dateStarted:
          clearDateStarted ? null : (dateStarted ?? this.dateStarted),
      dateCompleted:
          clearDateCompleted ? null : (dateCompleted ?? this.dateCompleted),
    );
  }
}

DateTime? _toDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

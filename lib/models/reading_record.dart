import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

/// Reading Record entity (ERD: RecordID, UserID, BookID, ReadingStatus,
/// CurrentPage, Notes, ...). One record is written every time the user
/// updates a book's reading status or progress, so a book has many records.
class ReadingRecord {
  final String id;
  final String userId;
  final String bookId;
  final String bookTitle;
  final String category;
  final ReadingStatus status;
  final int currentPage;
  final int pagesRead; // pages read in this update (for analytics)
  final String notes;
  final DateTime? date;

  const ReadingRecord({
    this.id = '',
    required this.userId,
    required this.bookId,
    required this.bookTitle,
    required this.category,
    required this.status,
    this.currentPage = 0,
    this.pagesRead = 0,
    this.notes = '',
    this.date,
  });

  factory ReadingRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final ts = d['date'];
    return ReadingRecord(
      id: doc.id,
      userId: d['userId'] as String? ?? '',
      bookId: d['bookId'] as String? ?? '',
      bookTitle: d['bookTitle'] as String? ?? '',
      category: d['category'] as String? ?? 'Other',
      status: ReadingStatus.fromName(d['status'] as String?),
      currentPage: (d['currentPage'] as num?)?.toInt() ?? 0,
      pagesRead: (d['pagesRead'] as num?)?.toInt() ?? 0,
      notes: d['notes'] as String? ?? '',
      date: ts is Timestamp ? ts.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'bookId': bookId,
      'bookTitle': bookTitle,
      'category': category,
      'status': status.name,
      'currentPage': currentPage,
      'pagesRead': pagesRead,
      'notes': notes,
      'date': date != null
          ? Timestamp.fromDate(date!)
          : FieldValue.serverTimestamp(),
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Reading Goal entity (ERD: GoalID, UserID, TargetBooks, TargetYear,
/// BooksCompleted, StartDate, EndDate).
///
/// BooksCompleted is calculated live from the user's completed books instead
/// of being stored, so it can never go out of sync.
class ReadingGoal {
  final String id;
  final String userId;
  final String title;
  final int targetBooks;
  final DateTime startDate;
  final DateTime endDate;

  const ReadingGoal({
    this.id = '',
    required this.userId,
    required this.title,
    required this.targetBooks,
    required this.startDate,
    required this.endDate,
  });

  /// Yearly goal for [year] (1 Jan to 31 Dec).
  factory ReadingGoal.yearly({
    required String userId,
    required int year,
    required int targetBooks,
  }) {
    return ReadingGoal(
      userId: userId,
      title: '$year Reading Goal',
      targetBooks: targetBooks,
      startDate: DateTime(year, 1, 1),
      endDate: DateTime(year, 12, 31, 23, 59, 59),
    );
  }

  int get targetYear => startDate.year;

  bool contains(DateTime? date) {
    if (date == null) return false;
    return !date.isBefore(startDate) && !date.isAfter(endDate);
  }

  factory ReadingGoal.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return ReadingGoal(
      id: doc.id,
      userId: d['userId'] as String? ?? '',
      title: d['title'] as String? ?? 'Reading Goal',
      targetBooks: (d['targetBooks'] as num?)?.toInt() ?? 0,
      startDate: (d['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (d['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'targetBooks': targetBooks,
      'targetYear': targetYear,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
    };
  }
}

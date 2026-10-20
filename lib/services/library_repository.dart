import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/book.dart';
import '../models/reading_goal.dart';
import '../models/reading_record.dart';

/// Data layer: all Cloud Firestore reads and writes for one signed-in user.
///
/// Firestore layout (every user's data lives under their own document, which
/// makes the security rules simple: a user can only touch users/{their uid}):
///
///   users/{uid}                          -> User
///   users/{uid}/books/{bookId}           -> Book
///   users/{uid}/readingRecords/{recId}   -> Reading Record
///   users/{uid}/goals/{goalId}           -> Reading Goal
///   users/{uid}/covers/{bookId}          -> Book cover photo (bytes)
class LibraryRepository {
  LibraryRepository(this.uid, {FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection(Collections.users).doc(uid);

  CollectionReference<Map<String, dynamic>> get _books =>
      _userDoc.collection(Collections.books);

  CollectionReference<Map<String, dynamic>> get _records =>
      _userDoc.collection(Collections.readingRecords);

  CollectionReference<Map<String, dynamic>> get _goals =>
      _userDoc.collection(Collections.goals);

  // ---------------------------------------------------------------- Books

  Stream<List<Book>> watchBooks() {
    return _books
        .orderBy('dateAdded', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Book.fromDoc).toList());
  }

  Stream<Book?> watchBook(String bookId) {
    return _books
        .doc(bookId)
        .snapshots()
        .map((d) => d.exists ? Book.fromDoc(d) : null);
  }

  /// Retrieves existing records before duplicate comparison
  /// (Integration test: "Duplicate Detection - Firestore").
  Future<List<Book>> getBooks() async {
    final snap = await _books.get();
    return snap.docs.map(Book.fromDoc).toList();
  }

  /// A new, unused book ID (lets the cover photo be saved before the book).
  String newBookId() => _books.doc().id;

  Future<String> addBook(Book book, {String? id}) async {
    final now = DateTime.now();
    var toSave = book.copyWith(userId: uid);
    if (toSave.status != ReadingStatus.unread && toSave.dateStarted == null) {
      toSave = toSave.copyWith(dateStarted: now);
    }
    if (toSave.status == ReadingStatus.completed &&
        toSave.dateCompleted == null) {
      toSave = toSave.copyWith(
        dateCompleted: now,
        currentPage: toSave.totalPages,
      );
    }

    final ref = id != null ? _books.doc(id) : _books.doc();
    final batch = _db.batch();
    batch.set(ref, toSave.toMap());
    if (toSave.status != ReadingStatus.unread) {
      batch.set(_records.doc(), _recordFor(ref.id, toSave, toSave.currentPage).toMap());
    }
    await batch.commit();
    return ref.id;
  }

  /// Saves edits to book details (title, author, ISBN, category, ...).
  /// If the status or page changed, a Reading Record is also written.
  Future<void> updateBook(Book oldBook, Book newBook) async {
    final updated = _applyStatusDates(oldBook, newBook);
    final batch = _db.batch();
    batch.update(_books.doc(oldBook.id), updated.toMap());
    if (oldBook.status != updated.status ||
        oldBook.currentPage != updated.currentPage) {
      final pagesRead = (updated.currentPage - oldBook.currentPage)
          .clamp(0, 1 << 30)
          .toInt();
      batch.set(_records.doc(), _recordFor(oldBook.id, updated, pagesRead).toMap());
    }
    await batch.commit();
  }

  /// Updates reading status / current page (Use case: Update Reading Progress).
  Future<void> updateProgress(
    Book book, {
    required ReadingStatus status,
    required int currentPage,
    String notes = '',
  }) async {
    var page = currentPage;
    if (status == ReadingStatus.completed && book.totalPages > 0) {
      page = book.totalPages;
    }
    if (status == ReadingStatus.unread) page = 0;
    final newBook = book.copyWith(status: status, currentPage: page);
    final updated = _applyStatusDates(book, newBook);
    final pagesRead = (page - book.currentPage).clamp(0, 1 << 30).toInt();

    final batch = _db.batch();
    batch.update(_books.doc(book.id), updated.toMap());
    batch.set(
      _records.doc(),
      ReadingRecord(
        userId: uid,
        bookId: book.id,
        bookTitle: book.title,
        category: book.category,
        status: status,
        currentPage: page,
        pagesRead: pagesRead,
        notes: notes,
      ).toMap(),
    );
    await batch.commit();
  }

  /// Deletes a book and all of its reading records.
  Future<void> deleteBook(String bookId) async {
    final records = await _records.where('bookId', isEqualTo: bookId).get();
    final batch = _db.batch();
    for (final r in records.docs) {
      batch.delete(r.reference);
    }
    batch.delete(_books.doc(bookId));
    batch.delete(_userDoc.collection('covers').doc(bookId)); // cover photo
    await batch.commit();
  }

  Book _applyStatusDates(Book oldBook, Book newBook) {
    var b = newBook;
    final now = DateTime.now();
    if (b.status == ReadingStatus.unread) {
      b = b.copyWith(clearDateStarted: true, clearDateCompleted: true);
    } else {
      if (b.dateStarted == null) b = b.copyWith(dateStarted: now);
      if (b.status == ReadingStatus.completed) {
        if (oldBook.status != ReadingStatus.completed || b.dateCompleted == null) {
          b = b.copyWith(dateCompleted: now);
        }
      } else {
        b = b.copyWith(clearDateCompleted: true);
      }
    }
    // Keep the original date added.
    return b.copyWith(dateAdded: oldBook.dateAdded ?? now, userId: uid);
  }

  ReadingRecord _recordFor(String bookId, Book b, int pagesRead) {
    return ReadingRecord(
      userId: uid,
      bookId: bookId,
      bookTitle: b.title,
      category: b.category,
      status: b.status,
      currentPage: b.currentPage,
      pagesRead: pagesRead,
    );
  }

  // ------------------------------------------------------ Reading records

  Stream<List<ReadingRecord>> watchRecords({int limit = 500}) {
    return _records
        .orderBy('date', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => s.docs.map(ReadingRecord.fromDoc).toList());
  }

  /// Reading records of one book, newest first. Sorted on the device so no
  /// composite Firestore index is needed.
  Stream<List<ReadingRecord>> watchRecordsForBook(String bookId) {
    return _records.where('bookId', isEqualTo: bookId).snapshots().map((s) {
      final list = s.docs.map(ReadingRecord.fromDoc).toList();
      list.sort((a, b) =>
          (b.date ?? DateTime.now()).compareTo(a.date ?? DateTime.now()));
      return list;
    });
  }

  /// Saves only the rating (1-5 stars).
  Future<void> setRating(String bookId, int rating) {
    return _books.doc(bookId).update({'rating': rating.clamp(0, 5)});
  }

  // --------------------------------------------------------------- Goals

  Stream<List<ReadingGoal>> watchGoals() {
    return _goals
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((s) => s.docs.map(ReadingGoal.fromDoc).toList());
  }

  Future<void> saveGoal(ReadingGoal goal) {
    if (goal.id.isEmpty) return _goals.add(goal.toMap());
    return _goals.doc(goal.id).set(goal.toMap());
  }

  Future<void> deleteGoal(String goalId) => _goals.doc(goalId).delete();
}

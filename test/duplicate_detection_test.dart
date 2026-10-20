// Functional tests for the Intelligent Duplicate Detection Algorithm
// (Section 3.5.6, Table 3.3). Run with:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:readme_app/logic/duplicate_detector.dart';
import 'package:readme_app/logic/levenshtein.dart';
import 'package:readme_app/models/book.dart';

void main() {
  group('Levenshtein Distance', () {
    test('identical strings have distance 0', () {
      expect(levenshteinDistance('atomic habits', 'atomic habits'), 0);
    });

    test('classic example kitten -> sitting = 3', () {
      expect(levenshteinDistance('kitten', 'sitting'), 3);
    });

    test('empty string distance equals other length', () {
      expect(levenshteinDistance('', 'abc'), 3);
      expect(levenshteinDistance('abc', ''), 3);
    });

    test('Figure 3.17: "Atomic Habits" vs "Atomic Habit" = 92.31%', () {
      expect(levenshteinDistance('Atomic Habits', 'Atomic Habit'), 1);
      expect(similarityScore('Atomic Habits', 'Atomic Habit'),
          closeTo(92.31, 0.01));
    });
  });

  group('Normalisation', () {
    test('case, spaces and punctuation are ignored', () {
      expect(DuplicateDetector.normalizeText('  ATOMIC   Habits!! '),
          'atomic habits');
      expect(DuplicateDetector.normalizeText('Harry Potter: The Philosopher\'s Stone'),
          'harry potter the philosophers stone');
    });

    test('ISBN hyphens and spaces are removed', () {
      expect(DuplicateDetector.normalizeIsbn('978-1-84794-183-1'),
          '9781847941831');
      expect(DuplicateDetector.normalizeIsbn('0 306 40615 x'), '030640615X');
    });
  });

  group('Duplicate decision rules (Table 3.3)', () {
    final existing = [
      const Book(
        id: 'b1',
        title: 'atomic habits',
        author: 'JAMES CLEAR',
        isbn: '9781847941831',
      ),
      const Book(
        id: 'b2',
        title: 'The Hobbit',
        author: 'J.R.R. Tolkien',
        isbn: '',
      ),
    ];
    final detector = DuplicateDetector();

    test('ISBN matches exactly -> Duplicate Book Detected', () {
      final r = detector.check(
        title: 'Completely Different Title',
        author: 'Someone',
        isbn: '978-1847941831',
        existing: existing,
      );
      expect(r.type, DuplicateType.exactIsbn);
      expect(r.matchedBook!.id, 'b1');
      expect(r.headline, 'Duplicate Book Detected');
    });

    test('Figure 3.18: different ISBN, same title/author -> Potential', () {
      final r = detector.check(
        title: 'Atomic Habits',
        author: 'James Clear',
        isbn: '9781847941832',
        existing: existing,
      );
      expect(r.type, DuplicateType.potential);
      expect(r.titleSimilarity, 100);
      expect(r.authorSimilarity, 100);
      expect(r.headline, 'Potential Duplicate Book Detected');
    });

    test('typo in title (>= 90%) without ISBN -> Potential', () {
      final r = detector.check(
        title: 'Atomic Habit',
        author: 'James Clear',
        isbn: '',
        existing: existing,
      );
      expect(r.type, DuplicateType.potential);
      expect(r.titleSimilarity, closeTo(92.31, 0.01));
    });

    test('same title but different author -> not a duplicate', () {
      final r = detector.check(
        title: 'Atomic Habits',
        author: 'Mark Manson',
        isbn: '',
        existing: existing,
      );
      expect(r.type, DuplicateType.none);
    });

    test('similarity below 90% -> Save New Book Record', () {
      final r = detector.check(
        title: 'Deep Work',
        author: 'Cal Newport',
        isbn: '9781455586691',
        existing: existing,
      );
      expect(r.isDuplicate, isFalse);
    });

    test('empty ISBN never matches another empty ISBN', () {
      final r = detector.check(
        title: 'Some New Book',
        author: 'New Author',
        isbn: '',
        existing: existing,
      );
      expect(r.type, DuplicateType.none);
    });

    test('editing a book does not flag itself', () {
      final r = detector.check(
        title: 'Atomic Habits',
        author: 'James Clear',
        isbn: '9781847941831',
        existing: existing,
        excludeBookId: 'b1',
      );
      expect(r.type, DuplicateType.none);
    });
  });
}

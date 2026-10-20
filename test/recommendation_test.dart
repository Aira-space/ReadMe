// Functional tests for the Rule-Based Reading Recommendation Algorithm
// (Section 3.5.7, Figure 3.19, Table 3.4). Run with:  flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:readme_app/core/constants.dart';
import 'package:readme_app/logic/recommendation_engine.dart';
import 'package:readme_app/models/book.dart';

Book _b(String title, String category, ReadingStatus status) => Book(
      id: title,
      title: title,
      author: 'Author',
      category: category,
      status: status,
    );

void main() {
  final engine = RecommendationEngine();

  test('Figure 3.19 example', () {
    final history = [
      _b('Harry Potter', 'Fantasy', ReadingStatus.completed),
      _b('Percy Jackson', 'Fantasy', ReadingStatus.completed),
      _b('The Hobbit', 'Fantasy', ReadingStatus.completed),
      _b('Sherlock Holmes', 'Mystery', ReadingStatus.completed),
    ];
    final collection = [
      _b('The Lord of the Rings', 'Fantasy', ReadingStatus.unread),
      _b('Eragon', 'Fantasy', ReadingStatus.reading),
      _b('The Chronicles of Narnia', 'Fantasy', ReadingStatus.completed),
      _b('The Silent Patient', 'Mystery', ReadingStatus.unread),
    ];

    final result = engine.recommend(history: history, collection: collection);

    expect(result.categoryFrequency, {'Fantasy': 3, 'Mystery': 1});
    expect(result.mostReadCategory, 'Fantasy');
    expect(
      result.recommendations.map((r) => r.book.title).toList(),
      ['The Lord of the Rings', 'Eragon'], // Unread first, Narnia excluded
    );
  });

  test('no reading history -> no recommendations', () {
    final result = engine.recommend(
      history: const [],
      collection: [_b('A', 'Fantasy', ReadingStatus.unread)],
    );
    expect(result.mostReadCategory, isNull);
    expect(result.recommendations, isEmpty);
  });

  test('historyFrom uses started and completed books only', () {
    final books = [
      _b('A', 'Fantasy', ReadingStatus.unread),
      _b('B', 'Mystery', ReadingStatus.reading),
      _b('C', 'Mystery', ReadingStatus.completed),
    ];
    final history = RecommendationEngine.historyFrom(books);
    expect(history.map((b) => b.title), ['B', 'C']);
  });
}

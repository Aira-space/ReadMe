// Widget test: checks the reusable book widgets render correctly.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readme_app/core/constants.dart';
import 'package:readme_app/models/book.dart';
import 'package:readme_app/widgets/common.dart';

void main() {
  testWidgets('BookTile shows title, author and status', (tester) async {
    const book = Book(
      title: 'Atomic Habits',
      author: 'James Clear',
      status: ReadingStatus.reading,
      totalPages: 320,
      currentPage: 160,
    );

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BookTile(book: book))),
    );

    expect(find.text('Atomic Habits'), findsOneWidget);
    expect(find.text('James Clear'), findsOneWidget);
    expect(find.text('Currently Reading'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
  });
}

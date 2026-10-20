import 'package:flutter/material.dart';

import '../models/book.dart';
import '../models/reading_goal.dart';
import '../models/reading_record.dart';
import '../services/app_scope.dart';
import 'analytics_screen.dart';
import 'book/book_form_screen.dart';
import 'dashboard_screen.dart';
import 'goals_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';

/// Data shared by all tabs, loaded once from Firestore in real time.
class LibraryData {
  final List<Book> books;
  final List<ReadingRecord> records;
  final List<ReadingGoal> goals;

  const LibraryData(this.books, this.records, this.goals);
}

/// Main screen after login: bottom navigation with
/// Home (Dashboard), Library, Analytics, Goals and Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  Stream<List<Book>>? _books;
  Stream<List<ReadingRecord>>? _records;
  Stream<List<ReadingGoal>>? _goals;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_books == null) {
      final repo = AppScope.of(context).repo;
      _books = repo.watchBooks();
      _records = repo.watchRecords();
      _goals = repo.watchGoals();
    }
  }

  void _openAddBook() {
    AppScope.push(context, const BookFormScreen());
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Book>>(
      stream: _books,
      builder: (context, booksSnap) {
        return StreamBuilder<List<ReadingRecord>>(
          stream: _records,
          builder: (context, recSnap) {
            return StreamBuilder<List<ReadingGoal>>(
              stream: _goals,
              builder: (context, goalSnap) {
                final error =
                    booksSnap.error ?? recSnap.error ?? goalSnap.error;
                if (error != null) {
                  return Scaffold(
                    body: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load your library.\n\n$error',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }
                if (!booksSnap.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                final data = LibraryData(
                  booksSnap.data!,
                  recSnap.data ?? const [],
                  goalSnap.data ?? const [],
                );
                return _buildScaffold(data);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildScaffold(LibraryData data) {
    final pages = [
      DashboardScreen(
        data: data,
        onSeeLibrary: () => setState(() => _index = 1),
      ),
      LibraryScreen(books: data.books),
      AnalyticsScreen(data: data),
      GoalsScreen(data: data),
      ProfileScreen(data: data),
    ];

    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      floatingActionButton: (_index == 0 || _index == 1)
          ? FloatingActionButton.extended(
              onPressed: _openAddBook,
              icon: const Icon(Icons.add),
              label: const Text('Add Book'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Library'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Analytics'),
          NavigationDestination(
              icon: Icon(Icons.flag_outlined),
              selectedIcon: Icon(Icons.flag),
              label: 'Goals'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }
}

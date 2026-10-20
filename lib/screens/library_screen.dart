import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/book.dart';
import '../services/app_scope.dart';
import '../widgets/common.dart';
import 'book/book_detail_screen.dart';

/// My Library Screen (UI mockup 4): search + filter by reading status.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.books});

  final List<Book> books;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _search = TextEditingController();
  ReadingStatus? _filter; // null = All
  String? _category; // null = all categories

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Book> get _filtered {
    final q = _search.text.trim().toLowerCase();
    return widget.books.where((b) {
      if (_filter != null && b.status != _filter) return false;
      if (_category != null && b.category != _category) return false;
      if (q.isEmpty) return true;
      return b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q) ||
          b.isbn.replaceAll('-', '').contains(q.replaceAll('-', ''));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final books = _filtered;
    final categories = widget.books.map((b) => b.category).toSet().toList()
      ..sort();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text('My Library',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              PopupMenuButton<String>(
                tooltip: 'Filter by category',
                icon: Icon(Icons.filter_list,
                    color: _category != null
                        ? Theme.of(context).colorScheme.primary
                        : null),
                onSelected: (v) =>
                    setState(() => _category = v.isEmpty ? null : v),
                itemBuilder: (_) => [
                  const PopupMenuItem<String>(
                      value: '', child: Text('All categories')),
                  for (final c in categories)
                    PopupMenuItem<String>(value: c, child: Text(c)),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search by title, author or ISBN',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              _chip('All', null),
              for (final s in ReadingStatus.values) _chip(s.label, s),
            ],
          ),
        ),
        if (_category != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                label: Text(_category!),
                onDeleted: () => setState(() => _category = null),
              ),
            ),
          ),
        Expanded(
          child: books.isEmpty
              ? const Center(
                  child: EmptyState(
                    icon: Icons.search_off,
                    message: 'No books found.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: books.length,
                  itemBuilder: (context, i) => BookTile(
                    book: books[i],
                    onTap: () => AppScope.push(
                        context, BookDetailScreen(bookId: books[i].id)),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _chip(String label, ReadingStatus? status) {
    final count = status == null
        ? widget.books.length
        : widget.books.where((b) => b.status == status).length;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: _filter == status,
        onSelected: (_) => setState(() => _filter = status),
      ),
    );
  }
}

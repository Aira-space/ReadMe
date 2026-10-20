import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/book.dart';
import '../../models/reading_record.dart';
import '../../services/app_scope.dart';
import '../../services/cover_service.dart';
import '../../widgets/common.dart';
import 'book_form_screen.dart';

/// Book Detail Screen (UI mockup 8): details, reading progress,
/// Update Status, Edit and Delete.
class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final String bookId;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  Stream<Book?>? _book;
  Stream<List<ReadingRecord>>? _records;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_book == null) {
      final repo = AppScope.of(context).repo;
      _book = repo.watchBook(widget.bookId);
      _records = repo.watchRecordsForBook(widget.bookId);
    }
  }

  /// Shows the cover photo full screen; pinch to zoom.
  Future<void> _viewCover(Book book) async {
    final bytes =
        await CoverService.instance.load(book.id, book.coverVersion);
    if (bytes == null || !mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(book.title, overflow: TextOverflow.ellipsis),
        ),
        body: Center(
          child: InteractiveViewer(
            maxScale: 4,
            child: Hero(
              tag: 'cover-${book.id}',
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    ));
  }

  Future<void> _delete(Book book) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete book?'),
        content: Text(
            '"${book.title}" and its reading history will be removed from your library.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final repo = AppScope.of(context).repo;
    final navigator = Navigator.of(context);
    try {
      await repo.deleteBook(book.id);
      if (!mounted) return;
      showSnack(context, 'Book deleted');
      navigator.pop();
    } catch (e) {
      if (mounted) showSnack(context, 'Delete failed: $e', error: true);
    }
  }

  Future<void> _updateStatus(Book book) async {
    final repo = AppScope.of(context).repo;
    final result = await showModalBottomSheet<_StatusUpdate>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _UpdateStatusSheet(book: book),
    );
    if (result == null || !mounted) return;
    try {
      await repo.updateProgress(
        book,
        status: result.status,
        currentPage: result.page,
        notes: result.notes,
      );
      if (mounted) showSnack(context, 'Reading status updated');
    } catch (e) {
      if (mounted) showSnack(context, 'Update failed: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Book?>(
      stream: _book,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final book = snap.data;
        if (book == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('This book no longer exists.')),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Book Details'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () =>
                    AppScope.push(context, BookFormScreen(book: book)),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(book),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: book.hasCover ? () => _viewCover(book) : null,
                    child: Hero(
                      tag: 'cover-${book.id}',
                      child: BookCover(book: book, width: 100),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(book.title,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(book.author,
                            style: TextStyle(color: Colors.grey.shade700)),
                        const SizedBox(height: 8),
                        StatusChip(book.status),
                        const SizedBox(height: 8),
                        _StarRating(
                          rating: book.rating,
                          onChanged: (r) => AppScope.of(context)
                              .repo
                              .setRating(book.id, r),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _card(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Reading Progress',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        Text('${(book.progress * 100).round()}%'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: book.progress,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(6),
                      color: AppTheme.primary,
                      backgroundColor: Colors.grey.shade200,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      book.totalPages > 0
                          ? 'Page ${book.currentPage} of ${book.totalPages}'
                          : 'Total pages not set',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                Column(
                  children: [
                    _info('ISBN', book.isbn.isEmpty ? '-' : book.isbn),
                    _info('Category', book.category),
                    _info('Condition', book.condition),
                    _info('Seal Status', book.sealed ? 'Sealed' : 'Unsealed'),
                    _info('Date Added', formatDate(book.dateAdded)),
                    _info('Date Started', formatDate(book.dateStarted)),
                    _info('Date Completed', formatDate(book.dateCompleted)),
                    if (book.notes.isNotEmpty) _info('Notes', book.notes),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _updateStatus(book),
                icon: const Icon(Icons.update),
                label: const Text('Update Status'),
              ),
              const SectionTitle('Reading History'),
              StreamBuilder<List<ReadingRecord>>(
                stream: _records,
                builder: (context, rs) {
                  final records = rs.data ?? const [];
                  if (records.isEmpty) {
                    return Text('No reading updates yet.',
                        style: TextStyle(color: Colors.grey.shade600));
                  }
                  return Column(
                    children: [
                      for (final r in records.take(20))
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.circle,
                              size: 12, color: statusColor(r.status)),
                          title: Text(
                              '${r.status.label} · page ${r.currentPage}'),
                          subtitle: Text([
                            formatDate(r.date),
                            if (r.notes.isNotEmpty) r.notes,
                          ].join(' · ')),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
            ),
            Expanded(child: Text(value, textAlign: TextAlign.right)),
          ],
        ),
      );
}

class _StarRating extends StatelessWidget {
  const _StarRating({required this.rating, required this.onChanged});

  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: () => onChanged(i == rating ? 0 : i),
            child: Icon(
              i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              color: Colors.amber.shade600,
              size: 26,
            ),
          ),
      ],
    );
  }
}

class _StatusUpdate {
  final ReadingStatus status;
  final int page;
  final String notes;
  const _StatusUpdate(this.status, this.page, this.notes);
}

/// Bottom sheet for Use case "Update Reading Progress".
class _UpdateStatusSheet extends StatefulWidget {
  const _UpdateStatusSheet({required this.book});

  final Book book;

  @override
  State<_UpdateStatusSheet> createState() => _UpdateStatusSheetState();
}

class _UpdateStatusSheetState extends State<_UpdateStatusSheet> {
  late ReadingStatus _status = widget.book.status;
  late final TextEditingController _page =
      TextEditingController(text: '${widget.book.currentPage}');
  final _notes = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _page.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    final page = int.tryParse(_page.text) ?? 0;
    final total = widget.book.totalPages;
    if (_status == ReadingStatus.reading && total > 0 && page > total) {
      setState(() => _error = 'Page cannot exceed $total');
      return;
    }
    Navigator.pop(context, _StatusUpdate(_status, page, _notes.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Update Reading Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SegmentedButton<ReadingStatus>(
            segments: const [
              ButtonSegment(value: ReadingStatus.unread, label: Text('Unread')),
              ButtonSegment(value: ReadingStatus.reading, label: Text('Reading')),
              ButtonSegment(
                  value: ReadingStatus.completed, label: Text('Completed')),
            ],
            selected: {_status},
            onSelectionChanged: (s) => setState(() => _status = s.first),
          ),
          if (_status == ReadingStatus.reading) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _page,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Current page',
                suffixText: widget.book.totalPages > 0
                    ? 'of ${widget.book.totalPages}'
                    : null,
                errorText: _error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            maxLength: 300,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _submit, child: const Text('Save')),
        ],
      ),
    );
  }
}

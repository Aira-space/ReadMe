import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../logic/duplicate_detector.dart';
import '../../models/book.dart';
import '../../services/app_scope.dart';
import '../../services/cover_service.dart';
import '../../widgets/common.dart';
import 'book_detail_screen.dart';
import 'duplicate_warning_screen.dart';

/// Add Book Screen (UI mockup 5) and Edit Book Screen (UI mockup 9).
///
/// Pass [book] to edit an existing record, or leave it null to add a new one.
/// Before saving, the Intelligent Duplicate Detection Algorithm runs against
/// the user's existing books retrieved from Cloud Firestore.
class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.book});

  final Book? book;

  bool get isEdit => book != null;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _author;
  late final TextEditingController _isbn;
  late final TextEditingController _totalPages;
  late final TextEditingController _currentPage;
  late final TextEditingController _notes;
  late String _category;
  late String _condition;
  late bool _sealed;
  late ReadingStatus _status;
  bool _saving = false;

  // Cover photo. [_coverChanged] is false until the user picks or removes a
  // photo; until then the book's existing cover is kept as it is.
  Uint8List? _cover;
  bool _coverChanged = false;
  bool _coverBusy = false;
  int _coverVersion = 0;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    _title = TextEditingController(text: b?.title ?? '');
    _author = TextEditingController(text: b?.author ?? '');
    _isbn = TextEditingController(text: b?.isbn ?? '');
    _totalPages = TextEditingController(
        text: (b != null && b.totalPages > 0) ? '${b.totalPages}' : '');
    _currentPage = TextEditingController(
        text: (b != null && b.currentPage > 0) ? '${b.currentPage}' : '');
    _notes = TextEditingController(text: b?.notes ?? '');
    _category = (b != null && kBookCategories.contains(b.category))
        ? b.category
        : 'Other';
    _condition = (b != null && kBookConditions.contains(b.condition))
        ? b.condition
        : 'Good';
    _status = b?.status ?? ReadingStatus.unread;
    _sealed = b?.sealed ?? false;
    _coverVersion = b?.coverVersion ?? 0;
  }

  @override
  void dispose() {
    for (final c in [_title, _author, _isbn, _totalPages, _currentPage, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Book _buildBook() {
    final total = int.tryParse(_totalPages.text) ?? 0;
    final current = _status == ReadingStatus.reading
        ? (int.tryParse(_currentPage.text) ?? 0)
        : (_status == ReadingStatus.completed ? total : 0);
    final base = widget.book ??
        const Book(title: '', author: '');
    return base.copyWith(
      title: _title.text.trim(),
      author: _author.text.trim(),
      isbn: DuplicateDetector.normalizeIsbn(_isbn.text),
      category: _category,
      condition: _condition,
      sealed: _sealed,
      coverVersion: _coverVersion,
      status: _status,
      totalPages: total,
      currentPage: current,
      notes: _notes.text.trim(),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = AppScope.of(context).repo;
    final newBook = _buildBook();

    try {
      // Only re-check duplicates when identifying fields are new or changed.
      final old = widget.book;
      final identityChanged = old == null ||
          old.title != newBook.title ||
          old.author != newBook.author ||
          old.isbn != newBook.isbn;

      if (identityChanged) {
        // Retrieve existing records from Firestore before comparison.
        final existing = await repo.getBooks();
        final result = DuplicateDetector().check(
          title: newBook.title,
          author: newBook.author,
          isbn: newBook.isbn,
          existing: existing,
          excludeBookId: old?.id,
        );

        if (result.isDuplicate) {
          if (!mounted) return;
          final action = await AppScope.push<DuplicateAction>(
            context,
            DuplicateWarningScreen(result: result, newBook: newBook),
          );
          if (!mounted) return;
          if (action == DuplicateAction.viewExisting) {
            final scope = AppScope.of(context);
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => AppScope(
                  auth: scope.auth,
                  repo: scope.repo,
                  child: BookDetailScreen(bookId: result.matchedBook!.id),
                ),
              ),
            );
            return;
          }
          if (action != DuplicateAction.saveAnyway) {
            setState(() => _saving = false);
            return; // cancelled
          }
        }
      }

      // Save the cover photo first, so it shows as soon as the book appears.
      final bookId = old?.id ?? repo.newBookId();
      if (_coverChanged) {
        final covers = CoverService.instance;
        if (_cover != null) {
          await covers.save(bookId, _coverVersion, _cover!);
        } else if (old?.hasCover ?? false) {
          await covers.delete(bookId);
        }
      }

      if (old == null) {
        await repo.addBook(newBook, id: bookId);
        if (!mounted) return;
        showSnack(context, 'Book Added Successfully');
      } else {
        await repo.updateBook(old, newBook);
        if (!mounted) return;
        showSnack(context, 'Changes saved');
      }
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not save book: $e', error: true);
      setState(() => _saving = false);
    }
  }

  void _setCover(Uint8List? bytes) {
    setState(() {
      _cover = bytes;
      _coverChanged = true;
      _coverVersion = bytes == null ? 0 : DateTime.now().millisecondsSinceEpoch;
    });
  }

  Future<void> _pickCover(ImageSource source) async {
    setState(() => _coverBusy = true);
    try {
      final bytes = await CoverService.instance.pick(source);
      if (bytes != null) _setCover(bytes);
    } catch (e) {
      if (mounted) {
        showSnack(
            context,
            e is CoverException
                ? e.message
                : 'Could not open the ${source == ImageSource.camera ? 'camera' : 'gallery'}.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => _coverBusy = false);
    }
  }

  Future<void> _coverFromIsbn() async {
    final isbn = DuplicateDetector.normalizeIsbn(_isbn.text);
    if (_validateIsbn(isbn) != null || isbn.isEmpty) {
      showSnack(context, 'Type a valid ISBN first, then try again.',
          error: true);
      return;
    }
    setState(() => _coverBusy = true);
    try {
      final bytes = await CoverService.instance.fetchFromIsbn(isbn);
      if (!mounted) return;
      if (bytes == null) {
        showSnack(context,
            'No cover found for this ISBN. Try taking a photo instead.');
      } else {
        _setCover(bytes);
      }
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _coverBusy = false);
    }
  }

  Future<void> _chooseCover() async {
    final hasCover = _coverChanged ? _cover != null : _coverVersion > 0;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.travel_explore),
              title: const Text('Find cover from ISBN'),
              subtitle: const Text('Uses the free Open Library cover database'),
              onTap: () => Navigator.pop(ctx, 'isbn'),
            ),
            if (hasCover)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Remove photo',
                    style: TextStyle(color: Colors.red)),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'camera':
        await _pickCover(ImageSource.camera);
      case 'gallery':
        await _pickCover(ImageSource.gallery);
      case 'isbn':
        await _coverFromIsbn();
      case 'remove':
        _setCover(null);
    }
  }

  Widget _coverSection() {
    const width = 110.0;
    final Widget preview;
    if (_coverChanged && _cover != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(_cover!,
            width: width, height: width * 1.45, fit: BoxFit.cover),
      );
    } else if (!_coverChanged && widget.book != null && _coverVersion > 0) {
      preview = BookCover(book: widget.book!, width: width);
    } else {
      preview = Container(
        width: width,
        height: width * 1.45,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined,
                size: 32, color: Colors.grey.shade500),
            const SizedBox(height: 6),
            Text('Add cover',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ],
        ),
      );
    }
    final hasCover = _coverChanged ? _cover != null : _coverVersion > 0;
    return Center(
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: _coverBusy ? null : _chooseCover,
            child: Stack(
              alignment: Alignment.center,
              children: [
                preview,
                if (_coverBusy)
                  Container(
                    width: width,
                    height: width * 1.45,
                    decoration: BoxDecoration(
                      color: Colors.white70,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: _coverBusy ? null : _chooseCover,
            icon: Icon(hasCover ? Icons.edit_outlined : Icons.add_a_photo_outlined,
                size: 18),
            label: Text(hasCover ? 'Change cover photo' : 'Add cover photo'),
          ),
        ],
      ),
    );
  }

  String? _required(String? v, String field) =>
      (v == null || v.trim().isEmpty) ? '$field is required' : null;

  String? _validateIsbn(String? v) {
    final isbn = DuplicateDetector.normalizeIsbn(v ?? '');
    if (isbn.isEmpty) return null; // optional
    final valid = RegExp(r'^\d{13}$').hasMatch(isbn) ||
        RegExp(r'^\d{9}[\dX]$').hasMatch(isbn);
    return valid ? null : 'ISBN must be 10 or 13 digits';
  }

  @override
  Widget build(BuildContext context) {
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Edit Book' : 'Add New Book'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _coverSection(),
            const SizedBox(height: 8),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.words,
              maxLength: 200,
              decoration: const InputDecoration(
                  labelText: 'Title *', counterText: ''),
              validator: (v) => _required(v, 'Title'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _author,
              textCapitalization: TextCapitalization.words,
              maxLength: 150,
              decoration: const InputDecoration(
                  labelText: 'Author *', counterText: ''),
              validator: (v) => _required(v, 'Author'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _isbn,
              keyboardType: TextInputType.text,
              maxLength: 17,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9Xx\- ]')),
              ],
              decoration: const InputDecoration(
                labelText: 'ISBN (optional)',
                helperText: 'Used first for exact duplicate checking',
                counterText: '',
              ),
              validator: _validateIsbn,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in kBookCategories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v ?? 'Other'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<ReadingStatus>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Reading Status'),
              items: [
                for (final s in ReadingStatus.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (v) =>
                  setState(() => _status = v ?? ReadingStatus.unread),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _condition,
              decoration: const InputDecoration(labelText: 'Condition'),
              items: [
                for (final c in kBookConditions)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _condition = v ?? 'Good'),
            ),
            const SizedBox(height: 14),
            Text('Seal Status', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 6),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: true,
                  label: Text('Sealed'),
                  icon: Icon(Icons.lock_outline),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('Unsealed'),
                  icon: Icon(Icons.lock_open_outlined),
                ),
              ],
              selected: {_sealed},
              onSelectionChanged: (s) => setState(() => _sealed = s.first),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _totalPages,
                    keyboardType: TextInputType.number,
                    inputFormatters: digitsOnly,
                    decoration: const InputDecoration(labelText: 'Total Pages'),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n != null && n > 20000) return 'Too many pages';
                      return null;
                    },
                  ),
                ),
                if (_status == ReadingStatus.reading) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _currentPage,
                      keyboardType: TextInputType.number,
                      inputFormatters: digitsOnly,
                      decoration:
                          const InputDecoration(labelText: 'Current Page'),
                      validator: (v) {
                        final cur = int.tryParse(v ?? '') ?? 0;
                        final total = int.tryParse(_totalPages.text) ?? 0;
                        if (total > 0 && cur > total) {
                          return 'Cannot exceed total pages';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: Text(widget.isEdit ? 'Save Changes' : 'Save Book'),
            ),
          ],
        ),
      ),
    );
  }
}

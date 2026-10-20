import 'package:flutter/material.dart';

import '../../logic/duplicate_detector.dart';
import '../../models/book.dart';
import '../../widgets/common.dart';

enum DuplicateAction { viewExisting, saveAnyway, cancel }

/// Duplicate Warning Screen (UI mockup 10).
/// Shows the matched record and the similarity scores (Equation 3.1).
class DuplicateWarningScreen extends StatelessWidget {
  const DuplicateWarningScreen({
    super.key,
    required this.result,
    required this.newBook,
  });

  final DuplicateResult result;
  final Book newBook;

  @override
  Widget build(BuildContext context) {
    final existing = result.matchedBook!;
    final exact = result.type == DuplicateType.exactIsbn;

    return Scaffold(
      appBar: AppBar(title: Text(result.headline)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(Icons.warning_amber_rounded,
              size: 80, color: Colors.orange.shade700),
          const SizedBox(height: 8),
          Text(
            result.headline,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(result.message, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          const Text('Existing book in your library',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          BookTile(book: existing),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Match details',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _row('Detection method',
                    exact ? 'Exact ISBN match' : 'Levenshtein similarity'),
                if (exact) _row('ISBN', existing.isbn),
                _row('Title similarity',
                    '${result.titleSimilarity.toStringAsFixed(2)}%'),
                _row('Author similarity',
                    '${result.authorSimilarity.toStringAsFixed(2)}%'),
                _row('Entered', '${newBook.title} by ${newBook.author}'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Would you like to view the existing book instead?',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(DuplicateAction.viewExisting),
            child: const Text('View Existing Book'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(DuplicateAction.cancel),
            child: const Text('Cancel'),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(DuplicateAction.saveAnyway),
            child: const Text('Save anyway (I own another copy)'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

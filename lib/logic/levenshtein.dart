import 'dart:math';

/// Levenshtein Distance: the minimum number of single-character insertions,
/// deletions or substitutions needed to turn [a] into [b].
///
/// Uses dynamic programming with two rows, so memory is O(min(n, m)).
int levenshteinDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;

  // Make b the shorter string to keep the rows small.
  if (b.length > a.length) {
    final tmp = a;
    a = b;
    b = tmp;
  }

  var previous = List<int>.generate(b.length + 1, (j) => j);
  var current = List<int>.filled(b.length + 1, 0);

  for (var i = 1; i <= a.length; i++) {
    current[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      current[j] = min(
        min(current[j - 1] + 1, previous[j] + 1), // insertion, deletion
        previous[j - 1] + cost, // substitution
      );
    }
    final swap = previous;
    previous = current;
    current = swap;
  }
  return previous[b.length];
}

/// Equation 3.1:
/// Similarity Score = (1 - Levenshtein Distance / Maximum String Length) x 100
///
/// Returns a value between 0 and 100. Two empty strings are 100% similar.
double similarityScore(String a, String b) {
  final maxLength = max(a.length, b.length);
  if (maxLength == 0) return 100.0;
  final distance = levenshteinDistance(a, b);
  return (1 - distance / maxLength) * 100;
}

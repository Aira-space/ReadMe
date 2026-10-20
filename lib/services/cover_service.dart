import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

/// Thrown with a message that is safe to show to the user.
class CoverException implements Exception {
  final String message;
  const CoverException(this.message);
  @override
  String toString() => message;
}

/// Book cover photos.
///
/// Photos are shrunk on the phone (max 1000 x 1500 px, JPEG quality 80,
/// usually 100-250 KB) and stored as bytes in Cloud Firestore at
/// users/{uid}/covers/{bookId}. Keeping them out of the book documents means
/// the library list and duplicate detection never download photos.
/// Covers are cached in memory so each one is downloaded once per session.
class CoverService {
  CoverService._();
  static final CoverService instance = CoverService._();

  /// Firestore documents are limited to 1 MiB; stay safely below it.
  static const int maxBytes = 900 * 1024;

  final ImagePicker _picker = ImagePicker();
  final Map<String, Uint8List> _cache = {};
  final Map<String, Future<Uint8List?>> _loading = {};

  CollectionReference<Map<String, dynamic>> get _covers =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .collection('covers');

  String _key(String bookId, int version) => '$bookId@$version';

  /// Takes a photo with the camera or picks one from the gallery.
  /// Returns null if the user cancels.
  Future<Uint8List?> pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1000,
      maxHeight: 1500,
      imageQuality: 80,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw const CoverException(
          'That picture is too large. Please try a different photo.');
    }
    return bytes;
  }

  /// Downloads a cover from Open Library using the ISBN.
  /// Returns null if Open Library has no cover for this ISBN.
  Future<Uint8List?> fetchFromIsbn(String isbn) async {
    for (final size in ['L', 'M']) {
      final uri = Uri.parse(
          'https://covers.openlibrary.org/b/isbn/$isbn-$size.jpg?default=false');
      try {
        final res = await http.get(uri).timeout(const Duration(seconds: 15));
        final bytes = res.bodyBytes;
        if (res.statusCode == 200 &&
            bytes.length > 1000 &&
            bytes.length <= maxBytes) {
          return bytes;
        }
        if (res.statusCode == 404) return null; // no cover for this ISBN
      } on TimeoutException {
        throw const CoverException(
            'Open Library is taking too long. Check your internet and try again.');
      } catch (_) {
        throw const CoverException(
            'Could not reach Open Library. Check your internet connection.');
      }
    }
    return null;
  }

  /// Returns the cover if it is already in memory (no waiting).
  Uint8List? cached(String bookId, int version) =>
      _cache[_key(bookId, version)];

  /// Loads a book's cover (from memory, or from Firestore once).
  Future<Uint8List?> load(String bookId, int version) {
    final key = _key(bookId, version);
    final hit = _cache[key];
    if (hit != null) return Future.value(hit);
    return _loading.putIfAbsent(key, () async {
      try {
        final doc = await _covers.doc(bookId).get();
        final blob = doc.data()?['data'];
        if (blob is Blob) {
          _cache[key] = blob.bytes;
          return blob.bytes;
        }
        return null;
      } catch (_) {
        return null; // show the placeholder cover instead
      } finally {
        _loading.remove(key);
      }
    });
  }

  /// Saves a cover. It is put in memory first, so it shows immediately.
  Future<void> save(String bookId, int version, Uint8List bytes) async {
    _cache[_key(bookId, version)] = bytes;
    await _covers.doc(bookId).set({
      'data': Blob(bytes),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String bookId) => _covers.doc(bookId).delete();
}

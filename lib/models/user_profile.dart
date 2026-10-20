import 'package:cloud_firestore/cloud_firestore.dart';

/// User entity (ERD: UserID, Username, Email, ProfilePhoto, DateJoined).
///
/// The password is NOT stored here. Firebase Authentication stores it as a
/// salted hash (scrypt) on Google's servers, which is safer than keeping it
/// in Firestore.
class UserProfile {
  final String uid;
  final String username;
  final String email;
  final DateTime? dateJoined;

  const UserProfile({
    required this.uid,
    required this.username,
    required this.email,
    this.dateJoined,
  });

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return UserProfile(
      uid: doc.id,
      username: d['username'] as String? ?? '',
      email: d['email'] as String? ?? '',
      dateJoined: (d['dateJoined'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'email': email,
      'dateJoined': FieldValue.serverTimestamp(),
    };
  }
}

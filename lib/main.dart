import 'package:flutter/material.dart';

import 'app.dart';

/// ReadMe: Smart Library Management for Personal Use
/// with Intelligent Duplicate Detection.
///
/// Architecture (Section 3.5.3):
///   Presentation layer -> lib/screens, lib/widgets
///   Application layer  -> lib/logic  (duplicate detection, recommendation,
///                                     analytics)
///   Data layer         -> lib/services (Firebase Auth + Cloud Firestore)
///
/// Firebase is initialised on the Splash Screen (lib/screens/splash_screen.dart).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReadMeApp());
}

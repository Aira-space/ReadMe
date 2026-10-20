import 'package:flutter/widgets.dart';

import 'auth_service.dart';
import 'library_repository.dart';

/// Makes the services available to every screen below it:
///
///   final repo = AppScope.of(context).repo;
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.auth,
    required this.repo,
    required super.child,
  });

  final AuthService auth;
  final LibraryRepository repo;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in the widget tree');
    return scope!;
  }

  /// Opens [page] as a new screen. Routes pushed on the Navigator are not
  /// children of this widget, so the page is wrapped in a copy of the scope.
  static Future<T?> push<T>(BuildContext context, Widget page) {
    final scope = of(context);
    return Navigator.of(context).push<T>(
      PageRouteBuilder<T>(
        pageBuilder: (_, __, ___) =>
            AppScope(auth: scope.auth, repo: scope.repo, child: page),
        transitionsBuilder: (_, animation, __, child) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeOutCubic))
              .animate(animation),
          child: child,
        ),
      ),
    );
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      auth != oldWidget.auth || repo != oldWidget.repo;
}

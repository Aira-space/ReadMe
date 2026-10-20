import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../services/app_scope.dart';

/// Settings Screen: account security (email verification, password reset),
/// app information and logout. Opened from the gear icon on the Profile page.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.email});

  /// Email of the signed-in user, used for the password reset link.
  final String email;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _resendVerification() async {
    final user = AppScope.of(context).auth.currentUser;
    try {
      await user?.sendEmailVerification();
      if (mounted) showSnack(context, 'Verification email sent');
    } catch (_) {
      if (mounted) showSnack(context, 'Please try again later', error: true);
    }
  }

  Future<void> _changePassword() async {
    final auth = AppScope.of(context).auth;
    await auth.sendPasswordReset(widget.email);
    if (mounted) {
      showSnack(context, 'Password reset email sent to ${widget.email}');
    }
  }

  Future<void> _logout() async {
    final auth = AppScope.of(context).auth;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // Close Settings first, so the Login screen is not hidden behind it.
    Navigator.of(context).popUntil((route) => route.isFirst);
    await auth.logout(); // AuthGate shows Login again.
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).auth.currentUser;
    final verified = user?.emailVerified == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _GroupLabel('Account & Security'),
          _Group(children: [
            ListTile(
              leading: Icon(
                verified ? Icons.verified_user : Icons.mark_email_unread_outlined,
                color: verified ? AppTheme.completedColor : Colors.orange,
              ),
              title: Text(verified ? 'Email verified' : 'Email not verified'),
              subtitle: verified
                  ? Text(widget.email)
                  : const Text('Tap to resend verification email'),
              onTap: verified ? null : _resendVerification,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Change Password'),
              subtitle: const Text('Send a password reset link to your email'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _changePassword,
            ),
          ]),
          const _GroupLabel('About'),
          const _Group(children: [
            ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('About ReadMe'),
              subtitle: Text('Smart Library Management for Personal Use with '
                  'Intelligent Duplicate Detection · v1.0.0'),
            ),
          ]),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: BorderSide(color: Colors.red.shade200),
            ),
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: children),
    );
  }
}

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../logic/analytics_service.dart';
import '../models/user_profile.dart';
import '../services/app_scope.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'settings_screen.dart';

/// Profile Screen (UI mockup 11): the user's identity, library summary,
/// reading journey and achievements. Account settings (email verification,
/// password reset, about, logout) live in [SettingsScreen], opened from the
/// gear icon at the top right.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.data});

  final LibraryData data;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Stream<UserProfile?>? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profile == null) {
      final scope = AppScope.of(context);
      _profile = scope.auth.watchProfile(scope.repo.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).auth.currentUser;
    final data = widget.data;
    final stats =
        ReadingAnalytics.from(books: data.books, records: data.records);
    final achievements = Achievement.evaluate(stats);
    final earned = achievements.where((a) => a.earned).length;

    String? topCategory;
    var topCount = 0;
    stats.booksPerCategory.forEach((category, count) {
      if (count > topCount) {
        topCategory = category;
        topCount = count;
      }
    });

    return StreamBuilder<UserProfile?>(
      stream: _profile,
      builder: (context, snap) {
        final profile = snap.data;
        final name = (profile?.username.isNotEmpty ?? false)
            ? profile!.username
            : (user?.displayName ?? 'Reader');
        final email = profile?.email ?? user?.email ?? '';
        final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            // ---------- Header + summary card ----------
            Stack(
              clipBehavior: Clip.none,
              children: [
                _Header(
                  name: name,
                  email: email,
                  initial: initial,
                  joined: profile?.dateJoined,
                  onSettings: () =>
                      AppScope.push(context, SettingsScreen(email: email)),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: -44,
                  child: _SummaryCard(
                    totalBooks: stats.totalBooks,
                    completed: stats.completed,
                    goals: data.goals.length,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 56),

            // ---------- Reading journey ----------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Reading Journey'),
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text('Library completed',
                                  style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                            Text(
                              '${(stats.completionRate * 100).round()}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: stats.completionRate,
                            minHeight: 10,
                            backgroundColor: AppTheme.background,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${stats.completed} of ${stats.totalBooks} books finished',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStat(
                                icon: Icons.local_fire_department,
                                color: Colors.deepOrange,
                                value: '${stats.readingStreak}',
                                label: 'Day streak',
                              ),
                            ),
                            Expanded(
                              child: _MiniStat(
                                icon: Icons.auto_stories,
                                color: AppTheme.readingColor,
                                value: '${stats.pagesRead}',
                                label: 'Pages read',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStat(
                                icon: Icons.menu_book,
                                color: AppTheme.primary,
                                value: '${stats.reading}',
                                label: 'Reading now',
                              ),
                            ),
                            Expanded(
                              child: _MiniStat(
                                icon: Icons.category_outlined,
                                color: AppTheme.completedColor,
                                value: topCategory ?? '-',
                                label: 'Top category',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ---------- Achievements ----------
                  SectionTitle(
                    'Achievements',
                    action: Text(
                      '$earned of ${achievements.length}',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                  _Card(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final a in achievements) _BadgeChip(a),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Purple header with the settings button, avatar, name and email.
class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.email,
    required this.initial,
    required this.joined,
    required this.onSettings,
  });

  final String name;
  final String email;
  final String initial;
  final DateTime? joined;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 72),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primary, AppTheme.primaryDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: onSettings,
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 46,
              backgroundColor: Colors.white,
              child: Text(
                initial,
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              children: [
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                if (joined != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Member since ${formatDate(joined)}',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// White card with Total Books, Completed and Goals, overlapping the header.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.totalBooks,
    required this.completed,
    required this.goals,
  });

  final int totalBooks;
  final int completed;
  final int goals;

  @override
  Widget build(BuildContext context) {
    Widget divider() =>
        Container(width: 1, height: 40, color: Colors.grey.shade200);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
              child: _SummaryItem(
                  value: '$totalBooks',
                  label: 'Total Books',
                  color: AppTheme.primary)),
          divider(),
          Expanded(
              child: _SummaryItem(
                  value: '$completed',
                  label: 'Completed',
                  color: AppTheme.completedColor)),
          divider(),
          Expanded(
              child: _SummaryItem(
                  value: '$goals', label: 'Goals', color: AppTheme.primary)),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem(
      {required this.value, required this.label, required this.color});

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              Text(label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip(this.achievement);

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final earned = achievement.earned;
    return Tooltip(
      message: achievement.description,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: earned
              ? AppTheme.primary.withValues(alpha: 0.10)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              earned ? Icons.emoji_events : Icons.lock_outline,
              size: 18,
              color: earned ? AppTheme.primary : Colors.grey,
            ),
            const SizedBox(width: 6),
            Text(
              achievement.title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: earned ? FontWeight.w600 : FontWeight.normal,
                color: earned ? AppTheme.primaryDark : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

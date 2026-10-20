import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../logic/analytics_service.dart';
import '../models/reading_goal.dart';
import '../services/app_scope.dart';
import '../widgets/common.dart';
import 'home_shell.dart';

/// Goals Screen (UI mockup 7): yearly reading goals + achievements.
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key, required this.data});

  final LibraryData data;

  Future<void> _editGoal(BuildContext context, [ReadingGoal? goal]) async {
    final scope = AppScope.of(context);
    final result = await showDialog<ReadingGoal>(
      context: context,
      builder: (_) => _GoalDialog(uid: scope.repo.uid, goal: goal),
    );
    if (result == null) return;
    try {
      await scope.repo.saveGoal(result);
    } catch (e) {
      if (context.mounted) showSnack(context, 'Could not save goal: $e', error: true);
    }
  }

  Future<void> _deleteGoal(BuildContext context, ReadingGoal goal) async {
    final repo = AppScope.of(context).repo;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete goal?'),
        content: Text('Delete "${goal.title}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await repo.deleteGoal(goal.id);
  }

  @override
  Widget build(BuildContext context) {
    final analytics =
        ReadingAnalytics.from(books: data.books, records: data.records);
    final achievements = Achievement.evaluate(analytics);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Reading Goals',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            IconButton.filledTonal(
              tooltip: 'New goal',
              onPressed: () => _editGoal(context),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (data.goals.isEmpty)
          const EmptyState(
            icon: Icons.flag_outlined,
            message: 'No goals yet.\nTap + to set a yearly reading goal.',
          )
        else
          for (final g in data.goals)
            _GoalCard(
              progress: GoalProgress.from(g, data.books),
              onEdit: () => _editGoal(context, g),
              onDelete: () => _deleteGoal(context, g),
            ),
        const SectionTitle('Achievements'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final a in achievements) _AchievementBadge(a)],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.progress,
    required this.onEdit,
    required this.onDelete,
  });

  final GoalProgress progress;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final g = progress.goal;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(g.title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('${progress.booksCompleted} / ${g.targetBooks} books',
                    style: const TextStyle(fontSize: 18)),
                Text(
                  progress.achieved
                      ? 'Goal achieved! 🎉'
                      : '${g.targetBooks - progress.booksCompleted} books to go',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                Row(
                  children: [
                    TextButton(onPressed: onEdit, child: const Text('Edit')),
                    TextButton(
                      onPressed: onDelete,
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: progress.fraction,
                    strokeWidth: 9,
                    color: AppTheme.primary,
                    backgroundColor: Colors.grey.shade200,
                  ),
                ),
                Text('${(progress.fraction * 100).round()}%',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementBadge extends StatelessWidget {
  const _AchievementBadge(this.a);
  final Achievement a;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: a.description,
      child: SizedBox(
        width: 100,
        child: Column(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor:
                  a.earned ? Colors.orange.shade400 : Colors.grey.shade300,
              child: Icon(
                a.earned ? Icons.emoji_events : Icons.lock_outline,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(a.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: a.earned ? Colors.black87 : Colors.grey,
                )),
          ],
        ),
      ),
    );
  }
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog({required this.uid, this.goal});

  final String uid;
  final ReadingGoal? goal;

  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  late final TextEditingController _target = TextEditingController(
      text: widget.goal != null ? '${widget.goal!.targetBooks}' : '12');
  late final TextEditingController _year = TextEditingController(
      text: '${widget.goal?.targetYear ?? DateTime.now().year}');
  String? _error;

  @override
  void dispose() {
    _target.dispose();
    _year.dispose();
    super.dispose();
  }

  void _save() {
    final target = int.tryParse(_target.text) ?? 0;
    final year = int.tryParse(_year.text) ?? 0;
    if (target < 1 || target > 1000) {
      setState(() => _error = 'Target must be between 1 and 1000');
      return;
    }
    if (year < 2000 || year > 2100) {
      setState(() => _error = 'Enter a valid year');
      return;
    }
    final goal = ReadingGoal.yearly(
      userId: widget.uid,
      year: year,
      targetBooks: target,
    );
    Navigator.pop(
      context,
      ReadingGoal(
        id: widget.goal?.id ?? '',
        userId: goal.userId,
        title: goal.title,
        targetBooks: goal.targetBooks,
        startDate: goal.startDate,
        endDate: goal.endDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return AlertDialog(
      title: Text(widget.goal == null ? 'New Reading Goal' : 'Edit Goal'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _year,
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: const InputDecoration(labelText: 'Year'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _target,
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: const InputDecoration(labelText: 'Target books'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

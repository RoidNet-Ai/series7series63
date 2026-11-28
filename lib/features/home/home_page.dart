import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/banner_ad_bar.dart';
import '../../core/config/app_config.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/track_header.dart';
import '../quiz/session.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const Map<String, IconData> _icons = {
    'school': Icons.school,
    'account_balance': Icons.account_balance,
    'trending_up': Icons.trending_up,
    'request_quote': Icons.request_quote,
    'swap_vert': Icons.swap_vert,
    'pie_chart': Icons.pie_chart_outline,
    'gavel': Icons.gavel,
    'person': Icons.person_outline,
    'receipt_long': Icons.receipt_long,
    'balance': Icons.balance,
    'policy': Icons.policy_outlined,
    'verified_user': Icons.verified_user_outlined,
    'savings': Icons.savings_outlined,
    'shield': Icons.shield_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final cats = ref.watch(orderedCategoriesProvider);
    final allAsync = ref.watch(allQuestionsProvider);
    final total = allAsync.value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('appName')),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            tooltip: context.tr('glossary'),
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => context.push('/glossary'),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () => context.push('/stats'),
          ),
        ],
      ),
      bottomNavigationBar: const BannerAdBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.tr('homeGreeting'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(context.tr('homeReadiness'),
                            style: Theme.of(context).textTheme.titleMedium),
                      ),
                      Text(
                        total == 0
                            ? '0%'
                            : '${(progress.answeredCount / total * 100).round()}%',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: total == 0 ? 0 : progress.answeredCount / total,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(context.tr('homeOfBank',
                      {'done': '${progress.answeredCount}', 'total': '$total'})),
                  const SizedBox(height: 8),
                  _AccuracyVsPass(progress: progress),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    children: [
                      Text(context.tr('homeDailyProgress', {
                        'done': '${progress.todayCount}',
                        'goal': '${progress.dailyGoal}'
                      })),
                      Text(context.tr('homeStreak', {'n': '${progress.streak}'})),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.timer_outlined,
                  label: context.tr('homeQuickExam'),
                  onTap: () => context.push('/exam'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAction(
                  icon: Icons.replay_outlined,
                  label: context.tr('homeQuickMissed'),
                  onTap: () => context.push('/review'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(context.tr('homeCategories'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...tilesWithTrackHeaders(
              cats, (c) => _CategoryTile(category: c, icons: _icons)),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({required this.category, required this.icons});
  final QuizCategory category;
  final Map<String, IconData> icons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    final progress = ref.watch(progressProvider);
    final answered =
        questions.where((q) => progress.attempts.containsKey(q.id)).length;
    final empty = questions.isEmpty;
    final allSample = questions.isNotEmpty && questions.every((q) => q.sample);

    return Card(
      child: ListTile(
        leading: Icon(icons[category.icon] ?? Icons.school,
            color: empty
                ? Theme.of(context).disabledColor
                : Theme.of(context).colorScheme.primary),
        title: Row(
          children: [
            Flexible(child: Text(category.title)),
            if (allSample) ...[
              const SizedBox(width: 6),
              Chip(
                label: Text(context.tr('sampleTag')),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
        subtitle: Text(empty
            ? context.tr('comingSoon')
            : context.tr('questionsCount', {'n': '${questions.length}'}) +
                (answered > 0 ? '  ·  ${context.tr('nDone', {'n': '$answered'})}' : '')),
        trailing: empty
            ? null
            : _AccuracyBadge(questions: questions, progress: progress),
        onTap: empty
            ? () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(context.tr('emptyCategoryBody'))))
            : () {
                ref
                    .read(progressProvider.notifier)
                    .setLastCategory(category.id);
                context.push(
                  '/quiz',
                  extra: QuizConfig(
                    title: category.title,
                    questions: List.of(questions)..shuffle(),
                    mode: QuizMode.practice,
                    categoryId: category.id,
                  ),
                );
              },
      ),
    );
  }
}

/// Practice accuracy next to the primary exam's pass mark. Shown as the
/// user's own accuracy, never as a prediction of the exam result.
class _AccuracyVsPass extends StatelessWidget {
  const _AccuracyVsPass({required this.progress});
  final ProgressData progress;

  @override
  Widget build(BuildContext context) {
    if (progress.answeredCount < 20) {
      return Text(context.tr('homeAccuracyNeed'),
          style: Theme.of(context).textTheme.bodyMedium);
    }
    final track = AppConfig.track(progress.track);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('homeAccuracy', {
            'acc': '${(progress.accuracy * 100).round()}',
            'pass': context.passLabel(track.passPct, track.passOfficial),
          }),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 2),
        Text(context.tr('homeAccuracyNote'),
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Per-category accuracy chip: icon + percent, so colour is never the only
/// signal. Hidden until at least one question was answered.
class _AccuracyBadge extends StatelessWidget {
  const _AccuracyBadge({required this.questions, required this.progress});
  final List<Question> questions;
  final ProgressData progress;

  @override
  Widget build(BuildContext context) {
    var attempts = 0;
    var correct = 0;
    for (final q in questions) {
      attempts += progress.attempts[q.id] ?? 0;
      correct += progress.correct[q.id] ?? 0;
    }
    if (attempts == 0) return const Icon(Icons.chevron_right);
    final pct = (correct / attempts * 100).round();
    final Color color;
    final IconData icon;
    if (pct >= 90) {
      color = AppColors.correct(context);
      icon = Icons.check_circle;
    } else if (pct >= 70) {
      color = AppColors.warning(context);
      icon = Icons.timelapse;
    } else {
      color = AppColors.wrong(context);
      icon = Icons.error_outline;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 4),
        Text('$pct%',
            style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        const Icon(Icons.chevron_right),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/banner_ad_bar.dart';
import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/config/free_tier.dart';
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
          // Two icons, not three: with a third the bar had no room left for the
          // app's own name in either language, and it ellipsized "Prep" and
          // "٦٣ وSIE" out of it. The name is what the store listing shows, so
          // the bar gives up the actions instead. Do not add a third icon back.
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (route) => context.push(route),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: '/glossary',
                child: ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(context.tr('glossary')),
                ),
              ),
              PopupMenuItem(
                value: '/stats',
                child: ListTile(
                  leading: const Icon(Icons.bar_chart),
                  title: Text(context.tr('statsTitle')),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
            child: Text(
              context.tr('homeGreeting'),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          _Hero(
            progress: progress,
            total: total,
            onContinue: () async {
              final id = cats.any((c) => c.id == progress.lastCategory)
                  ? progress.lastCategory
                  : (cats.isNotEmpty ? cats.first.id : '');
              if (id.isEmpty) return;
              final c = cats.firstWhere((c) => c.id == id);
              final qs =
                  ref.read(categoryQuestionsProvider(id)).value ??
                  const <Question>[];
              if (qs.isEmpty) return;
              final open = await freeOpenQuestions(qs, c.id,
                  gating: ref.read(billingProvider).gating);
              if (!context.mounted || open.isEmpty) return;
              context.push(
                '/quiz',
                extra: QuizConfig(
                  title: c.title,
                  questions: List.of(open)..shuffle(),
                  mode: QuizMode.practice,
                  categoryId: c.id,
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: _AccuracyVsPass(progress: progress),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.timer_outlined,
                  tint: const Color(0xFF546E7A),
                  label: context.tr('homeQuickExam'),
                  onTap: () => context.push('/exam'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAction(
                  icon: Icons.replay_outlined,
                  tint: const Color(0xFFD2552B),
                  label: context.tr('homeQuickMissed'),
                  onTap: () => context.push('/review'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('homeCategories'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...tilesWithTrackHeaders(
            cats,
            (c) => _CategoryTile(category: c, icons: _icons),
          ),
        ],
      ),
          ),
          const BannerAdBar(),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.tint,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: tint, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.progress,
    required this.total,
    required this.onContinue,
  });
  final ProgressData progress;
  final int total;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final frac = total == 0
        ? 0.0
        : (progress.answeredCount / total).clamp(0.0, 1.0);
    final pct = (frac * 100).round();
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.heroA, AppColors.heroB],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: frac,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.white24,
                        color: AppColors.gold,
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: t.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('homeReadiness'),
                      style: t.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      progress.answeredCount == 0
                          ? context.tr('homeOfBankNone')
                          : context.tr('homeOfBank', {
                              'done': '${progress.answeredCount}',
                              'total': '$total',
                            }),
                      style: t.bodyMedium?.copyWith(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${context.tr('homeDailyProgress', {'done': '${progress.todayCount}', 'goal': '${progress.dailyGoal}'})}'
                      '${progress.streak == 0 ? '' : '  ·  ${context.tr('homeStreak', {'n': '${progress.streak}'})}'}',
                      style: t.bodySmall?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.heroA,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: onContinue,
              icon: const Icon(Icons.play_arrow_rounded, size: 26),
              label: Text(
                context.tr('homeContinue'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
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
    final answered = questions
        .where((q) => progress.attempts.containsKey(q.id))
        .length;
    final empty = questions.isEmpty;
    final allSample = questions.isNotEmpty && questions.every((q) => q.sample);

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color:
                (empty
                        ? Theme.of(context).disabledColor
                        : Theme.of(context).colorScheme.primary)
                    .withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icons[category.icon] ?? Icons.school,
            color: empty
                ? Theme.of(context).disabledColor
                : Theme.of(context).colorScheme.primary,
          ),
        ),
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
        subtitle: Text(
          empty
              ? context.tr('comingSoon')
              : context.tr('questionsCount', {'n': '${questions.length}'}) +
                    (answered > 0
                        ? '  ·  ${context.tr('nDone', {'n': '$answered'})}'
                        : ''),
        ),
        trailing: empty
            ? null
            : _AccuracyBadge(questions: questions, progress: progress),
        onTap: empty
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.tr('emptyCategoryBody'))),
              )
            : () async {
                ref
                    .read(progressProvider.notifier)
                    .setLastCategory(category.id);
                final open = await freeOpenQuestions(questions, category.id,
                    gating: ref.read(billingProvider).gating);
                if (!context.mounted || open.isEmpty) return;
                context.push(
                  '/quiz',
                  extra: QuizConfig(
                    title: category.title,
                    questions: List.of(open)..shuffle(),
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
      return Text(
        context.tr('homeAccuracyNeed'),
        style: Theme.of(context).textTheme.bodyMedium,
      );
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
        Text(
          context.tr('homeAccuracyNote'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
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
        Text(
          '$pct%',
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
        const Icon(Icons.chevron_right),
      ],
    );
  }
}

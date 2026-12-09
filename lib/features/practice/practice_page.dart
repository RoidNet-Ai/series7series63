import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/banner_ad_bar.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/track_header.dart';
import '../../core/config/app_config.dart';
import '../quiz/session.dart';

/// Category list with per-category mode choice (all / unseen / missed).
class PracticePage extends ConsumerWidget {
  const PracticePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(orderedCategoriesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('practiceTitle'))),
      body: Column(
        children: [
          Expanded(
            child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SmartModes(),
          const SizedBox(height: 8),
          ...tilesWithTrackHeaders(cats, (c) => _PracticeTile(category: c)),
        ],
      ),
          ),
          const BannerAdBar(),
        ],
      ),
    );
  }
}

class _PracticeTile extends ConsumerWidget {
  const _PracticeTile({required this.category});
  final QuizCategory category;

  void _start(BuildContext context, WidgetRef ref, List<Question> pool,
      String suffix) {
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('emptyCategoryBody'))));
      return;
    }
    ref.read(progressProvider.notifier).setLastCategory(category.id);
    context.push(
      '/quiz',
      extra: QuizConfig(
        title: '${category.title}$suffix',
        questions: List.of(pool)..shuffle(),
        mode: QuizMode.practice,
        categoryId: category.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    final progress = ref.watch(progressProvider);
    if (questions.isEmpty) {
      return Card(
        child: ListTile(
          title: Text(category.title),
          subtitle: Text(context.tr('comingSoon')),
          enabled: false,
        ),
      );
    }
    final unseen = questions
        .where((q) => !progress.attempts.containsKey(q.id))
        .toList();
    final missed =
        questions.where((q) => progress.missed.contains(q.id)).toList();
    final answered = questions.length - unseen.length;

    return Card(
      child: ExpansionTile(
        title: Text(category.title),
        subtitle: Text(
            '${questions.length}  ·  ${context.tr('nDone', {'n': '$answered/${questions.length}'})}  ·  ${context.tr('nMissed', {'n': '${missed.length}'})}'),
        childrenPadding:
            const EdgeInsetsDirectional.only(start: 16, end: 16, bottom: 12),
        children: [
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: questions.isEmpty ? 0 : answered / questions.length,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () => _start(context, ref, questions, ''),
                child: Text(context.tr('practiceAll')),
              ),
              OutlinedButton(
                onPressed: unseen.isEmpty
                    ? null
                    : () => _start(context, ref, unseen, ' · ${context.tr('suffixNew')}'),
                child: Text(
                    '${context.tr('practiceUnseen')} (${unseen.length})'),
              ),
              OutlinedButton(
                onPressed: missed.isEmpty
                    ? null
                    : () => _start(context, ref, missed, ' · ${context.tr('suffixMissed')}'),
                child: Text(
                    '${context.tr('practiceMissed')} (${missed.length})'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


/// Cross-category study modes: random, hard, saved, diagnostic.
class _SmartModes extends ConsumerWidget {
  const _SmartModes();

  void _go(BuildContext context, String title, List<Question> pool,
      {QuizMode mode = QuizMode.practice,
      int? timeLimitSec,
      double passScore = 0.7,
      bool proOnly = false}) {
    if (pool.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('smartEmpty'))));
      return;
    }
    context.push(
      '/quiz',
      extra: QuizConfig(
        title: title,
        questions: pool,
        mode: mode,
        categoryId: 'mixed',
        timeLimitSec: timeLimitSec,
        passScore: passScore,
        proOnly: proOnly,
      ),
    );
  }

  List<Question> _take(List<Question> pool, int n) {
    final copy = List<Question>.of(pool)..shuffle();
    return copy.take(n).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(allQuestionsProvider).value ?? const <Question>[];
    final progress = ref.watch(progressProvider);

    List<Question> hard() {
      final scored = <Question>[
        for (final q in all)
          if ((progress.attempts[q.id] ?? 0) > 0 &&
              (progress.correct[q.id] ?? 0) / progress.attempts[q.id]! < 0.7)
            q,
      ];
      scored.sort((a, b) {
        final ra = (progress.correct[a.id] ?? 0) / progress.attempts[a.id]!;
        final rb = (progress.correct[b.id] ?? 0) / progress.attempts[b.id]!;
        return ra.compareTo(rb);
      });
      return scored.take(20).toList()..shuffle();
    }

    Widget tile(IconData icon, String title, String sub, VoidCallback onTap) {
      return Card(
        child: ListTile(
          leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
          title: Text(title),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr('smartModes'),
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        tile(Icons.shuffle, context.tr('smartRandom'),
            context.tr('smartRandomSub'),
            () => _go(context, context.tr('smartRandom'), _take(all, 20))),
        const SizedBox(height: 8),
        tile(Icons.whatshot_outlined, context.tr('smartHard'),
            context.tr('smartHardSub'),
            () => _go(context, context.tr('smartHard'), hard(),
                proOnly: true)),
        const SizedBox(height: 8),
        tile(
            Icons.bookmark_outline,
            context.tr('smartSaved'),
            context.tr('smartSavedSub'),
            () => _go(
                context,
                context.tr('smartSaved'),
                (all.where((q) => progress.bookmarks.contains(q.id)).toList()
                  ..shuffle()))),
        const SizedBox(height: 8),
        tile(
            Icons.fact_check_outlined,
            context.tr('smartDiagnostic'),
            context.tr('smartDiagnosticSub'),
            () {
              final track = AppConfig.track(progress.track);
              final own = [
                for (final q in all)
                  if (q.categoryId.startsWith('${track.id}_')) q,
              ];
              final n = own.length < 30 ? own.length : 30;
              _go(context, context.tr('smartDiagnostic'), _take(own, n),
                  mode: QuizMode.exam,
                  timeLimitSec: (track.minutes * 60 * n / track.questions).round(),
                  passScore: track.passScore);
            }),
        const SizedBox(height: 16),
      ],
    );
  }
}

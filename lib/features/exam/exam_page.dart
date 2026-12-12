import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/config/free_tier.dart';
import '../../core/data/question_repository.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/question.dart';
import '../../core/widgets/track_header.dart';
import '../quiz/session.dart';

/// Exam simulator: timed sessions with no feedback until the end. Each exam
/// track has a full mock at the real pace and pass mark, plus topic exams.
class ExamPage extends ConsumerWidget {
  const ExamPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(orderedCategoriesProvider);
    final all = ref.watch(allQuestionsProvider).value ?? const <Question>[];
    final trackIds = [
      for (final t in AppConfig.tracks)
        if (cats.any((c) => c.track == t.id)) t.id,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('examTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.tr('examSubtitle'),
              style: Theme.of(context).textTheme.bodyMedium),
          for (final id in trackIds) ...[
            TrackHeader(track: AppConfig.track(id)),
            _FullMockTile(
              track: AppConfig.track(id),
              pool: [
                for (final q in all)
                  if (cats.any((c) => c.id == q.categoryId && c.track == id)) q,
              ],
            ),
            for (final c in cats.where((c) => c.track == id))
              _CategoryExamTile(category: c),
          ],
        ],
      ),
    );
  }
}

List<Question> _pick(List<Question> pool, int n) {
  final copy = List<Question>.of(pool)..shuffle();
  return copy.take(n).toList();
}

/// Full mock for one track: up to the real question count, with the real
/// pace (minutes per question) and pass mark.
class _FullMockTile extends ConsumerWidget {
  const _FullMockTile({required this.track, required this.pool});
  final ExamTrack track;
  final List<Question> pool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (pool.isEmpty) return const SizedBox.shrink();
    final n = pool.length < track.questions ? pool.length : track.questions;
    final timeSec = (track.minutes * 60 * n / track.questions).round();
    return _ExamTile(
      title: context.tr('examFull'),
      count: n,
      timeSec: timeSec,
      icon: Icons.timer_outlined,
      onTap: () async {
        // The daily free mock draws only from each bank's free share; the
        // paid questions stay locked even inside a mock.
        final open = await freeOpenMixed(pool,
            gating: ref.read(billingProvider).gating);
        if (!context.mounted || open.isEmpty) return;
        final count = open.length < n ? open.length : n;
        context.push('/quiz',
            extra: QuizConfig(
              title: '${track.short} ${context.tr('examSuffix')}',
              questions: _pick(open, count),
            mode: QuizMode.exam,
            categoryId: 'mixed_${track.id}',
              timeLimitSec: timeSec,
              passScore: track.passScore,
            ));
      },
    );
  }
}

class _CategoryExamTile extends ConsumerWidget {
  const _CategoryExamTile({required this.category});
  final QuizCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions =
        ref.watch(categoryQuestionsProvider(category.id)).value ?? const [];
    if (questions.isEmpty) return const SizedBox.shrink();
    final track = AppConfig.track(category.track);
    final n = questions.length < 20 ? questions.length : 20;
    final timeSec = (track.minutes * 60 * n / track.questions).round();
    return _ExamTile(
      title: category.title,
      count: n,
      timeSec: timeSec,
      icon: Icons.assignment_outlined,
      onTap: () async {
        final open = await freeOpenQuestions(questions, category.id,
            gating: ref.read(billingProvider).gating);
        if (!context.mounted || open.isEmpty) return;
        final count = open.length < n ? open.length : n;
        context.push('/quiz',
            extra: QuizConfig(
              title: '${category.title} ${context.tr('examSuffix')}',
              questions: _pick(open, count),
            mode: QuizMode.exam,
            categoryId: category.id,
              timeLimitSec: timeSec,
              passScore: track.passScore,
            ));
      },
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({
    required this.title,
    required this.count,
    required this.timeSec,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final int count;
  final int timeSec;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final countStr = context.tr('examQuestions', {'n': '$count'});
    final minStr =
        context.tr('examMinutes', {'n': '${(timeSec / 60).round()}'});
    return Card(
      child: ListTile(
        leading:
            Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text('$countStr  ·  $minStr'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

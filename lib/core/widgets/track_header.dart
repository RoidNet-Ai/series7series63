import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../data/question_repository.dart';
import '../l10n/strings.dart';
import '../models/question.dart';
import '../state/app_state.dart';

/// Categories with the user's primary exam track first, keeping manifest
/// order inside each track.
final orderedCategoriesProvider = Provider<List<QuizCategory>>((ref) {
  final cats = ref.watch(categoriesProvider).value ?? const <QuizCategory>[];
  final primary = ref.watch(progressProvider.select((p) => p.track));
  final order = [
    primary,
    for (final t in AppConfig.tracks)
      if (t.id != primary) t.id,
  ];
  return [for (final id in order) ...cats.where((c) => c.track == id)];
});

/// Section title for one exam track with its real exam facts.
class TrackHeader extends StatelessWidget {
  const TrackHeader({super.key, required this.track});
  final ExamTrack track;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The title scales down rather than breaking: a single Arabic word has no
          // space to wrap at, and Flutter breaks it between letters instead.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(track.name, style: theme.textTheme.titleMedium),
          ),
          Text(
            context.tr('trackExamInfo', {
              'n': '${track.questions}',
              'min': '${track.minutes}',
              'pct': context.passLabel(track.passPct, track.passOfficial),
            }),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Builds a list of tiles, inserting a [TrackHeader] when the track changes.
List<Widget> tilesWithTrackHeaders(
  List<QuizCategory> cats,
  Widget Function(QuizCategory) tile,
) {
  final out = <Widget>[];
  String? last;
  for (final c in cats) {
    if (c.track != last) {
      out.add(TrackHeader(track: AppConfig.track(c.track)));
      last = c.track;
    }
    out.add(tile(c));
  }
  return out;
}

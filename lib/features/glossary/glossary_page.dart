import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/l10n/text_direction.dart';

class _Term {
  const _Term(this.term, this.definition);
  final String term;
  final String definition;
}

Future<List<_Term>> _load() async {
  final raw = await rootBundle.loadString('assets/glossary/glossary.json');
  return [
    for (final e in jsonDecode(raw) as List)
      _Term(e['t'] as String, e['d'] as String),
  ];
}

/// Searchable list of exam terms. Terms and definitions stay in English,
/// like the exam itself.
class GlossaryPage extends StatefulWidget {
  const GlossaryPage({super.key});

  @override
  State<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends State<GlossaryPage> {
  late final Future<List<_Term>> _terms = _load();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          decoration: InputDecoration(
            hintText: context.tr('glossaryHint'),
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        ),
      ),
      body: FutureBuilder<List<_Term>>(
        future: _terms,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!
              .where((t) =>
                  _query.isEmpty ||
                  t.term.toLowerCase().contains(_query) ||
                  t.definition.toLowerCase().contains(_query))
              .toList();
          if (items.isEmpty) {
            return Center(child: Text(context.tr('searchEmpty')));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 24),
            itemBuilder: (context, i) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isolateRun(items[i].term, Directionality.of(context)),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(isolateRun(items[i].definition, Directionality.of(context))),
              ],
            ),
          );
        },
      ),
    );
  }
}

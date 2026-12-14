import 'package:material_ui/material_ui.dart';

import '../../state/app_controller.dart';
import 'word_filter.dart';

class WordSearchAndFilters extends StatelessWidget {
  const WordSearchAndFilters({
    super.key,
    required this.controller,
    required this.searchController,
    required this.query,
    required this.filter,
    required this.totalCount,
    required this.todoCount,
    required this.doneCount,
    required this.onQueryChanged,
    required this.onCleared,
    required this.onFilterChanged,
  });

  final AppController controller;
  final TextEditingController searchController;
  final String query;
  final WordFilter filter;
  final int totalCount;
  final int todoCount;
  final int doneCount;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onCleared;
  final ValueChanged<WordFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return LayoutBuilder(
      builder: (context, constraints) {
        final searchField = TextField(
          controller: searchController,
          onChanged: onQueryChanged,
          decoration: InputDecoration(
            hintText: c.t('words.search_hint'),
            prefixIcon: const Icon(Icons.search_rounded, size: 18),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: c.t('lesson.clear'),
                    onPressed: () {
                      onCleared();
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: const OutlineInputBorder(),
          ),
        );
        final filterBar = SegmentedButton<WordFilter>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            textStyle: const TextStyle(fontSize: 12.5),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          segments: <ButtonSegment<WordFilter>>[
            ButtonSegment<WordFilter>(
              value: WordFilter.all,
              label: Text(
                c.t('words.filter_all_count',
                    <String, Object>{'count': totalCount}),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment<WordFilter>(
              value: WordFilter.todo,
              label: Text(
                c.t('words.filter_todo_count',
                    <String, Object>{'count': todoCount}),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment<WordFilter>(
              value: WordFilter.done,
              label: Text(
                c.t('words.filter_done_count',
                    <String, Object>{'count': doneCount}),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          selected: <WordFilter>{filter},
          onSelectionChanged: (next) => onFilterChanged(next.first),
        );
        if (constraints.maxWidth >= 620) {
          return Row(
            children: <Widget>[
              Expanded(child: searchField),
              const SizedBox(width: 12),
              filterBar,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            searchField,
            const SizedBox(height: 8),
            filterBar,
          ],
        );
      },
    );
  }
}

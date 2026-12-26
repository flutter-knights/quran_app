import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/search_field.dart';
import 'package:quran_app/core/widgets/layout/app_sheet.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/services/kitab_search.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';

typedef HadithFilter = ({int? kitabId, HadithStatus? grade});

Future<void> showFilterSheet(
  BuildContext context, {
  required HadithBook book,
  required HadithFilter filter,
  required ValueChanged<HadithFilter> onChanged,
}) => showAppSheet<void>(
  context,
  builder: (_) => FilterSheet(book: book, filter: filter, onChanged: onChanged),
);

class GradeChips extends StatelessWidget {
  const GradeChips({
    super.key,
    required this.book,
    required this.filter,
    required this.onChanged,
  });

  final HadithBook book;
  final HadithFilter filter;
  final ValueChanged<HadithFilter> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: PendingS.of(context).hadith_grade,
      child: Row(
        spacing: 8,
        children: [
          for (final grade in [null, ...book.grades])
            _GradeChip(
              grade: grade,
              count: book.countOf(kitabId: filter.kitabId, grade: grade),
              selected: filter.grade == grade,
              onTap: () => onChanged((kitabId: filter.kitabId, grade: grade)),
            ),
        ],
      ),
    ),
  );
}

class _GradeChip extends StatefulWidget {
  const _GradeChip({
    required this.grade,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final HadithStatus? grade;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_GradeChip> createState() => _GradeChipState();
}

class _GradeChipState extends State<_GradeChip> {
  @override
  void initState() {
    super.initState();
    if (widget.selected) _bringIn();
  }

  @override
  void didUpdateWidget(_GradeChip old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _bringIn();
  }

  void _bringIn() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) Scrollable.ensureVisible(context, alignment: .5);
  });

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    child: AppChip(
      '${gradeName(context, widget.grade)} ${digits(context, widget.count)}',
      selected: widget.selected,
      enabled: widget.grade == null || widget.count > 0,
      onTap: widget.onTap,
    ),
  );
}

class FilterSheet extends StatefulWidget {
  const FilterSheet({
    super.key,
    required this.book,
    required this.filter,
    required this.onChanged,
  });

  final HadithBook book;
  final HadithFilter filter;
  final ValueChanged<HadithFilter> onChanged;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  static const _roomForHeader = 560;

  late var _filter = widget.filter;
  final _query = TextEditingController();
  final _header = GlobalKey();
  final _beforeChosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _beforeChosen.currentContext;
      if (row != null) Scrollable.ensureVisible(row);
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _apply(HadithFilter filter) {
    setState(() => _filter = filter);
    widget.onChanged(filter);
  }

  @override
  Widget build(BuildContext context) {
    final free = _filter.kitabId == null && _filter.grade == null;
    final s = PendingS.of(context);
    final header = _headerOf(context);
    final kutub = _kutubOf(context);
    return AppSheet(
      title: s.hadith_filter,
      scrolls: false,
      trailing: AppButton(
        s.hadith_clearFilter,
        kind: AppButtonKind.text,
        small: true,
        onPressed: free ? null : () => _apply((kitabId: null, grade: null)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final room =
              box.maxHeight >=
              MediaQuery.textScalerOf(context).scale(1) * _roomForHeader;
          return room
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    const RowDivider(),
                    Flexible(child: SingleChildScrollView(child: kutub)),
                  ],
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [header, kutub],
                  ),
                );
        },
      ),
    );
  }

  Widget _headerOf(BuildContext context) {
    final s = PendingS.of(context);
    final book = widget.book;
    final kitab = book.kitab(_filter.kitabId);
    final shown = countedHadith(
      context,
      book.countOf(kitabId: _filter.kitabId, grade: _filter.grade),
      _filter.grade,
    );
    return Column(
      key: _header,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: AppText(
                  kitab == null
                      ? shown
                      : s.hadith_inKitab(shown, kitabLabel(context, kitab)),
                  color: context.furqan.ink2,
                ),
              ),
              const SizedBox(height: 12),
              AppText(s.hadith_grade, role: TextRole.heading, heading: true),
              GradeChips(book: book, filter: _filter, onChanged: _apply),
              const SizedBox(height: 12),
              AppText(s.hadith_kitab, role: TextRole.heading, heading: true),
              const SizedBox(height: 8),
              SearchField(
                controller: _query,
                hint: s.hadith_kitabField,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        _KitabChoice(
          title: s.hadith_allKutub,
          count: book.countOf(grade: _filter.grade),
          selected: _filter.kitabId == null,
          onTap: () => _apply((kitabId: null, grade: _filter.grade)),
        ),
      ],
    );
  }

  Widget _kutubOf(BuildContext context) {
    final s = PendingS.of(context);
    final kutub = searchKutub(widget.book.kutub, _query.text);
    if (kutub.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpace.gutter),
        child: AppText(s.hadith_noKitab, color: context.furqan.ink2),
      );
    }
    final chosen = kutub.indexWhere((k) => k.id == widget.filter.kitabId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, kitab) in kutub.indexed) ...[
          if (i > 0) const RowDivider(inset: AppSpace.gutter),
          _KitabChoice(
            key: i == chosen - 1 ? _beforeChosen : null,
            title: s.hadith_kitabNumbered(
              digits(context, kitab.number),
              kitabName(context, kitab),
            ),
            count: kitab.countOf(_filter.grade),
            selected: _filter.kitabId == kitab.id,
            onTap: () => _apply((kitabId: kitab.id, grade: _filter.grade)),
          ),
        ],
      ],
    );
  }
}

class _KitabChoice extends StatelessWidget {
  const _KitabChoice({
    super.key,
    required this.title,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => RadioRow(
    title: title,
    selected: selected,
    onTap: count == 0 && !selected ? null : onTap,
    trailing: AppText(
      digits(context, count),
      weight: FontWeight.w600,
      color: context.furqan.ink2,
    ),
  );
}

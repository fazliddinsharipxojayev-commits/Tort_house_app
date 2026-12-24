import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../core/utils/dates.dart';
import 'app_icons.dart';
import 'bottom_sheet_host.dart';
import 'common.dart';

/// O‘zbekcha oylik taqvim: [first] dan [last] gacha bitta kun tanlanadi.
Future<DateTime?> showCalendarSheet(
  BuildContext context, {
  required String title,
  required DateTime first,
  required DateTime last,
  DateTime? selected,
}) => showAppSheet<DateTime>(
  context,
  builder: (_) => _CalendarSheet(
    title: title,
    first: dateOnly(first),
    last: dateOnly(last),
    selected: selected == null ? null : dateOnly(selected),
  ),
);

class _CalendarSheet extends StatefulWidget {
  const _CalendarSheet({
    required this.title,
    required this.first,
    required this.last,
    required this.selected,
  });

  final String title;
  final DateTime first;
  final DateTime last;
  final DateTime? selected;

  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  late DateTime _month = _monthOf(widget.selected ?? widget.first);

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final blanks = _month.weekday - 1;
    final cells = <Widget>[
      for (var i = 0; i < blanks; i++) const SizedBox.shrink(),
      for (var day = 1; day <= daysInMonth; day++)
        _day(DateTime(_month.year, _month.month, day)),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: AppTypography.h1),
          const SizedBox(height: 14),
          Row(
            children: [
              CircleIconButton(
                icon: AppIconKind.back,
                iconSize: 18,
                label: 'Oldingi oy',
                onTap: _month.isAfter(_monthOf(widget.first))
                    ? () => _shift(-1)
                    : null,
                color: _month.isAfter(_monthOf(widget.first))
                    ? AppColors.burgundy
                    : AppColors.line,
              ),
              Expanded(
                child: Text(
                  formatMonth(_month),
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyStrong,
                ),
              ),
              CircleIconButton(
                icon: AppIconKind.chevronRight,
                iconSize: 18,
                label: 'Keyingi oy',
                onTap: _month.isBefore(_monthOf(widget.last))
                    ? () => _shift(1)
                    : null,
                color: _month.isBefore(_monthOf(widget.last))
                    ? AppColors.burgundy
                    : AppColors.line,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final name in weekdayNamesShort)
                Expanded(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < cells.length; row += 7)
            Row(
              children: [
                for (final cell in cells.sublist(row, row + 7))
                  Expanded(child: SizedBox(height: 46, child: cell)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _day(DateTime date) {
    final enabled = !date.isBefore(widget.first) && !date.isAfter(widget.last);
    final selected = date == widget.selected;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: formatDayLong(date),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: selected ? AppColors.burgundy : Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled ? () => Navigator.of(context).pop(date) : null,
            child: Center(
              child: Text(
                '${date.day}',
                style: AppTypography.body.copyWith(
                  height: 1.1,
                  fontWeight: enabled ? FontWeight.w700 : FontWeight.w400,
                  color: selected
                      ? AppColors.card
                      : enabled
                      ? AppColors.ink
                      : const Color(0x667D5F63),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

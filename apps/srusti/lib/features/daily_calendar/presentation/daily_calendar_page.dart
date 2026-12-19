import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/panchanga_samples.dart';
import 'daily_details.dart';

class DailyCalendarPage extends StatefulWidget {
  const DailyCalendarPage({super.key, required this.date});

  final DateTime date;

  @override
  State<DailyCalendarPage> createState() => _DailyCalendarPageState();
}

class _DailyCalendarPageState extends State<DailyCalendarPage> {
  // Page indices are civil days. UTC arithmetic keeps consecutive pages one
  // date apart even when the device time zone changes its UTC offset.
  static final _firstDay = DateTime.utc(1);
  static final _dayCount =
      DateTime.utc(9999, 12, 31).difference(_firstDay).inDays + 1;

  late int _dayIndex = DateTime.utc(
    widget.date.year,
    widget.date.month,
    widget.date.day,
  ).difference(_firstDay).inDays;
  late final _pages = PageController(initialPage: _dayIndex);

  DateTime _dateAt(int index) {
    final civilDay = _firstDay.add(Duration(days: index));
    return DateTime(civilDay.year, civilDay.month, civilDay.day);
  }

  void _goTo(int index) {
    _pages.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final panchanga = PanchangaSamples(strings);
    final scrollBehavior = ScrollConfiguration.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 360;
    final contentInset = narrow ? AppSpacing.md : AppSpacing.lg;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title: Text(
          strings.dailyCalendar,
          style: theme.appBarTheme.titleTextStyle?.copyWith(
            color: AppColors.grey600,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colorScheme.outlineVariant),
        ),
        actions: [
          AppIconButton(
            icon: Icons.chevron_left,
            tooltip: strings.previousDay,
            size: 48,
            onPressed: _dayIndex > 0 ? () => _goTo(_dayIndex - 1) : null,
          ),
          AppIconButton(
            icon: Icons.chevron_right,
            tooltip: strings.nextDay,
            size: 48,
            onPressed: _dayIndex < _dayCount - 1
                ? () => _goTo(_dayIndex + 1)
                : null,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ScrollConfiguration(
              behavior: scrollBehavior.copyWith(
                dragDevices: {
                  ...scrollBehavior.dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: PageView.builder(
                controller: _pages,
                itemCount: _dayCount,
                onPageChanged: (index) => setState(() => _dayIndex = index),
                itemBuilder: (context, index) {
                  final date = _dateAt(index);
                  return ListView(
                    key: PageStorageKey(date),
                    padding: EdgeInsets.fromLTRB(
                      contentInset,
                      AppSpacing.lg,
                      contentInset,
                      AppSpacing.lg,
                    ),
                    children: [
                      Text(
                        DateFormat.EEEE(locale).format(date),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Semantics(
                        header: true,
                        child: Text(
                          DateFormat.yMMMMd(locale).format(date),
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontSize: narrow ? 30 : 34,
                            height: 1.32,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DailyDetails(day: panchanga.forDate(date)),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

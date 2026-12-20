import 'package:flutter/material.dart';

abstract final class CalendarPaper {
  static const background = Color(0xFFFDFBF1);
  static const sheet = Color(0xFFFFFFFA);
  static const emptyCell = Color(0xFFF4FCFD);
  static const sundayCell = Color(0xFFFFF8F5);
  static const gold = Color(0xFFFFDC23);
  static const sidebar = Color(0xFFFFEE8B);
  static const ink = Color(0xFF292266);
  static const secondaryInk = Color(0xFF185578);
  static const blue = Color(0xFF086C9F);
  static const violet = Color(0xFF822467);
  static const red = Color(0xFFC32630);
  static const rule = Color(0xFFD6A82D);
  static const gridRule = Color(0xFF50AFC5);
  static const today = Color(0xFFFFF2B5);
  static const todayRule = Color(0xFFBD6418);
  static const displayFont = 'NotoSerifKannada';
  static const condensedFont = 'BarlowCondensed';

  static const weekdays = [
    Color(0xFFBD2930),
    Color(0xFF037A9E),
    Color(0xFF9D2466),
    Color(0xFF245188),
    Color(0xFFA34813),
    Color(0xFF167143),
    Color(0xFF9E2F34),
  ];
}

class CalendarMasthead extends StatelessWidget {
  const CalendarMasthead({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CalendarPaper.blue,
        border: Border(bottom: BorderSide(color: CalendarPaper.gold, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: CalendarPaper.sheet,
            fontFamily: CalendarPaper.displayFont,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            height: 1.35,
          ),
        ),
      ),
    );
  }
}

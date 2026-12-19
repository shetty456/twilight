import 'package:flutter/material.dart';

abstract final class CalendarPaper {
  static const background = Color(0xFFFCF1D7);
  static const sheet = Color(0xFFFFFAEB);
  static const emptyCell = Color(0xFFF4E6C5);
  static const sundayCell = Color(0xFFFCEBDE);
  static const gold = Color(0xFFF6CC60);
  static const weekday = Color(0xFFF4D881);
  static const ink = Color(0xFF271812);
  static const secondaryInk = Color(0xFF684735);
  static const maroon = Color(0xFF751E22);
  static const red = Color(0xFFAA241F);
  static const rule = Color(0xFFB18463);
  static const today = Color(0xFFFFDD82);
  static const todayRule = Color(0xFF9B5316);
  static const displayFont = 'NotoSerifKannada';
}

class CalendarMasthead extends StatelessWidget {
  const CalendarMasthead({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CalendarPaper.maroon,
        border: Border.symmetric(
          horizontal: BorderSide(color: CalendarPaper.gold, width: 2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Expanded(child: Divider(color: CalendarPaper.gold)),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CalendarPaper.sheet,
                    fontFamily: CalendarPaper.displayFont,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const Expanded(child: Divider(color: CalendarPaper.gold)),
          ],
        ),
      ),
    );
  }
}

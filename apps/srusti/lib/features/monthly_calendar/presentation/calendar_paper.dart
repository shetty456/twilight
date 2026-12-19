import 'package:flutter/material.dart';

abstract final class CalendarPaper {
  static const background = Color(0xFFFFF7E4);
  static const sheet = Color(0xFFFFFBEE);
  static const emptyCell = Color(0xFFF7EAD3);
  static const sundayCell = Color(0xFFFFF1E5);
  static const gold = Color(0xFFF3CD80);
  static const heading = Color(0xFFF6E0AF);
  static const ink = Color(0xFF37251C);
  static const secondaryInk = Color(0xFF745342);
  static const maroon = Color(0xFF722D29);
  static const red = Color(0xFFA12622);
  static const rule = Color(0xFFBD8B71);
  static const today = Color(0xFFFFE7A5);
  static const todayRule = Color(0xFFA56116);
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
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 9),
        child: Row(
          children: [
            const _MastheadOrnament(),
            Flexible(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: CalendarPaper.background,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ),
            const _MastheadOrnament(),
          ],
        ),
      ),
    );
  }
}

class _MastheadOrnament extends StatelessWidget {
  const _MastheadOrnament();

  @override
  Widget build(BuildContext context) {
    return const Expanded(
      child: Row(
        children: [
          Expanded(child: Divider(color: CalendarPaper.rule)),
          CustomPaint(size: Size(36, 22), painter: _LotusPainter()),
          Expanded(child: Divider(color: CalendarPaper.rule)),
        ],
      ),
    );
  }
}

class _LotusPainter extends CustomPainter {
  const _LotusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 36, size.height / 22);
    final outline = Paint()
      ..color = CalendarPaper.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final petals = Path()
      ..moveTo(18, 17)
      ..quadraticBezierTo(10, 9, 18, 3)
      ..quadraticBezierTo(26, 9, 18, 17)
      ..quadraticBezierTo(8, 16, 5, 8)
      ..quadraticBezierTo(14, 8, 18, 17)
      ..quadraticBezierTo(22, 8, 31, 8)
      ..quadraticBezierTo(28, 16, 18, 17)
      ..moveTo(12, 20)
      ..lineTo(24, 20);
    canvas.drawPath(petals, outline);
  }

  @override
  bool shouldRepaint(_LotusPainter oldDelegate) => false;
}

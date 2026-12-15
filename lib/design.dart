import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'wallet.dart';

const blue = Color(0xff3169f6),
    ink = Color(0xff19253b),
    muted = Color(0xff65738b),
    border = Color(0xffe9edf4),
    canvas = Color(0xfff5f7fb),
    soft = Color(0xffedf3ff),
    coral = Color(0xffde5527),
    mint = Color(0xff0a9279),
    white = Colors.white;
const line = Divider(height: 1, thickness: 1, color: border);
TextStyle type(
  double size, {
  Color color = ink,
  int weight = 600,
  double spacing = -.35,
}) => TextStyle(
  fontFamily: 'Pretendard',
  fontSize: size,
  color: color,
  letterSpacing: spacing,
  height: 1.35,
  fontWeight: FontWeight.values[weight ~/ 100 - 1],
  fontVariations: [FontVariation('wght', weight.toDouble())],
);
Radius radius(double r) => Radius.circular(r);
BorderRadius rounded(double r) => BorderRadius.circular(r);
Widget gap(double n) => SizedBox(height: n, width: n);
bool wide(BuildContext ctx) => MediaQuery.sizeOf(ctx).width >= 820;

ThemeData get certyTheme {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Pretendard',
    scaffoldBackgroundColor: canvas,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: blue,
          brightness: Brightness.light,
        ).copyWith(
          primary: blue,
          onPrimary: white,
          surface: white,
          onSurface: ink,
          outline: border,
          primaryContainer: soft,
          onPrimaryContainer: blue,
          surfaceContainerHighest: canvas,
        ),
  );
  return base.copyWith(
    dividerColor: border,
    splashFactory: InkSparkle.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: white,
        minimumSize: const Size(44, 46),
        textStyle: type(15, weight: 700),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: rounded(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: type(15, weight: 600)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: canvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: type(15, color: muted, weight: 500),
      hintStyle: type(15, color: muted, weight: 400),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: rounded(13),
      ),
      border: OutlineInputBorder(borderRadius: rounded(13)),
      focusedBorder: OutlineInputBorder(
        borderRadius: rounded(13),
        borderSide: const BorderSide(color: blue, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: type(15, color: white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: rounded(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: white,
      shape: RoundedRectangleBorder(borderRadius: rounded(24)),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel(this.child, {super.key, this.inset = 20});
  final Widget child;
  final double inset;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: white,
      borderRadius: rounded(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x070e3168),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: rounded(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: EdgeInsets.all(inset), child: child),
    ),
  );
}

class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.name, this.kind, {super.key, this.size = 46});
  final String name;
  final Kind kind;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (symbol, color) = switch (matchItem(name)?.name ?? kind.name) {
      'SQLD' => (Icons.storage_rounded, const Color(0xff7356dc)),
      '한국사능력검정시험' ||
      'history' => (Icons.account_balance_rounded, const Color(0xffc2811b)),
      '컴퓨터활용능력' => (Icons.desktop_windows_rounded, mint),
      'language' => (Icons.language_rounded, blue),
      'license' => (Icons.directions_car_rounded, const Color(0xff526886)),
      'course' => (Icons.school_rounded, mint),
      'award' => (Icons.emoji_events_rounded, const Color(0xffcf841d)),
      'activity' => (Icons.groups_rounded, const Color(0xff9459d0)),
      _ => (Icons.workspace_premium_rounded, blue),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: rounded(size * .31),
      ),
      child: Icon(symbol, size: size * .53, color: color),
    );
  }
}

class Logo extends CustomPainter {
  const Logo();
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 40, size.height / 40);
    c.save();
    c.translate(18, 18);
    c.rotate(-.21);
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-16, -14, 32, 23), radius(6)),
      Paint()..color = const Color(0xff8eb7ff),
    );
    c.restore();
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(2, 9, 36, 27), radius(7)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xff4b8bff), Color(0xff2053eb)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(const Rect.fromLTWH(2, 9, 36, 27)),
    );
    c.drawPath(
      Path()
        ..moveTo(13, 22)
        ..lineTo(18, 27)
        ..lineTo(27, 17),
      Paint()
        ..color = white
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(Logo oldDelegate) => false;
}

class WalletArt extends CustomPainter {
  const WalletArt();
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 260, size.height / 190);
    void rect(Rect r, double round, List<Color> colors, {double shadow = 0}) {
      final path = Path()..addRRect(RRect.fromRectAndRadius(r, radius(round)));
      if (shadow > 0) {
        c.drawShadow(path, const Color(0xaa102773), shadow, false);
      }
      c.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ).createShader(r),
      );
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0x50ffffff),
      );
    }

    void glint(double x, double y, double r) {
      final path = Path()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x + 1, y - 1, x + r, y)
        ..quadraticBezierTo(x + 1, y + 1, x, y + r)
        ..quadraticBezierTo(x - 1, y + 1, x - r, y)
        ..quadraticBezierTo(x - 1, y - 1, x, y - r);
      c.drawPath(path, Paint()..color = const Color(0xe6ffffff));
    }

    glint(35, 60, 9);
    glint(210, 29, 7);
    glint(237, 111, 11);
    c.drawOval(
      const Rect.fromLTWH(63, 155, 135, 11),
      Paint()
        ..color = const Color(0x463045bd)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    c.save();
    c.translate(130, 102);
    c.rotate(-.12);
    rect(const Rect.fromLTWH(-73, -45, 146, 98), 17, [
      const Color(0xff2755d6),
      const Color(0xff1236ac),
    ], shadow: 9);
    c.save();
    c.rotate(-.17);
    rect(const Rect.fromLTWH(-58, -69, 103, 87), 10, [
      const Color(0xff76f0e7),
      const Color(0xff31bdcf),
    ], shadow: 3);
    c.restore();
    c.save();
    c.translate(12, -19);
    c.rotate(.26);
    rect(const Rect.fromLTWH(-51, -55, 108, 95), 10, [
      white,
      const Color(0xffdce9ff),
    ], shadow: 5);
    rect(const Rect.fromLTWH(-38, -39, 38, 6), 3, [
      const Color(0xff6897f9),
      const Color(0xff5083f3),
    ]);
    for (int i = 0; i < 3; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-38, -25 + i * 9, i == 2 ? 28 : 45, 3.5),
          radius(2),
        ),
        Paint()..color = const Color(0xffbecff3),
      );
    }
    c.drawPath(
      Path()
        ..moveTo(20, -25)
        ..lineTo(16, 2)
        ..lineTo(24, -3)
        ..lineTo(28, 4)
        ..lineTo(36, -24)
        ..close(),
      Paint()..color = const Color(0xffff8940),
    );
    const gold = Offset(29, -29);
    c.drawCircle(
      gold,
      15,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xffffee97), Color(0xffffae26)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromCircle(center: gold, radius: 14)),
    );
    c.drawCircle(
      gold,
      11,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xfffff0a0),
    );
    c.drawPath(
      Path()
        ..moveTo(24, -29)
        ..lineTo(28, -25)
        ..lineTo(34, -33),
      Paint()
        ..color = white
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    c.restore();
    rect(const Rect.fromLTWH(-74, -13, 148, 73), 14, [
      const Color(0xffb2dcff),
      const Color(0xff6fa0fc),
      const Color(0xff4779f1),
    ], shadow: 6);
    rect(const Rect.fromLTWH(34, 8, 46, 29), 10, [
      const Color(0xff508aff),
      const Color(0xff2351df),
    ], shadow: 4);
    c.drawCircle(
      const Offset(48, 22.5),
      4.5,
      Paint()..color = const Color(0xffe8f4ff),
    );
    c.drawPath(
      Path()
        ..moveTo(-52, 23)
        ..lineTo(-44, 31)
        ..lineTo(-29, 15),
      Paint()
        ..color = white
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    c.restore();
  }

  @override
  bool shouldRepaint(WalletArt oldDelegate) => false;
}

class SummaryHero extends StatelessWidget {
  const SummaryHero({
    super.key,
    required this.count,
    required this.due,
    required this.open,
    required this.openDue,
  });
  final int count, due;
  final VoidCallback open, openDue;
  @override
  Widget build(BuildContext context) {
    final desktop = wide(context);
    final width = MediaQuery.sizeOf(context).width;
    final tight = width < 380;
    Widget stat(String label, int n, VoidCallback action) => InkWell(
      onTap: action,
      borderRadius: rounded(12),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 8,
          horizontal: desktop ? 12 : 4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: type(
                    desktop ? 17 : 14,
                    color: const Color(0xffebf3ff),
                  ),
                ),
                if (desktop)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: Color(0xffcee1ff),
                  ),
              ],
            ),
            gap(desktop ? 6 : 5),
            Text.rich(
              TextSpan(
                text: '$n',
                style: type(
                  desktop ? 46 : 34,
                  color: white,
                  weight: 750,
                  spacing: -1.6,
                ),
                children: [
                  TextSpan(
                    text: ' 개',
                    style: type(desktop ? 22 : 17, color: white, weight: 600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff285dee), Color(0xff397afb), Color(0xff649bff)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
        borderRadius: rounded(desktop ? 26 : 22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x17326df6),
            blurRadius: 20,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              right: desktop ? 46 : 1,
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size(
                    desktop ? 250 : math.min(155, width * .36),
                    desktop ? 183 : math.min(114, width * .263),
                  ),
                  painter: const WalletArt(),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: desktop ? 35 : 21,
                horizontal: desktop
                    ? 34
                    : tight
                    ? 13
                    : 18,
              ),
              child: FractionallySizedBox(
                widthFactor: desktop ? .62 : .66,
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      stat('보유 자격증', count, open),
                      Container(
                        height: desktop ? 60 : 46,
                        width: 1,
                        color: const Color(0x46ffffff),
                        margin: EdgeInsets.symmetric(
                          horizontal: desktop
                              ? 46
                              : tight
                              ? 13
                              : 19,
                        ),
                      ),
                      stat('만료 예정', due, openDue),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

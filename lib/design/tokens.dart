import 'package:material_ui/material_ui.dart';

/// Basma design tokens for the student app. The same palette as the three dashboards.
class B {
  B._();

  // Notebook palette: chalkboard green, ink blue, highlighter yellow, red margin, eraser pink.
  static const green = Color(0xFF2F7D63);
  static const greenLip = Color(0xFF1E2A5A);
  static const greenInk = Color(0xFFFFFFFF);
  static const greenText = Color(0xFF1D5A44);
  static const greenSoft = Color(0xFFD5F1E5);

  static const sky = Color(0xFF4C6FFF);
  static const skyLip = Color(0xFF1E2A5A);
  static const skyInk = Color(0xFFFFFFFF);
  static const skyText = Color(0xFF2A47C9);
  static const skySoft = Color(0xFFDCE6FF);

  static const yellow = Color(0xFFFFE66D);
  static const yellowLip = Color(0xFF1E2A5A);
  static const yellowText = Color(0xFF6B5200);
  static const yellowSoft = Color(0xFFFFF4C2);

  static const coral = Color(0xFFF26B5B);
  static const coralLip = Color(0xFF1E2A5A);
  static const coralText = Color(0xFFB02A1B);
  static const coralSoft = Color(0xFFFFE1DC);

  static const purple = Color(0xFFF58FA8);
  static const purpleLip = Color(0xFF1E2A5A);
  static const purpleText = Color(0xFF8A2748);
  static const purpleSoft = Color(0xFFFFE0E8);

  static const navy = Color(0xFF1E2A5A);
  static const navyDeep = Color(0xFF141C40);
  static const navyMid = Color(0xFF2B3978);
  static const ink = navy;
  static const ink2 = Color(0xFF3B4778);
  static const muted = Color(0xFF5A6592);
  static const faint = Color(0xFF8C95B8);
  static const line = Color(0xFFC9D3EA);
  static const lineSoft = Color(0xFFDCE6F5);
  static const paper = Color(0xFFFFFBF0);
  static const bg = paper;
  static const surface = Color(0xFFFFFFFF);
  static const margin = Color(0xFFF26B5B);

  static const font = 'IBM Plex Sans Arabic';

  static const r1 = 12.0;
  static const r2 = 16.0;
  static const r3 = 22.0;
  static const r4 = 28.0;

  static const gutter = 20.0;

  /// Hard offset shadow, like a sticker on a notebook page.
  static const shadow = <BoxShadow>[BoxShadow(color: navy, blurRadius: 0, offset: Offset(3, 3))];
  static const lift = <BoxShadow>[BoxShadow(color: navy, blurRadius: 0, offset: Offset(4, 5))];

  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 600);
  static const ease = Cubic(0.22, 1, 0.36, 1);

  /// Animation length that respects the system "reduce motion" setting.
  static Duration motion(BuildContext context, Duration value) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : value;
}

/// One colour family. Each content type, subject, and state picks one.
class Tone {
  const Tone(this.solid, this.lip, this.soft, this.text, this.onSolid);
  final Color solid;
  final Color lip;
  final Color soft;
  final Color text;
  final Color onSolid;

  static const green = Tone(B.green, B.greenLip, B.greenSoft, B.greenText, B.greenInk);
  static const sky = Tone(B.sky, B.skyLip, B.skySoft, B.skyText, B.skyInk);
  static const yellow = Tone(B.yellow, B.yellowLip, B.yellowSoft, B.yellowText, B.navy);
  static const coral = Tone(B.coral, B.coralLip, B.coralSoft, B.coralText, Colors.white);
  static const purple = Tone(B.purple, B.purpleLip, B.purpleSoft, B.purpleText, B.navy);
  static const navy = Tone(B.navy, B.navyDeep, Color(0xFFE3EBFF), B.navy, Colors.white);

  static const all = [green, sky, yellow, coral, purple];

  /// A stable tone for any text, so a subject or course keeps its colour everywhere.
  static Tone of(String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return all[hash % all.length];
  }
}

class T {
  T._();
  static const display = TextStyle(fontFamily: B.font, fontSize: 30, height: 1.2, fontWeight: FontWeight.w700, color: B.ink, letterSpacing: -0.2);
  static const h1 = TextStyle(fontFamily: B.font, fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, color: B.ink);
  static const h2 = TextStyle(fontFamily: B.font, fontSize: 19, height: 1.3, fontWeight: FontWeight.w700, color: B.ink);
  static const h3 = TextStyle(fontFamily: B.font, fontSize: 16, height: 1.35, fontWeight: FontWeight.w700, color: B.ink);
  static const body = TextStyle(fontFamily: B.font, fontSize: 15, height: 1.6, fontWeight: FontWeight.w400, color: B.ink2);
  static const reading = TextStyle(fontFamily: B.font, fontSize: 18, height: 1.95, fontWeight: FontWeight.w400, color: B.ink);
  static const small = TextStyle(fontFamily: B.font, fontSize: 13, height: 1.45, fontWeight: FontWeight.w500, color: B.muted);
  static const tiny = TextStyle(fontFamily: B.font, fontSize: 11.5, height: 1.3, fontWeight: FontWeight.w600, color: B.muted);
  static const label = TextStyle(fontFamily: B.font, fontSize: 14, height: 1.3, fontWeight: FontWeight.w600, color: B.ink);
  static const number = TextStyle(fontFamily: B.font, fontSize: 28, height: 1, fontWeight: FontWeight.w700, color: B.ink, fontFeatures: [FontFeature.tabularFigures()]);
}

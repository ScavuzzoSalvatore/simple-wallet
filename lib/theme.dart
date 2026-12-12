import 'package:flutter/material.dart';

class Palette {
  const Palette({
    required this.sfondo, required this.card, required this.input, required this.testo, required this.sub,
    required this.bordo, required this.barbg, required this.hero, required this.verde, required this.rosso,
    required this.sel, required this.oro, required this.ambra,
  });
  final Color sfondo, card, input, testo, sub, bordo, barbg, hero, verde, rosso, sel, oro, ambra;

  static const chiaro = Palette(
    sfondo: Color(0xFFF6F5F2), card: Color(0xFFFFFFFF), input: Color(0xFFF0EFEA), testo: Color(0xFF16161A),
    sub: Color(0xFF8B8A86), bordo: Color(0xFFE9E7E2), barbg: Color(0xFFECEBE6), hero: Color(0xFF16161A),
    verde: Color(0xFF2F7A55), rosso: Color(0xFFB4473A), sel: Color(0xFFF3ECDF), oro: Color(0xFFA8844F), ambra: Color(0xFFC08A2E),
  );
  static const scuro = Palette(
    sfondo: Color(0xFF0E0E10), card: Color(0xFF17171A), input: Color(0xFF222226), testo: Color(0xFFEEEDEA),
    sub: Color(0xFF8E8D93), bordo: Color(0xFF26262A), barbg: Color(0xFF2A2A2E), hero: Color(0xFF1D1D21),
    verde: Color(0xFF63B98C), rosso: Color(0xFFE07A6A), sel: Color(0xFF2B261D), oro: Color(0xFFC9A46B), ambra: Color(0xFFD9A441),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? scuro : chiaro;
}

const Color heroSub = Color(0xFF9C9B96);
const Color heroLinea = Color(0xFF34343A);
const String serif = 'serif';

ThemeData costruisciTema(Brightness b) {
  final p = b == Brightness.dark ? Palette.scuro : Palette.chiaro;
  final schema = b == Brightness.dark
      ? ColorScheme.dark(primary: p.testo, onPrimary: p.card, secondary: p.oro, onSecondary: p.card,
          surface: p.card, onSurface: p.testo, error: p.rosso, onError: p.card)
      : ColorScheme.light(primary: p.testo, onPrimary: p.card, secondary: p.oro, onSecondary: p.card,
          surface: p.card, onSurface: p.testo, error: p.rosso, onError: p.card);
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: schema,
    scaffoldBackgroundColor: p.sfondo,
    dividerColor: p.bordo,
    splashFactory: InkRipple.splashFactory,
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.oro, selectionHandleColor: p.oro),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.testo,
      contentTextStyle: TextStyle(color: p.card, fontSize: 14),
    ),
  );
}

TextStyle stileSerif(double size, Color colore, {FontWeight peso = FontWeight.w400}) =>
    TextStyle(fontFamily: serif, fontSize: size, color: colore, fontWeight: peso, height: 1.15);

TextStyle stileDidascalia(Color colore) =>
    TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: colore);

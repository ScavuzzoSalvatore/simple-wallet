import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'format.dart';
import 'theme.dart';

/// Accesso allo stato dell'app da qualsiasi schermata.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}

class Scheda extends StatelessWidget {
  const Scheda({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.colore, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final Color? colore;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final scuro = colore != null;
    return Material(
      color: colore ?? p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: scuro ? BorderSide.none : BorderSide(color: p.bordo),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class Didascalia extends StatelessWidget {
  const Didascalia(this.testo, {super.key, this.colore});
  final String testo;
  final Color? colore;
  @override
  Widget build(BuildContext context) => Text(testo.toUpperCase(), style: stileDidascalia(colore ?? Palette.of(context).sub));
}

class TitoloPagina extends StatelessWidget {
  const TitoloPagina({super.key, required this.didascalia, required this.titolo, this.azione});
  final String didascalia, titolo;
  final Widget? azione;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Didascalia(didascalia),
            const SizedBox(height: 4),
            Text(titolo, style: stileSerif(32, p.testo)),
          ]),
        ),
        if (azione != null) azione!,
      ]),
    );
  }
}

/// Testo con grassetto indicato da **...**.
class TestoMarcato extends StatelessWidget {
  const TestoMarcato(this.testo, {super.key, required this.stile});
  final String testo;
  final TextStyle stile;
  @override
  Widget build(BuildContext context) {
    final parti = testo.split('**');
    return Text.rich(TextSpan(children: [
      for (var i = 0; i < parti.length; i++)
        TextSpan(text: parti[i], style: i.isOdd ? stile.copyWith(fontWeight: FontWeight.w700) : stile),
    ]));
  }
}

class Pillola extends StatelessWidget {
  const Pillola({super.key, required this.testo, required this.onTap, this.primario = false, this.pericolo = false, this.icona, this.espandi = true});
  final String testo;
  final VoidCallback? onTap;
  final bool primario, pericolo, espandi;
  final IconData? icona;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final bg = primario ? p.testo : p.input;
    final fg = primario ? p.card : (pericolo ? p.rosso : p.testo);
    final etichetta = Text(testo, textAlign: TextAlign.center, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 14));
    final contenuto = Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (icona != null) ...[Icon(icona, size: 18, color: fg), const SizedBox(width: 8)],
      if (espandi) Flexible(child: etichetta) else etichetta,
    ]);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          width: espandi ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          alignment: Alignment.center,
          child: contenuto,
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.testo, this.dimensione = 40, this.sfondo, this.colore, this.onTap});
  final String testo;
  final double dimensione;
  final Color? sfondo, colore;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: dimensione,
        height: dimensione,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: sfondo ?? p.input, shape: BoxShape.circle),
        child: Text(testo, style: TextStyle(color: colore ?? p.testo, fontWeight: FontWeight.w700, fontSize: dimensione * 0.34)),
      ),
    );
  }
}

Color coloreAvatar(String nome, Palette p) {
  switch (nome) {
    case 'Oro':
      return const Color(0xFFA8844F);
    case 'Salvia':
      return const Color(0xFF6F8F7A);
    case 'Blu notte':
      return const Color(0xFF22324A);
    case 'Bordeaux':
      return const Color(0xFF6E2A35);
    case 'Grafite':
      return const Color(0xFF4A4A50);
    default:
      return p.testo;
  }
}

String inizialeMovimento(Movimento m) {
  if (m.trasferimento) return '⇄';
  if (m.rettifica) return '±';
  final c = m.categoria.trim();
  return c.isEmpty ? '·' : c[0].toUpperCase();
}

class RigaMovimento extends StatelessWidget {
  const RigaMovimento({super.key, required this.m, this.conData = false, this.selezionato = false, this.onTap, this.onLongPress, this.ultima = false});
  final Movimento m;
  final bool conData, selezionato, ultima;
  final VoidCallback? onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final sotto = m.trasferimento ? '${m.conto} → ${m.contoDest}' : '${m.categoria} · ${m.conto}';
    String importo;
    Color colore;
    if (m.entrata) {
      importo = '+${Fmt.euro(m.importo)}';
      colore = p.verde;
    } else if (m.uscita) {
      importo = '−${Fmt.euro(m.importo)}';
      colore = p.testo;
    } else if (m.rettifica) {
      importo = Fmt.euro(m.importo, segno: true);
      colore = p.oro;
    } else {
      importo = Fmt.euro(m.importo);
      colore = p.sub;
    }
    return Material(
      color: selezionato ? p.sel : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(border: ultima ? null : Border(bottom: BorderSide(color: p.bordo))),
          child: Row(children: [
            Avatar(
              testo: selezionato ? '✓' : inizialeMovimento(m),
              dimensione: 38,
              sfondo: selezionato ? p.testo : p.input,
              colore: selezionato ? p.card : p.testo,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.descrizione, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: p.testo)),
                const SizedBox(height: 2),
                Text(conData ? '$sotto · ${dataBreve(m.data)}' : sotto, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.sub)),
              ]),
            ),
            const SizedBox(width: 10),
            Text(importo, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: colore)),
          ]),
        ),
      ),
    );
  }
}

/// Riga di un prospetto (conto economico, stato patrimoniale, flussi).
/// stile: 0 voce, 1 dettaglio, 2 subtotale, 3 totale.
class RigaProspetto extends StatelessWidget {
  const RigaProspetto({super.key, required this.nome, this.sotto = '', required this.valore, this.stile = 0, this.coloreValore});
  final String nome, sotto, valore;
  final int stile;
  final Color? coloreValore;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final dettaglio = stile == 1;
    final riga = Padding(
      padding: EdgeInsets.only(left: dettaglio ? 14 : 0, top: 7, bottom: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nome, style: TextStyle(fontSize: dettaglio ? 13 : 14, color: dettaglio ? p.sub : p.testo,
                fontWeight: dettaglio ? FontWeight.w400 : FontWeight.w700)),
            if (sotto.isNotEmpty) ...[
              const SizedBox(height: 2),
              TestoMarcato(sotto, stile: TextStyle(fontSize: 11.5, color: p.sub)),
            ],
          ]),
        ),
        const SizedBox(width: 10),
        Text(valore,
            style: stile == 3
                ? stileSerif(19, coloreValore ?? p.testo, peso: FontWeight.w600)
                : TextStyle(fontSize: dettaglio ? 13 : 14, fontWeight: dettaglio ? FontWeight.w400 : FontWeight.w700,
                    color: coloreValore ?? (dettaglio ? p.sub : p.testo))),
      ]),
    );
    if (stile < 2) return riga;
    return Column(children: [
      const SizedBox(height: 4),
      Divider(height: 1, color: p.bordo),
      const SizedBox(height: 6),
      riga,
    ]);
  }
}

class Barra extends StatelessWidget {
  const Barra({super.key, required this.percentuale, required this.colore, this.altezza = 4});
  final double percentuale;
  final Color colore;
  final double altezza;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(altezza),
      child: Container(
        height: altezza,
        color: p.barbg,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: (percentuale / 100).clamp(0.0, 1.0).toDouble(), child: Container(color: colore)),
      ),
    );
  }
}

class BarraCategoria extends StatelessWidget {
  const BarraCategoria({super.key, required this.nome, required this.valore, required this.percentuale, required this.colore});
  final String nome, valore;
  final double percentuale;
  final Color colore;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(nome, style: TextStyle(fontSize: 13.5, color: p.testo))),
          Text('$valore   ${Fmt.pct(percentuale)}', style: TextStyle(fontSize: 12, color: p.sub)),
        ]),
        const SizedBox(height: 6),
        Barra(percentuale: percentuale, colore: colore),
      ]),
    );
  }
}

/// Grafico a colonne (una o due serie), disegnato a mano.
class GraficoColonne extends StatelessWidget {
  const GraficoColonne({super.key, required this.etichette, required this.serieA, this.serieB, required this.coloreA, this.coloreB, this.altezza = 140});
  final List<String> etichette;
  final List<double> serieA;
  final List<double>? serieB;
  final Color coloreA;
  final Color? coloreB;
  final double altezza;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SizedBox(
      height: altezza + 22,
      width: double.infinity,
      child: CustomPaint(
        painter: _PittoreColonne(etichette, serieA, serieB, coloreA, coloreB ?? p.sub, p.rosso, p.bordo, p.sub, altezza),
      ),
    );
  }
}

class _PittoreColonne extends CustomPainter {
  _PittoreColonne(this.etichette, this.a, this.b, this.ca, this.cb, this.cneg, this.casse, this.ctesto, this.h);
  final List<String> etichette;
  final List<double> a;
  final List<double>? b;
  final Color ca, cb, cneg, casse, ctesto;
  final double h;

  @override
  void paint(Canvas canvas, Size size) {
    final n = a.length;
    if (n == 0) return;
    var mx = 0.000001;
    for (final v in a) {
      mx = math.max(mx, v.abs());
    }
    for (final v in b ?? const <double>[]) {
      mx = math.max(mx, v.abs());
    }
    final larghezzaGruppo = size.width / n;
    final doppio = b != null && b!.isNotEmpty;
    final lb = math.min(10.0, larghezzaGruppo * (doppio ? 0.28 : 0.5));
    final base = h;
    for (var i = 0; i < n; i++) {
      final cx = larghezzaGruppo * i + larghezzaGruppo / 2;
      void barra(double v, double x, Color c) {
        final alt = math.max(2.0, v.abs() / mx * (h - 6));
        final r = RRect.fromRectAndCorners(Rect.fromLTWH(x, base - alt, lb, alt),
            topLeft: const Radius.circular(3), topRight: const Radius.circular(3));
        canvas.drawRRect(r, Paint()..color = v < 0 ? cneg : c);
      }
      if (doppio) {
        barra(a[i], cx - lb - 1.5, ca);
        barra(b![i], cx + 1.5, cb);
      } else {
        barra(a[i], cx - lb / 2, ca);
      }
      if (i < etichette.length) {
        final tp = TextPainter(
          text: TextSpan(text: etichette[i], style: TextStyle(fontSize: 9.5, color: ctesto)),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: larghezzaGruppo + 4);
        tp.paint(canvas, Offset(cx - tp.width / 2, base + 6));
      }
    }
    canvas.drawLine(Offset(0, base + 0.5), Offset(size.width, base + 0.5), Paint()..color = casse..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _PittoreColonne old) => true;
}

class RigaIndice extends StatelessWidget {
  const RigaIndice({super.key, required this.titolo, required this.valore, required this.stato, required this.spiegazione});
  final String titolo, valore, stato, spiegazione;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final colore = stato == 'ok' ? p.verde : (stato == 'att' ? p.ambra : (stato == 'crit' ? p.rosso : p.sub));
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.bordo))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 5, right: 10), child: Icon(Icons.circle, size: 9, color: colore)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titolo, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: p.testo)),
            const SizedBox(height: 3),
            Text(spiegazione, style: TextStyle(fontSize: 12, color: p.sub, height: 1.3)),
          ]),
        ),
        const SizedBox(width: 10),
        Text(valore, style: stileSerif(17, p.testo)),
      ]),
    );
  }
}

/// Riga di impostazione con etichetta e valore che apre un selettore.
class RigaScelta extends StatelessWidget {
  const RigaScelta({super.key, required this.etichetta, required this.valore, required this.onTap});
  final String etichetta, valore;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Expanded(child: Text(etichetta, style: TextStyle(fontSize: 14.5, color: p.testo))),
          Text(valore, style: TextStyle(fontSize: 14, color: p.oro, fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, size: 20, color: p.sub),
        ]),
      ),
    );
  }
}

/// Selettore elegante a lista (bottom sheet).
Future<String?> scegli(BuildContext context, {required String titolo, required List<String> opzioni, String? attuale}) {
  final p = Palette.of(context);
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: p.card,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          Container(width: 36, height: 4, decoration: BoxDecoration(color: p.bordo, borderRadius: BorderRadius.circular(2))),
          Padding(padding: const EdgeInsets.all(18), child: Text(titolo, style: stileSerif(20, p.testo))),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final o in opzioni)
                ListTile(
                  title: Text(o, style: TextStyle(color: p.testo, fontWeight: o == attuale ? FontWeight.w700 : FontWeight.w400)),
                  trailing: o == attuale ? Icon(Icons.check, color: p.oro) : null,
                  onTap: () => Navigator.pop(ctx, o),
                ),
            ]),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    ),
  );
}

Future<bool> conferma(BuildContext context, {required String titolo, required String messaggio, String ok = 'Conferma', bool pericolo = true}) async {
  final p = Palette.of(context);
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.card,
      title: Text(titolo, style: stileSerif(21, p.testo)),
      content: Text(messaggio, style: TextStyle(color: p.testo, height: 1.35)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annulla', style: TextStyle(color: p.sub))),
        TextButton(onPressed: () => Navigator.pop(ctx, true),
            child: Text(ok, style: TextStyle(color: pericolo ? p.rosso : p.testo, fontWeight: FontWeight.w700))),
      ],
    ),
  );
  return r ?? false;
}

void avviso(BuildContext context, String testo) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(testo), duration: const Duration(seconds: 3)));
}

/// Barra di schede con sottolineatura dorata.
class Schede extends StatelessWidget {
  const Schede({super.key, required this.voci, required this.attiva, required this.onCambia});
  final List<String> voci;
  final String attiva;
  final ValueChanged<String> onCambia;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.bordo))),
      child: Row(children: [
        for (final v in voci)
          Expanded(
            child: InkWell(
              onTap: () => onCambia(v),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(v, style: TextStyle(fontSize: 13, color: v == attiva ? p.testo : p.sub,
                        fontWeight: v == attiva ? FontWeight.w700 : FontWeight.w500)),
                  ),
                ),
                Container(height: 2, width: 28, color: v == attiva ? p.oro : Colors.transparent),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Controllo segmentato (es. Mese / Trimestre / Anno).
class Segmenti extends StatelessWidget {
  const Segmenti({super.key, required this.voci, required this.attiva, required this.onCambia});
  final List<String> voci;
  final String attiva;
  final ValueChanged<String> onCambia;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.input, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (final v in voci)
          Expanded(
            child: GestureDetector(
              onTap: () => onCambia(v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(color: v == attiva ? p.testo : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(v, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: v == attiva ? p.card : p.sub)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class CampoTesto extends StatelessWidget {
  const CampoTesto({super.key, required this.controller, this.suggerimento = '', this.tastiera, this.righe = 1, this.grande = false, this.onChanged});
  final TextEditingController controller;
  final String suggerimento;
  final TextInputType? tastiera;
  final int righe;
  final bool grande;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return TextField(
      controller: controller,
      keyboardType: tastiera,
      maxLines: righe,
      minLines: 1,
      onChanged: onChanged,
      style: grande ? stileSerif(26, p.testo) : TextStyle(fontSize: 15, color: p.testo),
      decoration: InputDecoration(
        hintText: suggerimento,
        hintStyle: TextStyle(color: p.sub),
        filled: true,
        fillColor: p.input,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}

/// Riquadro che apre un selettore (usato nei moduli).
class CampoScelta extends StatelessWidget {
  const CampoScelta({super.key, required this.valore, required this.onTap, this.icona = Icons.expand_more});
  final String valore;
  final VoidCallback onTap;
  final IconData icona;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Material(
      color: p.input,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Expanded(child: Text(valore, style: TextStyle(fontSize: 15, color: p.testo))),
            Icon(icona, color: p.sub, size: 20),
          ]),
        ),
      ),
    );
  }
}

Widget etichettaCampo(BuildContext context, String t) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Didascalia(t),
    );

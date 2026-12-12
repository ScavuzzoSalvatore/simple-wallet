import 'package:flutter/material.dart';

import '../engine.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'movement_editor.dart';
import 'profile_screen.dart';

class SchermataHome extends StatelessWidget {
  const SchermataHome({super.key, required this.onAnalisi, required this.onMovimenti});
  final VoidCallback onAnalisi, onMovimenti;

  String _salutoAutomatico(DateTime ora) {
    final h = ora.hour;
    if (h < 5) return 'Buonanotte';
    if (h < 13) return 'Buongiorno';
    if (h < 18) return 'Buon pomeriggio';
    return 'Buonasera';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    final oggi = DateTime.now();
    final g = calcola(s, DateTime(oggi.year, oggi.month, 1), ultimoGiorno(oggi.year, oggi.month));
    final saluto = s.saluto.trim().isEmpty ? _salutoAutomatico(oggi) : s.saluto.trim();
    final nome = s.nome.trim();
    final recenti = s.movimenti.reversed.take(5).toList();
    final mese = meseBreve(oggi).toUpperCase();

    String insight;
    if (g.ent > 0) {
      insight = 'Tasso di risparmio **${Fmt.pct(percentuale(g.risparmio, g.ent))}**   ·   risparmio **${Fmt.euro(g.risparmio)}**';
      if (s.budget > 0) insight += '\nBudget del mese utilizzato al ${Fmt.pct(percentuale(g.spese, s.budget))}';
    } else if (g.spese > 0) {
      insight = 'Spese del mese **${Fmt.euro(g.spese)}**\nRegistra le entrate per vedere il tasso di risparmio.';
    } else {
      insight = 'Nessun movimento questo mese.';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Didascalia(giornoEsteso(oggi)),
              const SizedBox(height: 4),
              Text(nome.isEmpty ? saluto : '$saluto, $nome', style: stileSerif(26, p.testo)),
            ]),
          ),
          Avatar(
            testo: s.iniziali,
            dimensione: 44,
            sfondo: coloreAvatar(s.coloreAvatar, p),
            colore: s.coloreAvatar == 'Inchiostro' ? p.card : Colors.white,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SchermataProfilo())),
          ),
        ]),
        const SizedBox(height: 20),
        Scheda(
          colore: p.hero,
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Didascalia('Disponibilità liquide', colore: p.oro)),
              GestureDetector(
                onTap: () => s.aggiornaImpostazioni(privacy: !s.privacy),
                child: Icon(s.privacy ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: heroSub),
              ),
            ]),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => s.aggiornaImpostazioni(privacy: !s.privacy),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(Fmt.euro(g.eLiq), style: stileSerif(40, Colors.white)),
              ),
            ),
            const SizedBox(height: 18),
            Container(height: 1, color: heroLinea),
            const SizedBox(height: 14),
            Row(children: [
              _numeroHero('Entrate · $mese', Fmt.euro(g.ent)),
              _numeroHero('Uscite · $mese', Fmt.euro(g.spese)),
              _numeroHero('Patrimonio', Fmt.euro(g.pnFin)),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Pillola(testo: '+  Entrata', onTap: () => apriEditorMovimento(context, tipo: 'Entrata'))),
          const SizedBox(width: 8),
          Expanded(child: Pillola(testo: '−  Uscita', onTap: () => apriEditorMovimento(context, tipo: 'Uscita'))),
          const SizedBox(width: 8),
          Expanded(child: Pillola(testo: '⇄  Sposta', onTap: () => apriEditorMovimento(context, tipo: 'Trasferimento'))),
        ]),
        const SizedBox(height: 14),
        Scheda(
          onTap: onAnalisi,
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Didascalia('Analisi · ${mesi[oggi.month - 1]}', colore: p.oro),
                const SizedBox(height: 6),
                TestoMarcato(insight, stile: TextStyle(fontSize: 14, color: p.testo, height: 1.35)),
              ]),
            ),
            Icon(Icons.chevron_right, color: p.sub),
          ]),
        ),
        const SizedBox(height: 26),
        Row(children: [
          const Expanded(child: Didascalia('Movimenti recenti')),
          GestureDetector(
            onTap: onMovimenti,
            child: Text('Vedi tutti', style: TextStyle(color: p.oro, fontWeight: FontWeight.w700, fontSize: 12.5)),
          ),
        ]),
        const SizedBox(height: 10),
        if (recenti.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text('Ancora nessun movimento.\nInizia da "+ Entrata" o "− Uscita".',
                textAlign: TextAlign.center, style: TextStyle(color: p.sub, height: 1.4)),
          )
        else
          Scheda(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (var i = 0; i < recenti.length; i++)
                RigaMovimento(
                  m: recenti[i],
                  conData: true,
                  ultima: i == recenti.length - 1,
                  onTap: () => apriEditorMovimento(context, movimento: recenti[i].copia()),
                ),
            ]),
          ),
      ],
    );
  }

  Widget _numeroHero(String titolo, String valore) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titolo.toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 1, color: heroSub)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(valore, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
          ),
        ]),
      );
}

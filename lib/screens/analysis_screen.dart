import 'package:flutter/material.dart';

import '../app_state.dart';
import '../engine.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';

const _sezioni = ['Sintesi', 'Economico', 'Patrimonio', 'Flussi', 'Indici'];

class SchermataAnalisi extends StatefulWidget {
  const SchermataAnalisi({super.key});
  @override
  State<SchermataAnalisi> createState() => _SchermataAnalisiState();
}

class _SchermataAnalisiState extends State<SchermataAnalisi> {
  String gran = 'Mese';
  String sezione = 'Sintesi';
  DateTime ancora = DateTime.now();

  void sposta(int verso) {
    final passo = passoMesi(gran) * verso;
    setState(() => ancora = DateTime(ancora.year, ancora.month + passo, 1));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    final oggi = DateTime.now();
    final per = calcolaPeriodo(gran, ancora, oggi);
    final prev = calcola(s, per.prevDa, per.prevA);
    final cur = calcola(s, per.da, per.a);
    final serie = serie12(s, per.fineMese);
    final dati = _Dati(s, per, cur, prev, serie, gran, oggi);

    List<Widget> contenuto;
    switch (sezione) {
      case 'Economico':
        contenuto = _economico(context, p, dati);
        break;
      case 'Patrimonio':
        contenuto = _patrimonio(context, p, dati);
        break;
      case 'Flussi':
        contenuto = _flussi(context, p, dati);
        break;
      case 'Indici':
        contenuto = _indici(context, p, dati);
        break;
      default:
        contenuto = _sintesi(context, p, dati);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        const TitoloPagina(didascalia: 'Analisi finanziaria', titolo: 'Analisi'),
        Segmenti(voci: granularita, attiva: gran, onCambia: (v) => setState(() => gran = v)),
        const SizedBox(height: 6),
        Row(children: [
          IconButton(onPressed: () => sposta(-1), icon: Icon(Icons.chevron_left, color: p.oro, size: 28)),
          Expanded(child: Text(per.etichetta, textAlign: TextAlign.center, style: stileSerif(19, p.testo))),
          IconButton(onPressed: () => sposta(1), icon: Icon(Icons.chevron_right, color: p.oro, size: 28)),
        ]),
        Schede(voci: _sezioni, attiva: sezione, onCambia: (v) => setState(() => sezione = v)),
        const SizedBox(height: 16),
        ...contenuto,
      ],
    );
  }

  // ------------------------------------------------------------------ helper
  Widget _scheda(Palette p, String titolo, List<Widget> figli, {String? nota}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Scheda(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Didascalia(titolo),
            const SizedBox(height: 10),
            ...figli,
            if (nota != null) ...[
              const SizedBox(height: 10),
              TestoMarcato(nota, stile: TextStyle(fontSize: 11.5, color: p.sub, height: 1.4)),
            ],
          ]),
        ),
      );

  String _delta(double ora, double prima, {bool buono = true}) {
    final v = variazione(ora, prima);
    if (v == null) return '';
    final freccia = v >= 0 ? '▲' : '▼';
    return '$freccia ${Fmt.pct(v.abs())} vs periodo prec.';
  }

  String _quota(double x, double base) => base > 0 ? '${Fmt.pct(percentuale(x, base))} delle entrate' : '';

  String _unisci(List<String> parti) => parti.where((x) => x.isNotEmpty).join('  ·  ');

  List<Widget> _dettagli(Map<String, double> valori, double base, {Map<String, String>? classi, String? classe, double segno = 1}) {
    final voci = valori.entries.where((e) => classe == null || classi?[e.key] == classe).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (final e in voci) RigaProspetto(nome: e.key, sotto: _quota(e.value, base), valore: Fmt.euro(segno * e.value), stile: 1),
    ];
  }

  // ------------------------------------------------------------------ sintesi
  List<Widget> _sintesi(BuildContext context, Palette p, _Dati d) {
    final c = d.cur;
    final frasi = commento(s: d.s, cur: c, prev: d.prev, serie: d.serie, per: d.per, gran: d.gran, oggi: d.oggi);
    final delta = _delta(c.risparmio, d.prev.risparmio);
    final speseOrdinate = c.speseCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = speseOrdinate.take(6).toList();
    final resto = speseOrdinate.skip(6).fold<double>(0, (x, e) => x + e.value);
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Scheda(
          colore: p.hero,
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Didascalia('Risparmio del periodo', colore: p.oro),
            const SizedBox(height: 8),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(Fmt.euro(c.risparmio), style: stileSerif(36, Colors.white))),
            const SizedBox(height: 8),
            Text(
              _unisci(['Tasso di risparmio ${c.ent > 0 ? Fmt.pct(percentuale(c.risparmio, c.ent)) : '—'}', delta]),
              style: const TextStyle(fontSize: 12, color: heroSub),
            ),
            const SizedBox(height: 16),
            Container(height: 1, color: heroLinea),
            const SizedBox(height: 12),
            Row(children: [
              _numeroHero('Entrate', Fmt.euro(c.ent)),
              _numeroHero('Spese', Fmt.euro(c.spese)),
              _numeroHero('Investito', Fmt.euro(c.investimentoNetto)),
            ]),
          ]),
        ),
      ),
      _scheda(p, 'Lettura dei numeri', [
        for (var i = 0; i < frasi.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == frasi.length - 1 ? 0 : 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('—  ', style: TextStyle(color: p.oro, fontWeight: FontWeight.w700)),
              Expanded(child: TestoMarcato(frasi[i], stile: TextStyle(fontSize: 14, color: p.testo, height: 1.4))),
            ]),
          ),
      ]),
      _scheda(p, 'Entrate e spese · 12 mesi', [
        Row(children: [
          Icon(Icons.square, size: 10, color: p.oro),
          Text('  entrate      ', style: TextStyle(fontSize: 11.5, color: p.sub)),
          Icon(Icons.square, size: 10, color: p.testo),
          Text('  spese', style: TextStyle(fontSize: 11.5, color: p.sub)),
        ]),
        const SizedBox(height: 12),
        GraficoColonne(etichette: d.serie.etichette, serieA: d.serie.entrate, serieB: d.serie.spese, coloreA: p.oro, coloreB: p.testo),
      ]),
      _scheda(p, 'Dove vanno i soldi', [
        if (c.spese <= 0) Text('Nessuna spesa nel periodo.', style: TextStyle(color: p.sub)),
        for (var i = 0; i < top.length; i++)
          BarraCategoria(nome: top[i].key, valore: Fmt.euro(top[i].value), percentuale: percentuale(top[i].value, c.spese),
              colore: i == 0 ? p.oro : p.testo),
        if (resto > 0)
          BarraCategoria(nome: 'Altre ${speseOrdinate.length - 6} categorie', valore: Fmt.euro(resto),
              percentuale: percentuale(resto, c.spese), colore: p.sub),
      ]),
    ];
  }

  Widget _numeroHero(String titolo, String valore) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titolo.toUpperCase(), style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 1, color: heroSub)),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(valore, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5))),
        ]),
      );

  // ------------------------------------------------------------------ conto economico
  List<Widget> _economico(BuildContext context, Palette p, _Dati d) {
    final c = d.cur, v = d.prev;
    final tasso = c.ent > 0 ? Fmt.pct(percentuale(c.risparmio, c.ent)) : '—';
    final bisogni = percentuale(c.fisse + c.variabili, c.ent);
    final desideri = percentuale(c.discrezionali, c.ent);
    final risparmio = percentuale(c.risparmio, c.ent);
    final b = bisogni.clamp(0.0, 100.0).toDouble();
    final dd = desideri.clamp(0.0, 100.0 - b).toDouble();
    final r = risparmio.clamp(0.0, 100.0 - b - dd).toDouble();
    final entrateOrdinate = c.entrateCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return [
      _scheda(p, 'Conto economico riclassificato', [
        Text('${d.per.etichetta}   ·   variazioni rispetto al periodo precedente', style: TextStyle(fontSize: 12, color: p.sub)),
        const SizedBox(height: 8),
        RigaProspetto(nome: 'Entrate', sotto: _delta(c.ent, v.ent), valore: Fmt.euro(c.ent)),
        ..._dettagli(c.entrateCat, c.ent),
        RigaProspetto(nome: 'Spese fisse', sotto: _unisci([_quota(c.fisse, c.ent), _delta(c.fisse, v.fisse)]), valore: Fmt.euro(-c.fisse)),
        ..._dettagli(c.speseCat, c.ent, classi: c.classeCat, classe: 'Fissa', segno: -1),
        RigaProspetto(nome: 'Margine dopo i costi fissi', sotto: _unisci([_quota(c.margineFissi, c.ent), _delta(c.margineFissi, v.margineFissi)]),
            valore: Fmt.euro(c.margineFissi), stile: 2),
        RigaProspetto(nome: 'Spese variabili essenziali', sotto: _unisci([_quota(c.variabili, c.ent), _delta(c.variabili, v.variabili)]),
            valore: Fmt.euro(-c.variabili)),
        ..._dettagli(c.speseCat, c.ent, classi: c.classeCat, classe: 'Variabile', segno: -1),
        RigaProspetto(nome: 'Margine dopo le spese essenziali',
            sotto: _unisci([_quota(c.margineEssenziali, c.ent), _delta(c.margineEssenziali, v.margineEssenziali)]),
            valore: Fmt.euro(c.margineEssenziali), stile: 2),
        RigaProspetto(nome: 'Spese discrezionali', sotto: _unisci([_quota(c.discrezionali, c.ent), _delta(c.discrezionali, v.discrezionali)]),
            valore: Fmt.euro(-c.discrezionali)),
        ..._dettagli(c.speseCat, c.ent, classi: c.classeCat, classe: 'Discrezionale', segno: -1),
        RigaProspetto(nome: 'Risparmio del periodo', sotto: _unisci(['Tasso di risparmio $tasso', _delta(c.risparmio, v.risparmio)]),
            valore: Fmt.euro(c.risparmio), stile: 3, coloreValore: c.risparmio >= 0 ? p.verde : p.rosso),
        RigaProspetto(nome: 'Rivalutazioni e svalutazioni', sotto: 'variazioni di valore di investimenti e beni', valore: Fmt.euro(c.rett, segno: true)),
        RigaProspetto(nome: 'Variazione del patrimonio netto', sotto: _delta(c.variazionePn, v.variazionePn),
            valore: Fmt.euro(c.variazionePn, segno: true), stile: 3),
      ], nota: 'Il conto economico personale misura la ricchezza prodotta nel periodo: il **risparmio** è il tuo “utile”. '
          'Le spese sono riclassificate per grado di rigidità (fisse → variabili essenziali → discrezionali): i margini intermedi '
          'mostrano quanto reddito resta libero a ogni livello. I trasferimenti tra conti non sono costi.'),
      _scheda(p, 'Regola 50 / 30 / 20', [
        if (c.ent <= 0)
          Text('Servono entrate nel periodo per applicare la regola.', style: TextStyle(color: p.sub))
        else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(children: [
                if (b > 0) Expanded(flex: (b * 10).round().clamp(1, 1000).toInt(), child: Container(color: p.testo)),
                if (dd > 0) Expanded(flex: (dd * 10).round().clamp(1, 1000).toInt(), child: Container(color: p.sub)),
                if (r > 0) Expanded(flex: (r * 10).round().clamp(1, 1000).toInt(), child: Container(color: p.oro)),
                if (b + dd + r < 100) Expanded(flex: ((100 - b - dd - r) * 10).round().clamp(1, 1000).toInt(), child: Container(color: p.barbg)),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          RigaProspetto(nome: 'Bisogni', sotto: 'spese fisse e variabili essenziali · obiettivo ≤ 50%', valore: Fmt.pct(bisogni),
              coloreValore: bisogni <= 50 ? p.verde : p.rosso),
          RigaProspetto(nome: 'Desideri', sotto: 'spese discrezionali · obiettivo ≤ 30%', valore: Fmt.pct(desideri),
              coloreValore: desideri <= 30 ? p.verde : p.rosso),
          RigaProspetto(nome: 'Risparmio', sotto: 'obiettivo ≥ 20%', valore: Fmt.pct(risparmio), coloreValore: risparmio >= 20 ? p.verde : p.rosso),
        ],
      ], nota: 'Riferimento classico di allocazione del reddito: al massimo il 50% ai bisogni, il 30% ai desideri, almeno il 20% '
          'a risparmio e investimento.'),
      _scheda(p, 'Composizione delle entrate', [
        if (c.ent <= 0) Text('Nessuna entrata nel periodo.', style: TextStyle(color: p.sub)),
        for (var i = 0; i < entrateOrdinate.length; i++)
          BarraCategoria(nome: entrateOrdinate[i].key, valore: Fmt.euro(entrateOrdinate[i].value),
              percentuale: percentuale(entrateOrdinate[i].value, c.ent), colore: i == 0 ? p.oro : p.testo),
      ]),
    ];
  }

  // ------------------------------------------------------------------ stato patrimoniale
  List<Widget> _patrimonio(BuildContext context, Palette p, _Dati d) {
    final c = d.cur;
    final att = c.attivo;
    List<Widget> contiDi(String classe, double segno) => [
          for (final k in d.s.conti.where((x) => x.classe == classe))
            if ((c.saldiFin[k.nome] ?? 0).abs() > 0.004)
              RigaProspetto(nome: k.nome, valore: Fmt.euro(segno * (c.saldiFin[k.nome] ?? 0)), stile: 1),
        ];
    String dellAttivo(double x) => att > 0 ? '${Fmt.pct(percentuale(x, att))} dell\'attivo' : '';
    final contributoTot = c.risparmio.abs() + c.rett.abs();
    final s = d.serie;
    return [
      _scheda(p, 'Stato patrimoniale', [
        Text('Situazione a fine periodo  ·  ${d.per.etichetta}', style: TextStyle(fontSize: 12, color: p.sub)),
        const SizedBox(height: 8),
        RigaProspetto(nome: 'Attivo', sotto: 'ciò che possiedi', valore: Fmt.euro(att)),
        RigaProspetto(nome: 'Liquidità', sotto: dellAttivo(c.eLiq), valore: Fmt.euro(c.eLiq), stile: 2),
        ...contiDi('Liquidità', 1),
        RigaProspetto(nome: 'Investimenti', sotto: dellAttivo(c.eInv), valore: Fmt.euro(c.eInv), stile: 2),
        ...contiDi('Investimenti', 1),
        RigaProspetto(nome: 'Beni', sotto: dellAttivo(c.eBeni), valore: Fmt.euro(c.eBeni), stile: 2),
        ...contiDi('Beni', 1),
        const SizedBox(height: 10),
        RigaProspetto(nome: 'Passivo', sotto: 'ciò che devi', valore: Fmt.euro(c.passivo), stile: 2),
        ...contiDi('Debiti', -1),
        RigaProspetto(nome: 'Patrimonio netto', sotto: _unisci(['attivo − passivo', _delta(c.pnFin, d.prev.pnFin)]),
            valore: Fmt.euro(c.pnFin), stile: 3),
      ], nota: 'Una fotografia a fine periodo: ciò che possiedi (**attivo**), ciò che devi (**passivo**) e la differenza, il '
          '**patrimonio netto**, che è la misura più fedele della tua ricchezza.'),
      _scheda(p, 'Composizione dell\'attivo', [
        if (att <= 0)
          Text('Nessuna attività registrata. Aggiungi i tuoi conti nella scheda Patrimonio.', style: TextStyle(color: p.sub))
        else ...[
          BarraCategoria(nome: 'Liquidità', valore: Fmt.euro(c.eLiq), percentuale: percentuale(c.eLiq, att), colore: p.oro),
          BarraCategoria(nome: 'Investimenti', valore: Fmt.euro(c.eInv), percentuale: percentuale(c.eInv, att), colore: p.testo),
          BarraCategoria(nome: 'Beni', valore: Fmt.euro(c.eBeni), percentuale: percentuale(c.eBeni, att), colore: p.sub),
          RigaProspetto(nome: 'Indice di indebitamento', sotto: 'debiti ÷ attivo', valore: Fmt.pct(percentuale(c.passivo, att))),
          RigaProspetto(nome: 'Leva finanziaria', sotto: 'debiti ÷ patrimonio netto',
              valore: c.pnFin > 0 ? Fmt.volte(c.passivo / c.pnFin) : 'n.s.'),
        ],
      ]),
      _scheda(p, 'Variazione del patrimonio netto', [
        RigaProspetto(nome: 'Patrimonio netto iniziale', valore: Fmt.euro(c.pnIni)),
        RigaProspetto(nome: '+ Risparmio del periodo', sotto: 'gestione corrente', valore: Fmt.euro(c.risparmio, segno: true), stile: 1),
        RigaProspetto(nome: '± Variazioni di valore', sotto: 'rivalutazioni e svalutazioni', valore: Fmt.euro(c.rett, segno: true), stile: 1),
        RigaProspetto(nome: 'Patrimonio netto finale', valore: Fmt.euro(c.pnFin), stile: 3),
        if (contributoTot > 0.5)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TestoMarcato(
              'Contributo del risparmio **${Fmt.pct(percentuale(c.risparmio.abs(), contributoTot))}**   ·   del mercato **${Fmt.pct(percentuale(c.rett.abs(), contributoTot))}**',
              stile: TextStyle(fontSize: 12, color: p.sub),
            ),
          ),
      ], nota: 'Il patrimonio cresce per due vie: il **risparmio** (gestione corrente) e la **variazione di valore** di investimenti '
          'e beni. Separarle dice se stai diventando più ricco per merito tuo o del mercato.'),
      _scheda(p, 'Patrimonio netto · 12 mesi', [
        GraficoColonne(etichette: s.etichette, serieA: s.patrimonio, coloreA: p.oro),
        const SizedBox(height: 10),
        TestoMarcato(
          _unisci(['Da **${Fmt.euro(s.patrimonio.first)}** a **${Fmt.euro(s.patrimonio.last)}**', _delta(s.patrimonio.last, s.patrimonio.first)]),
          stile: TextStyle(fontSize: 12, color: p.sub),
        ),
      ]),
    ];
  }

  // ------------------------------------------------------------------ flussi
  List<Widget> _flussi(BuildContext context, Palette p, _Dati d) {
    final c = d.cur;
    return [
      _scheda(p, 'Rendiconto finanziario', [
        RigaProspetto(nome: 'Liquidità a inizio periodo', valore: Fmt.euro(c.iLiq)),
        RigaProspetto(nome: 'Gestione corrente', sotto: 'entrate incassate − spese pagate', valore: Fmt.euro(c.fOp, segno: true),
            stile: 1, coloreValore: c.fOp >= 0 ? p.verde : p.rosso),
        RigaProspetto(nome: 'Gestione degli investimenti', sotto: 'acquisti (−) e vendite (+) di investimenti e beni',
            valore: Fmt.euro(c.fInv, segno: true), stile: 1, coloreValore: p.testo),
        RigaProspetto(nome: 'Gestione del debito', sotto: 'nuovi finanziamenti (+) e rimborsi (−)', valore: Fmt.euro(c.fFin, segno: true),
            stile: 1, coloreValore: p.testo),
        if (c.fAlt.abs() > 0.004)
          RigaProspetto(nome: 'Rettifiche di liquidità', sotto: 'differenze di cassa', valore: Fmt.euro(c.fAlt, segno: true), stile: 1, coloreValore: p.testo),
        RigaProspetto(nome: 'Liquidità a fine periodo', sotto: 'variazione ${Fmt.euro(c.eLiq - c.iLiq, segno: true)}', valore: Fmt.euro(c.eLiq), stile: 3),
      ], nota: 'Spiega perché la liquidità è cambiata. Si può risparmiare e avere meno liquidità se nello stesso periodo si è investito '
          'o rimborsato debito: la ricchezza non è sparita, ha solo cambiato forma.'),
      _scheda(p, 'Investimenti e debiti', [
        RigaProspetto(nome: 'Investito', sotto: 'dalla liquidità verso investimenti e beni', valore: Fmt.euro(c.investito), stile: 1, coloreValore: p.testo),
        RigaProspetto(nome: 'Disinvestito', sotto: 'vendite riportate in liquidità', valore: Fmt.euro(c.disinvestito), stile: 1, coloreValore: p.testo),
        RigaProspetto(nome: 'Investimento netto',
            sotto: 'tasso di investimento ${c.ent > 0 ? Fmt.pct(percentuale(c.investimentoNetto, c.ent)) : '—'} delle entrate',
            valore: Fmt.euro(c.investimentoNetto, segno: true), stile: 2),
        const SizedBox(height: 10),
        RigaProspetto(nome: 'Rimborsi di debito', sotto: 'quote capitale pagate', valore: Fmt.euro(c.rimborsi), stile: 1, coloreValore: p.testo),
        RigaProspetto(nome: 'Nuovi finanziamenti', sotto: 'prestiti ricevuti in liquidità', valore: Fmt.euro(c.nuoviDebiti), stile: 1, coloreValore: p.testo),
        RigaProspetto(nome: 'Spese pagate a debito', sotto: 'es. carta di credito: non ancora uscite di cassa', valore: Fmt.euro(c.speseADebito),
            stile: 1, coloreValore: p.testo),
        RigaProspetto(nome: 'Debito residuo a fine periodo', sotto: 'variazione ${Fmt.euro(-(c.eDeb - c.iDeb), segno: true)}',
            valore: Fmt.euro(c.passivo), stile: 3),
      ]),
    ];
  }

  // ------------------------------------------------------------------ indici
  List<Widget> _indici(BuildContext context, Palette p, _Dati d) {
    final l = indici(s: d.s, cur: d.cur, prev: d.prev, serie: d.serie, per: d.per, gran: d.gran);
    Widget leg(Color c, String t) => Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.circle, size: 8, color: c),
            Text('  $t', style: TextStyle(fontSize: 11.5, color: p.sub)),
          ]),
        );
    return [
      _scheda(p, 'Indicatori di salute finanziaria', [
        for (final i in l) RigaIndice(titolo: i.titolo, valore: i.valore, stato: i.stato, spiegazione: i.spiegazione),
        const SizedBox(height: 12),
        Wrap(runSpacing: 6, children: [leg(p.verde, 'buono'), leg(p.ambra, 'da monitorare'), leg(p.rosso, 'critico'), leg(p.sub, 'informativo')]),
      ]),
    ];
  }
}

class _Dati {
  _Dati(this.s, this.per, this.cur, this.prev, this.serie, this.gran, this.oggi);
  final AppState s;
  final Periodo per;
  final Aggregato cur, prev;
  final Serie serie;
  final String gran;
  final DateTime oggi;
}

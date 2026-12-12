import 'package:flutter/material.dart';

import '../app_state.dart';
import '../engine.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'movement_editor.dart';

const _titoliClasse = {'Liquidità': 'Liquidità', 'Investimenti': 'Investimenti', 'Beni': 'Beni e immobili', 'Debiti': 'Debiti'};

class SchermataPatrimonio extends StatelessWidget {
  const SchermataPatrimonio({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    final g = calcolaTutto(s);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        const TitoloPagina(didascalia: 'Patrimonio', titolo: 'I tuoi conti'),
        Scheda(
          colore: p.hero,
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Didascalia('Patrimonio netto', colore: p.oro),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(Fmt.euro(g.pnFin), style: stileSerif(36, Colors.white)),
            ),
            const SizedBox(height: 10),
            Text('Attività ${Fmt.euro(g.attivo)}   ·   Passività ${Fmt.euro(g.passivo)}',
                style: const TextStyle(fontSize: 12, color: heroSub)),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Pillola(testo: '+  Nuovo conto', onTap: () => apriEditorConto(context))),
          const SizedBox(width: 8),
          Expanded(child: Pillola(testo: '⇄  Trasferimento', onTap: () => apriEditorMovimento(context, tipo: 'Trasferimento'))),
        ]),
        const SizedBox(height: 14),
        for (final classe in classiConto) ...[
          _sezione(context, s, p, classe, g),
          const SizedBox(height: 12),
        ],
        Text(
          'Investimenti e beni non sono spese: quando compri un ETF o un\'auto registra un trasferimento dalla liquidità al conto '
          'corrispondente, poi aggiornane il valore di mercato toccando il conto. Per un mutuo, la quota capitale della rata è un '
          'trasferimento verso il conto di debito; solo gli interessi sono una spesa.',
          style: TextStyle(fontSize: 12, color: p.sub, height: 1.4),
        ),
      ],
    );
  }

  Widget _sezione(BuildContext context, AppState s, Palette p, String classe, Aggregato g) {
    final conti = s.conti.where((c) => c.classe == classe).toList();
    final debito = classe == 'Debiti';
    var totale = 0.0;
    for (final c in conti) {
      totale += g.saldiFin[c.nome] ?? 0;
    }
    return Scheda(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Didascalia(_titoliClasse[classe]!)),
          Text(Fmt.euro(debito ? -totale : totale), style: TextStyle(fontWeight: FontWeight.w700, color: p.testo)),
        ]),
        const SizedBox(height: 6),
        if (conti.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('Nessun conto', style: TextStyle(fontSize: 12.5, color: p.sub))),
        for (var i = 0; i < conti.length; i++)
          InkWell(
            onTap: () => apriEditorConto(context, conto: conti[i]),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: i == conti.length - 1 ? null : Border(bottom: BorderSide(color: p.bordo))),
              child: Row(children: [
                Avatar(testo: conti[i].nome.isEmpty ? '·' : conti[i].nome[0].toUpperCase(), dimensione: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(conti[i].nome, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: p.testo)),
                    const SizedBox(height: 2),
                    Text(debito ? 'Debito residuo' : 'Saldo iniziale ${Fmt.euro(conti[i].iniziale)}',
                        style: TextStyle(fontSize: 12, color: p.sub)),
                  ]),
                ),
                Text(
                  Fmt.euro(debito ? -(g.saldiFin[conti[i].nome] ?? 0) : (g.saldiFin[conti[i].nome] ?? 0)),
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: debito ? p.rosso : p.testo),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}

Future<void> apriEditorConto(BuildContext context, {Conto? conto}) {
  final p = Palette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => EditorConto(conto: conto),
  );
}

class EditorConto extends StatefulWidget {
  const EditorConto({super.key, this.conto});
  final Conto? conto;
  @override
  State<EditorConto> createState() => _EditorContoState();
}

class _EditorContoState extends State<EditorConto> {
  final nome = TextEditingController();
  final iniziale = TextEditingController();
  final valore = TextEditingController();
  String classe = 'Liquidità';
  String valoreMostrato = '';

  @override
  void initState() {
    super.initState();
    final c = widget.conto;
    if (c != null) {
      final s = AppScope.read(context);
      final debito = c.classe == 'Debiti';
      nome.text = c.nome;
      classe = c.classe;
      iniziale.text = Fmt.campo(debito ? -c.iniziale : c.iniziale);
      final saldo = s.saldoConto(c.nome);
      valoreMostrato = Fmt.campo(debito ? -saldo : saldo);
      valore.text = valoreMostrato;
    }
  }

  @override
  void dispose() {
    nome.dispose();
    iniziale.dispose();
    valore.dispose();
    super.dispose();
  }

  void salva() {
    final s = AppScope.read(context);
    final n = nome.text.trim();
    if (n.isEmpty) {
      avviso(context, 'Dai un nome al conto');
      return;
    }
    if (s.nomeContoUsato(n, tranne: widget.conto?.nome)) {
      avviso(context, 'Esiste già un conto con questo nome');
      return;
    }
    final debito = classe == 'Debiti';
    final ini = leggiImporto(iniziale.text);
    final nuovo = Conto(nome: n, classe: classe, iniziale: debito ? -ini.abs() : ini);
    if (widget.conto == null) {
      s.aggiungiConto(nuovo);
    } else {
      double? target;
      if (valore.text.trim() != valoreMostrato) {
        final v = leggiImporto(valore.text);
        target = debito ? -v.abs() : v;
      }
      s.modificaConto(widget.conto!.nome, nuovo, valoreAttuale: target);
    }
    Navigator.pop(context);
    avviso(context, 'Conto salvato');
  }

  Future<void> elimina() async {
    final s = AppScope.read(context);
    final c = widget.conto!;
    final n = s.movimentiDelConto(c.nome);
    if (n > 0) {
      avviso(context, 'Il conto ha $n movimenti: eliminali o spostali su un altro conto prima di cancellarlo.');
      return;
    }
    if (s.conti.length <= 1) {
      avviso(context, 'Serve almeno un conto.');
      return;
    }
    final ok = await conferma(context, titolo: 'Elimina conto', messaggio: 'Eliminare il conto "${c.nome}"?', ok: 'Elimina');
    if (!ok || !mounted) return;
    s.eliminaConto(c.nome);
    Navigator.pop(context);
    avviso(context, 'Conto eliminato');
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final modifica = widget.conto != null;
    final debito = classe == 'Debiti';
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: p.bordo, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text(modifica ? 'Modifica conto' : 'Nuovo conto', style: stileSerif(24, p.testo))),
            IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.sub)),
          ]),
          etichettaCampo(context, 'Nome'),
          CampoTesto(controller: nome, suggerimento: 'es. Conto corrente, ETF, Auto, Mutuo'),
          etichettaCampo(context, 'Tipo di conto'),
          CampoScelta(
            valore: classe,
            onTap: () async {
              final r = await scegli(context, titolo: 'Tipo di conto', opzioni: classiConto, attuale: classe);
              if (r != null) setState(() => classe = r);
            },
          ),
          etichettaCampo(context, debito ? 'Debito iniziale' : 'Saldo iniziale'),
          CampoTesto(controller: iniziale, suggerimento: '0,00', tastiera: const TextInputType.numberWithOptions(decimal: true, signed: true)),
          if (modifica) ...[
            etichettaCampo(context, debito ? 'Debito residuo attuale' : 'Valore attuale'),
            CampoTesto(controller: valore, grande: true, tastiera: const TextInputType.numberWithOptions(decimal: true, signed: true)),
            const SizedBox(height: 6),
            Text('Se modifichi il valore attuale verrà registrato un aggiornamento di valore (rivalutazione o svalutazione) con la data di oggi.',
                style: TextStyle(fontSize: 11.5, color: p.sub, height: 1.35)),
          ],
          const SizedBox(height: 14),
          TestoMarcato(
            '**Liquidità**: conti e contanti · **Investimenti**: titoli, fondi, ETF, crypto · **Beni**: casa, auto, oggetti di valore · '
            '**Debiti**: mutui, prestiti, carte di credito (inserisci l\'importo dovuto).',
            stile: TextStyle(fontSize: 11.5, color: p.sub, height: 1.4),
          ),
          const SizedBox(height: 20),
          Pillola(testo: 'Salva conto', primario: true, onTap: salva),
          if (modifica) ...[
            const SizedBox(height: 10),
            Pillola(testo: 'Elimina conto', pericolo: true, onTap: elimina),
          ],
        ]),
      ),
    );
  }
}

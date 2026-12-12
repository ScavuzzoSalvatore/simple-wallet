import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';

/// Apre l'editor per un nuovo movimento ([tipo]) o per modificarne uno esistente ([movimento]).
Future<void> apriEditorMovimento(BuildContext context, {String tipo = 'Uscita', Movimento? movimento}) {
  final p = Palette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => AppScope(state: AppScope.read(context), child: EditorMovimento(tipo: tipo, movimento: movimento)),
  );
}

class EditorMovimento extends StatefulWidget {
  const EditorMovimento({super.key, required this.tipo, this.movimento});
  final String tipo;
  final Movimento? movimento;
  @override
  State<EditorMovimento> createState() => _EditorMovimentoState();
}

class _EditorMovimentoState extends State<EditorMovimento> {
  late String tipo;
  late DateTime data;
  late String categoria;
  late String conto;
  late String contoDest;
  final importo = TextEditingController();
  final descrizione = TextEditingController();
  final note = TextEditingController();

  bool get modifica => widget.movimento != null;

  @override
  void initState() {
    super.initState();
    final s = AppScope.read(context);
    final m = widget.movimento;
    if (m != null) {
      tipo = m.tipo;
      data = m.data;
      categoria = m.categoria;
      conto = m.conto;
      contoDest = m.contoDest.isEmpty ? _altroConto(s, m.conto) : m.contoDest;
      importo.text = Fmt.campo(m.importo);
      descrizione.text = m.descrizione;
      note.text = m.note;
    } else {
      tipo = widget.tipo;
      data = soloData(DateTime.now());
      categoria = s.categoriePer(tipo).first;
      final liquidi = s.conti.where((c) => c.classe == 'Liquidità').toList();
      conto = liquidi.isNotEmpty ? liquidi.first.nome : (s.conti.isNotEmpty ? s.conti.first.nome : 'Conto corrente');
      contoDest = _altroConto(s, conto);
    }
  }

  String _altroConto(AppState s, String escluso) {
    for (final c in s.conti) {
      if (c.nome != escluso) return c.nome;
    }
    return escluso;
  }

  @override
  void dispose() {
    importo.dispose();
    descrizione.dispose();
    note.dispose();
    super.dispose();
  }

  void cambiaTipo(String t) {
    final s = AppScope.read(context);
    setState(() {
      tipo = t;
      final cats = s.categoriePer(t);
      if (!cats.contains(categoria)) categoria = cats.first;
    });
  }

  Future<void> salva() async {
    final s = AppScope.read(context);
    final imp = leggiImporto(importo.text);
    if (tipo == 'Rettifica') {
      if (imp.abs() < 0.005) {
        avviso(context, 'Inserisci una variazione diversa da zero (es. 250 o -120)');
        return;
      }
    } else if (imp <= 0) {
      avviso(context, 'Inserisci un importo valido (es. 12,50)');
      return;
    }
    var desc = descrizione.text.trim();
    if (tipo == 'Trasferimento') {
      if (conto == contoDest) {
        avviso(context, 'Scegli due conti diversi per il trasferimento');
        return;
      }
      if (desc.isEmpty) desc = '$conto → $contoDest';
    } else if (tipo == 'Rettifica') {
      if (desc.isEmpty) desc = 'Aggiornamento di valore';
    } else if (desc.isEmpty) {
      avviso(context, 'Aggiungi una breve descrizione');
      return;
    }
    final m = Movimento(
      id: widget.movimento?.id,
      descrizione: desc,
      importo: tipo == 'Rettifica' ? imp : imp.abs(),
      categoria: tipo == 'Trasferimento' ? 'Trasferimento' : (tipo == 'Rettifica' ? 'Rivalutazione' : categoria),
      data: data,
      tipo: tipo,
      note: note.text.trim(),
      conto: conto,
      contoDest: tipo == 'Trasferimento' ? contoDest : '',
    );
    s.salvaMovimento(m);
    Navigator.pop(context);
    avviso(context, modifica ? 'Movimento aggiornato' : 'Movimento salvato');
  }

  Future<void> elimina() async {
    final s = AppScope.read(context);
    final ok = await conferma(context, titolo: 'Elimina movimento', messaggio: 'Vuoi eliminare questo movimento?', ok: 'Elimina');
    if (!ok || !mounted) return;
    s.eliminaMovimenti({widget.movimento!.id});
    Navigator.pop(context);
    avviso(context, 'Movimento eliminato');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    final titolo = modifica
        ? (tipo == 'Rettifica' ? 'Aggiornamento di valore' : 'Modifica movimento')
        : (tipo == 'Entrata' ? 'Nuova entrata' : (tipo == 'Uscita' ? 'Nuova uscita' : 'Nuovo trasferimento'));
    final nomiConti = s.conti.map((c) => c.nome).toList();
    final categorie = s.categoriePer(tipo);
    if (!categorie.contains(categoria)) categorie.add(categoria);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: p.bordo, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text(titolo, style: stileSerif(24, p.testo))),
            IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close, color: p.sub)),
          ]),
          if (tipo != 'Rettifica') ...[
            const SizedBox(height: 10),
            Segmenti(
              voci: const ['Entrata', 'Uscita', 'Trasferimento'],
              attiva: tipo,
              onCambia: cambiaTipo,
            ),
          ],
          etichettaCampo(context, tipo == 'Rettifica' ? 'Variazione di valore (anche negativa)' : 'Importo'),
          CampoTesto(controller: importo, suggerimento: '0,00', grande: true,
              tastiera: const TextInputType.numberWithOptions(decimal: true, signed: true)),
          etichettaCampo(context, 'Descrizione'),
          CampoTesto(
            controller: descrizione,
            suggerimento: tipo == 'Trasferimento'
                ? 'es. Acquisto ETF, quota capitale mutuo'
                : (tipo == 'Entrata' ? 'es. Stipendio di dicembre' : 'es. Spesa settimanale'),
          ),
          if (tipo == 'Entrata' || tipo == 'Uscita') ...[
            etichettaCampo(context, 'Categoria'),
            CampoScelta(
              valore: categoria,
              onTap: () async {
                final r = await scegli(context, titolo: 'Categoria', opzioni: categorie, attuale: categoria);
                if (r != null) setState(() => categoria = r);
              },
            ),
          ],
          etichettaCampo(context, tipo == 'Entrata' ? 'Sul conto' : (tipo == 'Rettifica' ? 'Conto' : 'Dal conto')),
          CampoScelta(
            valore: conto,
            onTap: () async {
              final r = await scegli(context, titolo: 'Conto', opzioni: nomiConti, attuale: conto);
              if (r != null) setState(() => conto = r);
            },
          ),
          if (tipo == 'Trasferimento') ...[
            etichettaCampo(context, 'Al conto'),
            CampoScelta(
              valore: contoDest,
              onTap: () async {
                final r = await scegli(context, titolo: 'Al conto', opzioni: nomiConti, attuale: contoDest);
                if (r != null) setState(() => contoDest = r);
              },
            ),
          ],
          etichettaCampo(context, 'Data'),
          CampoScelta(
            valore: dataLunga(data),
            icona: Icons.calendar_today_outlined,
            onTap: () async {
              final r = await showDatePicker(
                context: context,
                initialDate: data,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (r != null) setState(() => data = soloData(r));
            },
          ),
          etichettaCampo(context, 'Note'),
          CampoTesto(controller: note, suggerimento: 'Facoltative', righe: 3),
          const SizedBox(height: 22),
          Pillola(testo: modifica ? 'Salva modifiche' : 'Salva', primario: true, onTap: salva),
          if (modifica) ...[
            const SizedBox(height: 10),
            Pillola(testo: 'Elimina movimento', pericolo: true, onTap: elimina),
          ],
          if (tipo == 'Trasferimento') ...[
            const SizedBox(height: 14),
            Text(
              'Un trasferimento sposta denaro tra due conti senza cambiare il patrimonio: usalo per acquistare investimenti '
              '(dalla liquidità al conto titoli), per pagare la quota capitale di un mutuo o per prelevare contanti.',
              style: TextStyle(fontSize: 12, color: p.sub, height: 1.35),
            ),
          ],
        ]),
      ),
    );
  }
}

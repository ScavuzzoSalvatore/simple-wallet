import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'export_import.dart';
import 'movement_editor.dart';

const _periodi = ['Tutto', 'Questo mese', 'Mese scorso', 'Ultimi 30 giorni', 'Ultimi 3 mesi', "Quest'anno", 'Anno scorso', 'Personalizzato'];
const _tipi = ['Tutti', 'Entrate', 'Uscite', 'Trasferimenti', 'Rettifiche'];
const _ordini = ['Data (recenti prima)', 'Data (vecchi prima)', 'Importo (alto → basso)', 'Importo (basso → alto)'];

class SchermataMovimenti extends StatefulWidget {
  const SchermataMovimenti({super.key});
  @override
  State<SchermataMovimenti> createState() => _SchermataMovimentiState();
}

class _SchermataMovimentiState extends State<SchermataMovimenti> {
  final cerca = TextEditingController();
  String tipo = 'Tutti', categoria = 'Tutte', conto = 'Tutti', periodo = 'Tutto', ordine = _ordini.first;
  DateTimeRange? intervallo;
  final Set<String> selezionati = {};
  bool selezione = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).annullaSelezione = esciSelezione;
    });
  }

  @override
  void dispose() {
    cerca.dispose();
    super.dispose();
  }

  void esciSelezione() {
    setState(() {
      selezione = false;
      selezionati.clear();
    });
    AppScope.read(context).setSelezioneAttiva(false);
  }

  void toggle(Movimento m) {
    setState(() {
      if (!selezionati.remove(m.id)) selezionati.add(m.id);
    });
  }

  void entraSelezione(Movimento m) {
    final s = AppScope.read(context);
    s.annullaSelezione = esciSelezione;
    setState(() {
      selezione = true;
      selezionati
        ..clear()
        ..add(m.id);
    });
    s.setSelezioneAttiva(true);
  }

  (DateTime, DateTime) _limiti() {
    final o = DateTime.now();
    switch (periodo) {
      case 'Questo mese':
        return (DateTime(o.year, o.month, 1), ultimoGiorno(o.year, o.month));
      case 'Mese scorso':
        return (DateTime(o.year, o.month - 1, 1), DateTime(o.year, o.month, 0));
      case 'Ultimi 30 giorni':
        return (soloData(o.subtract(const Duration(days: 30))), DateTime(2999));
      case 'Ultimi 3 mesi':
        return (DateTime(o.year, o.month - 3, o.day), DateTime(2999));
      case "Quest'anno":
        return (DateTime(o.year, 1, 1), DateTime(o.year, 12, 31));
      case 'Anno scorso':
        return (DateTime(o.year - 1, 1, 1), DateTime(o.year - 1, 12, 31));
      case 'Personalizzato':
        final r = intervallo;
        if (r != null) return (soloData(r.start), soloData(r.end));
        return (DateTime(1900), DateTime(2999));
      default:
        return (DateTime(1900), DateTime(2999));
    }
  }

  List<Movimento> filtra(AppState s) {
    final (da, a) = _limiti();
    final kda = chiaveData(da), ka = chiaveData(a);
    final q = cerca.text.trim().toLowerCase();
    const mappa = {'Entrate': 'Entrata', 'Uscite': 'Uscita', 'Trasferimenti': 'Trasferimento', 'Rettifiche': 'Rettifica'};
    final l = s.movimenti.where((m) {
      if (tipo != 'Tutti' && m.tipo != mappa[tipo]) return false;
      if (categoria != 'Tutte' && m.categoria != categoria) return false;
      if (conto != 'Tutti' && m.conto != conto && m.contoDest != conto) return false;
      final k = chiaveData(m.data);
      if (k < kda || k > ka) return false;
      if (q.isNotEmpty && !'${m.descrizione} ${m.note} ${m.categoria}'.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
    switch (ordine) {
      case 'Data (recenti prima)':
        return l.reversed.toList();
      case 'Importo (alto → basso)':
        l.sort((x, y) => y.importo.abs().compareTo(x.importo.abs()));
        return l;
      case 'Importo (basso → alto)':
        l.sort((x, y) => x.importo.abs().compareTo(y.importo.abs()));
        return l;
      default:
        return l;
    }
  }

  bool get filtriAttivi => tipo != 'Tutti' || categoria != 'Tutte' || conto != 'Tutti' || periodo != 'Tutto' || ordine != _ordini.first;

  void azzera() => setState(() {
        tipo = 'Tutti';
        categoria = 'Tutte';
        conto = 'Tutti';
        periodo = 'Tutto';
        ordine = _ordini.first;
        intervallo = null;
        cerca.clear();
      });

  Future<void> apriFiltri() async {
    final s = AppScope.read(context);
    final p = Palette.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, aggiorna) {
        Future<void> scelta(String titolo, List<String> opzioni, String attuale, void Function(String) imposta) async {
          final r = await scegli(ctx, titolo: titolo, opzioni: opzioni, attuale: attuale);
          if (r == null) return;
          if (r == 'Personalizzato') {
            final range = await showDateRangePicker(context: ctx, firstDate: DateTime(2000), lastDate: DateTime(2100), initialDateRange: intervallo);
            if (range == null) return;
            intervallo = range;
          }
          imposta(r);
          aggiorna(() {});
          setState(() {});
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: p.bordo, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 14),
              Text('Filtri', style: stileSerif(24, p.testo)),
              const SizedBox(height: 8),
              RigaScelta(etichetta: 'Tipo', valore: tipo, onTap: () => scelta('Tipo', _tipi, tipo, (v) => tipo = v)),
              RigaScelta(
                etichetta: 'Categoria',
                valore: categoria,
                onTap: () => scelta('Categoria', ['Tutte', ...s.categorie.map((c) => c.nome)], categoria, (v) => categoria = v),
              ),
              RigaScelta(
                etichetta: 'Conto',
                valore: conto,
                onTap: () => scelta('Conto', ['Tutti', ...s.conti.map((c) => c.nome)], conto, (v) => conto = v),
              ),
              RigaScelta(
                etichetta: 'Periodo',
                valore: periodo == 'Personalizzato' && intervallo != null
                    ? '${dataBreve(intervallo!.start)} – ${dataBreve(intervallo!.end)}'
                    : periodo,
                onTap: () => scelta('Periodo', _periodi, periodo, (v) => periodo = v),
              ),
              RigaScelta(etichetta: 'Ordina per', valore: ordine, onTap: () => scelta('Ordina per', _ordini, ordine, (v) => ordine = v)),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: Pillola(testo: 'Azzera', onTap: () {
                  azzera();
                  aggiorna(() {});
                })),
                const SizedBox(width: 10),
                Expanded(child: Pillola(testo: 'Fatto', primario: true, onTap: () => Navigator.pop(ctx))),
              ]),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> eliminaSelezionati() async {
    final s = AppScope.read(context);
    if (selezionati.isEmpty) {
      avviso(context, 'Nessun movimento selezionato');
      return;
    }
    final n = selezionati.length;
    final ok = await conferma(context, titolo: 'Elimina movimenti', messaggio: 'Eliminare $n ${n == 1 ? 'movimento selezionato' : 'movimenti selezionati'}?', ok: 'Elimina');
    if (!ok || !mounted) return;
    s.eliminaMovimenti(Set.of(selezionati));
    esciSelezione();
    avviso(context, n == 1 ? '1 movimento eliminato' : '$n movimenti eliminati');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    final lista = filtra(s);
    var ent = 0.0, usc = 0.0;
    for (final m in lista) {
      if (m.entrata) ent += m.importo;
      if (m.uscita) usc += m.importo;
    }
    final perData = ordine.startsWith('Data');

    // gruppi per giorno (solo con ordinamento per data)
    final gruppi = <List<Movimento>>[];
    if (perData) {
      for (final m in lista) {
        if (gruppi.isEmpty || chiaveData(gruppi.last.first.data) != chiaveData(m.data)) {
          gruppi.add([m]);
        } else {
          gruppi.last.add(m);
        }
      }
    } else if (lista.isNotEmpty) {
      gruppi.add(lista);
    }

    final oggi = soloData(DateTime.now());
    String intestazione(DateTime d) {
      if (chiaveData(d) == chiaveData(oggi)) return 'Oggi';
      if (chiaveData(d) == chiaveData(oggi.subtract(const Duration(days: 1)))) return 'Ieri';
      return dataLunga(d);
    }

    return Stack(children: [
      CustomScrollView(slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const TitoloPagina(didascalia: 'Registro', titolo: 'Movimenti'),
              Row(children: [
                Expanded(
                  child: CampoTesto(controller: cerca, suggerimento: 'Cerca descrizione, note, categoria…', onChanged: (_) => setState(() {})),
                ),
                const SizedBox(width: 8),
                Material(
                  color: filtriAttivi ? p.testo : p.input,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: apriFiltri,
                    child: SizedBox(width: 52, height: 50, child: Icon(Icons.tune, color: filtriAttivi ? p.card : p.testo)),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TestoMarcato(
                    '**${lista.length} movimenti**   ·   entrate ${Fmt.euro(ent)}   ·   uscite ${Fmt.euro(usc)}',
                    stile: TextStyle(fontSize: 12, color: p.sub),
                  ),
                ),
                GestureDetector(
                  onTap: () => esportaCsvMovimenti(context, lista.reversed.toList(), 'SimpleWallet_movimenti'),
                  child: Text('Esporta CSV', style: TextStyle(color: p.oro, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
              ]),
              if (filtriAttivi)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: GestureDetector(
                    onTap: azzera,
                    child: Text('Azzera filtri', style: TextStyle(color: p.oro, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ),
              const SizedBox(height: 8),
              if (lista.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text(s.movimenti.isEmpty ? 'Ancora nessun movimento.' : 'Nessun movimento corrisponde ai filtri.',
                      textAlign: TextAlign.center, style: TextStyle(color: p.sub)),
                ),
            ]),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(18, 0, 18, selezione ? 110 : 24),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) {
                final g = gruppi[i];
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (perData)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8, top: 6),
                        child: Didascalia(intestazione(g.first.data), colore: p.oro),
                      ),
                    Scheda(
                      padding: EdgeInsets.zero,
                      child: Column(children: [
                        for (var j = 0; j < g.length; j++)
                          RigaMovimento(
                            m: g[j],
                            conData: !perData,
                            ultima: j == g.length - 1,
                            selezionato: selezione && selezionati.contains(g[j].id),
                            onTap: () => selezione ? toggle(g[j]) : apriEditorMovimento(context, movimento: g[j].copia()),
                            onLongPress: () => selezione ? toggle(g[j]) : entraSelezione(g[j]),
                          ),
                      ]),
                    ),
                  ]),
                );
              },
              childCount: gruppi.length,
            ),
          ),
        ),
        if (!selezione && s.movimenti.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Text('Tieni premuto un movimento per selezionarne più di uno.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: p.sub)),
            ),
          ),
      ]),
      if (selezione)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: BoxDecoration(color: p.card, border: Border(top: BorderSide(color: p.bordo))),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(children: [
                  TextButton(onPressed: esciSelezione, child: Text('Annulla', style: TextStyle(color: p.testo))),
                  Expanded(
                    child: Text('${selezionati.length} ${selezionati.length == 1 ? 'selezionato' : 'selezionati'}',
                        textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: p.testo)),
                  ),
                  TextButton(
                    onPressed: () => setState(() => selezionati.addAll(lista.map((m) => m.id))),
                    child: Text('Tutti', style: TextStyle(color: p.testo)),
                  ),
                  const SizedBox(width: 4),
                  Pillola(testo: 'Elimina', pericolo: true, espandi: false, onTap: eliminaSelezionati),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

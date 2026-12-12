import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'export_import.dart';

class SchermataImpostazioni extends StatefulWidget {
  const SchermataImpostazioni({super.key});
  @override
  State<SchermataImpostazioni> createState() => _SchermataImpostazioniState();
}

class _SchermataImpostazioniState extends State<SchermataImpostazioni> {
  final nuovaCategoria = TextEditingController();
  String classeNuova = 'Variabile';

  @override
  void dispose() {
    nuovaCategoria.dispose();
    super.dispose();
  }

  Future<void> sceltaImpostazione(String titolo, List<String> opzioni, String attuale, void Function(String) imposta) async {
    final r = await scegli(context, titolo: titolo, opzioni: opzioni, attuale: attuale);
    if (r != null) imposta(r);
  }

  Future<void> menuCategoria(AppState s, Categoria c) async {
    final opzioni = [for (final k in classiCategoria) 'Classe: ${etichettaClasse[k]}', 'Elimina categoria'];
    final r = await scegli(context, titolo: c.nome, opzioni: opzioni, attuale: 'Classe: ${etichettaClasse[c.classe]}');
    if (r == null || !mounted) return;
    if (r == 'Elimina categoria') {
      if (s.categorie.length <= 1) {
        avviso(context, 'Serve almeno una categoria.');
        return;
      }
      final ok = await conferma(context, titolo: 'Elimina categoria',
          messaggio: 'Eliminare la categoria "${c.nome}"? I movimenti già registrati la manterranno.', ok: 'Elimina');
      if (ok) s.eliminaCategoria(c.nome);
    } else {
      final classe = classiCategoria.firstWhere((k) => r == 'Classe: ${etichettaClasse[k]}');
      s.cambiaClasseCategoria(c.nome, classe);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        const TitoloPagina(didascalia: 'Preferenze', titolo: 'Impostazioni'),
        Scheda(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Didascalia('Aspetto', colore: p.oro),
            const SizedBox(height: 6),
            RigaScelta(etichetta: 'Tema', valore: s.tema,
                onTap: () => sceltaImpostazione('Tema', const ['Chiaro', 'Scuro', 'Sistema'], s.tema, (v) => s.aggiornaImpostazioni(tema: v))),
            RigaScelta(etichetta: 'Dimensione del testo', valore: s.dimTesto,
                onTap: () => sceltaImpostazione('Dimensione del testo', const ['Piccolo', 'Normale', 'Grande', 'Molto grande'], s.dimTesto,
                    (v) => s.aggiornaImpostazioni(dimTesto: v))),
            RigaScelta(etichetta: 'Valuta', valore: s.valuta,
                onTap: () => sceltaImpostazione('Valuta', const ['€', '\$', '£', 'CHF'], s.valuta, (v) => s.aggiornaImpostazioni(valuta: v))),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: s.privacy,
              activeTrackColor: p.oro,
              onChanged: (v) => s.aggiornaImpostazioni(privacy: v),
              title: Text('Modalità privacy', style: TextStyle(fontSize: 14.5, color: p.testo)),
              subtitle: Text('Nasconde gli importi. Puoi attivarla anche toccando il saldo.', style: TextStyle(fontSize: 12, color: p.sub)),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Scheda(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Didascalia('Categorie', colore: p.oro),
            const SizedBox(height: 4),
            Text('Tocca una categoria per cambiarne la classe o eliminarla.', style: TextStyle(fontSize: 12, color: p.sub)),
            for (final k in classiCategoria) ...[
              const SizedBox(height: 14),
              Didascalia(etichettaClasse[k]!),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in s.categorie.where((x) => x.classe == k))
                  ActionChip(
                    label: Text(c.nome, style: TextStyle(color: p.testo, fontSize: 13)),
                    backgroundColor: p.input,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    onPressed: () => menuCategoria(s, c),
                  ),
              ]),
            ],
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: CampoTesto(controller: nuovaCategoria, suggerimento: 'Nuova categoria')),
              const SizedBox(width: 8),
              SizedBox(
                width: 110,
                child: Pillola(
                  testo: 'Aggiungi',
                  primario: true,
                  onTap: () {
                    final err = s.aggiungiCategoria(nuovaCategoria.text, classeNuova);
                    if (err != null) {
                      avviso(context, err);
                    } else {
                      avviso(context, 'Categoria aggiunta come "${etichettaClasse[classeNuova]}"');
                      nuovaCategoria.clear();
                      FocusScope.of(context).unfocus();
                    }
                  },
                ),
              ),
            ]),
            RigaScelta(
              etichetta: 'Classe della nuova categoria',
              valore: etichettaClasse[classeNuova]!,
              onTap: () => sceltaImpostazione('Classe', [for (final k in classiCategoria) etichettaClasse[k]!], etichettaClasse[classeNuova]!,
                  (v) => setState(() => classeNuova = classiCategoria.firstWhere((k) => etichettaClasse[k] == v))),
            ),
            const SizedBox(height: 4),
            TestoMarcato(
              'La classe serve alle analisi: **fissa** (affitto, bollette, abbonamenti), **variabile essenziale** (spesa, trasporti, salute), '
              '**discrezionale** (svago, ristoranti, viaggi).',
              stile: TextStyle(fontSize: 11.5, color: p.sub, height: 1.4),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Scheda(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Didascalia('Dati e backup', colore: p.oro),
            const SizedBox(height: 8),
            Text('${s.movimenti.length} movimenti, ${s.conti.length} conti e ${s.categorie.length} categorie, salvati solo su questo telefono.',
                style: TextStyle(fontSize: 13, color: p.sub)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Pillola(testo: 'Esporta backup', primario: true, onTap: () => esportaBackup(context))),
              const SizedBox(width: 8),
              Expanded(child: Pillola(testo: 'Importa backup', onTap: () => importaBackupDaFile(context))),
            ]),
            const SizedBox(height: 8),
            Pillola(testo: 'Esporta tutti i movimenti in CSV (Excel)', onTap: () => esportaCsvMovimenti(context, s.movimenti, 'SimpleWallet_movimenti')),
            const SizedBox(height: 10),
            Text(
              'Il backup è compatibile con la versione Kodular di Simple Wallet. Conservalo fuori dal telefono (Drive, email): '
              'se disinstalli l\'app i dati vengono cancellati.',
              style: TextStyle(fontSize: 11.5, color: p.sub, height: 1.4),
            ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => importaIncollando(context),
              child: Text('Oppure incolla il contenuto di un backup', style: TextStyle(color: p.oro, fontWeight: FontWeight.w700, fontSize: 12.5)),
            ),
            const SizedBox(height: 16),
            Pillola(
              testo: 'Cancella tutti i movimenti',
              pericolo: true,
              onTap: () async {
                final ok = await conferma(context, titolo: 'Cancella tutto',
                    messaggio: 'Tutti i movimenti verranno eliminati definitivamente. I conti e le categorie restano. Continuare?', ok: 'Elimina');
                if (ok) s.eliminaTuttiIMovimenti();
              },
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Text('Simple Wallet · 5.0', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: p.sub)),
      ],
    );
  }
}

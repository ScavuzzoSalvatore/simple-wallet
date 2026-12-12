import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';

class SchermataProfilo extends StatefulWidget {
  const SchermataProfilo({super.key});
  @override
  State<SchermataProfilo> createState() => _SchermataProfiloState();
}

class _SchermataProfiloState extends State<SchermataProfilo> {
  final nome = TextEditingController();
  final cognome = TextEditingController();
  final saluto = TextEditingController();
  final budget = TextEditingController();
  String colore = 'Inchiostro';

  @override
  void initState() {
    super.initState();
    final s = AppScope.read(context);
    nome.text = s.nome;
    cognome.text = s.cognome;
    saluto.text = s.saluto;
    budget.text = s.budget > 0 ? Fmt.campo(s.budget) : '';
    colore = coloriAvatar.contains(s.coloreAvatar) ? s.coloreAvatar : 'Inchiostro';
  }

  @override
  void dispose() {
    nome.dispose();
    cognome.dispose();
    saluto.dispose();
    budget.dispose();
    super.dispose();
  }

  void salva() {
    final s = AppScope.read(context);
    s.aggiornaImpostazioni(
      nome: nome.text.trim(),
      cognome: cognome.text.trim(),
      saluto: saluto.text.trim(),
      coloreAvatar: colore,
      budget: leggiImporto(budget.text),
    );
    FocusScope.of(context).unfocus();
    avviso(context, 'Profilo salvato');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    final primaData = s.movimenti.isNotEmpty ? dataBreve(s.movimenti.first.data) : null;
    return Scaffold(
      backgroundColor: p.sfondo,
      appBar: AppBar(
        backgroundColor: p.sfondo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: Icon(Icons.arrow_back, color: p.testo), onPressed: () => Navigator.pop(context)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
        children: [
          const TitoloPagina(didascalia: 'Account', titolo: 'Profilo'),
          Scheda(
            child: Column(children: [
              Avatar(
                testo: s.iniziali,
                dimensione: 84,
                sfondo: coloreAvatar(colore, p),
                colore: colore == 'Inchiostro' ? p.card : Colors.white,
              ),
              const SizedBox(height: 12),
              Text(
                '${s.nome} ${s.cognome}'.trim().isEmpty ? 'Il tuo nome' : '${s.nome} ${s.cognome}'.trim(),
                style: stileSerif(22, p.testo),
              ),
              const SizedBox(height: 4),
              Text(
                primaData == null
                    ? 'Nessun movimento registrato'
                    : '${s.movimenti.length} movimenti  ·  ${s.conti.length} conti  ·  dal $primaData',
                style: TextStyle(fontSize: 12, color: p.sub),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Scheda(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              etichettaCampo(context, 'Nome'),
              CampoTesto(controller: nome, suggerimento: 'Nome'),
              etichettaCampo(context, 'Cognome'),
              CampoTesto(controller: cognome, suggerimento: 'Cognome'),
              etichettaCampo(context, 'Saluto (vuoto = automatico in base all\'ora)'),
              CampoTesto(controller: saluto, suggerimento: 'es. Ciao'),
              etichettaCampo(context, 'Colore avatar'),
              CampoScelta(
                valore: colore,
                onTap: () async {
                  final r = await scegli(context, titolo: 'Colore avatar', opzioni: coloriAvatar, attuale: colore);
                  if (r != null) setState(() => colore = r);
                },
              ),
              etichettaCampo(context, 'Budget mensile di spesa (0 = nessuno)'),
              CampoTesto(controller: budget, suggerimento: 'es. 1.200', tastiera: const TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 20),
              Pillola(testo: 'Salva profilo', primario: true, onTap: salva),
            ]),
          ),
        ],
      ),
    );
  }
}

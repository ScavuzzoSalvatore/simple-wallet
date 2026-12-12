import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_wallet/app_state.dart';
import 'package:simple_wallet/main.dart';

void main() {
  testWidgets('tutte le schermate si aprono senza errori', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final s = AppState(salvaSuDisco: false);
    await s.carica();
    s.salvaMovimento(Movimento(descrizione: 'Stipendio', importo: 2000, categoria: 'Stipendio',
        data: DateTime.now(), tipo: 'Entrata', conto: 'Conto corrente'));
    s.salvaMovimento(Movimento(descrizione: 'Spesa settimanale', importo: 85.4, categoria: 'Spesa',
        data: DateTime.now(), tipo: 'Uscita', conto: 'Conto corrente'));

    await tester.pumpWidget(SimpleWalletApp(state: s));
    await tester.pumpAndSettle();
    expect(find.text('Movimenti recenti'.toUpperCase()), findsOneWidget);

    for (final scheda in ['Movimenti', 'Patrimonio', 'Analisi', 'Impostazioni', 'Home']) {
      await tester.tap(find.text(scheda).last);
      await tester.pumpAndSettle();
    }

    // tutte le sezioni dell'analisi
    await tester.tap(find.text('Analisi').last);
    await tester.pumpAndSettle();
    for (final sez in ['Economico', 'Patrimonio', 'Flussi', 'Indici', 'Sintesi']) {
      await tester.tap(find.text(sez).first);
      await tester.pumpAndSettle();
    }
    for (final g in ['Trimestre', 'Anno', '12 mesi', 'Mese']) {
      await tester.tap(find.text(g));
      await tester.pumpAndSettle();
    }

    // editor di un nuovo movimento
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('−  Uscita'));
    await tester.pumpAndSettle();
    expect(find.text('Nuova uscita'), findsOneWidget);

    // tema scuro
    s.aggiornaImpostazioni(tema: 'Scuro', dimTesto: 'Molto grande');
    await tester.pumpAndSettle();
  });
}

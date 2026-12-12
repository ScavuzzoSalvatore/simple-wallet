import 'package:flutter_test/flutter_test.dart';
import 'package:simple_wallet/app_state.dart';
import 'package:simple_wallet/csv.dart';
import 'package:simple_wallet/engine.dart';
import 'package:simple_wallet/format.dart';

Movimento mov(String tipo, double imp, String desc, DateTime d, {String cat = 'Altro', String conto = 'Conto corrente', String dest = ''}) =>
    Movimento(descrizione: desc, importo: imp, categoria: cat, data: d, tipo: tipo, conto: conto, contoDest: dest);

void main() {
  test('formattazione e lettura degli importi', () {
    Fmt.privacy = false;
    Fmt.valuta = '€';
    expect(Fmt.euro(1234.5), '€ 1.234,50');
    expect(Fmt.euro(-45.9), '−€ 45,90');
    expect(Fmt.euro(1500000), '€ 1.500.000,00');
    expect(Fmt.euro(150, segno: true), '+€ 150,00');
    expect(leggiImporto('1.250,75'), 1250.75);
    expect(leggiImporto('5.000'), 5000);
    expect(leggiImporto('12.5'), 12.5);
    expect(leggiImporto('-80'), -80);
    expect(leggiImporto('abc'), 0);
  });

  test('csv: andata e ritorno con virgolette, a capo e virgole', () {
    final righe = [
      ['a', 'b "c"', 'd,e'],
      ['riga1\nriga2', '', 'x'],
    ];
    expect(leggiCsv(scriviCsv(righe)), righe);
  });

  test('scenario completo: conti, trasferimenti, debiti, rivalutazione', () async {
    final s = AppState(salvaSuDisco: false);
    await s.carica();
    final cc = s.conto('Conto corrente')!;
    s.modificaConto('Conto corrente', Conto(nome: 'Conto corrente', classe: 'Liquidità', iniziale: 5000));
    expect(cc.iniziale, 5000);
    s.aggiungiConto(Conto(nome: 'ETF', classe: 'Investimenti'));
    s.aggiungiConto(Conto(nome: 'Auto', classe: 'Beni', iniziale: 15000));
    s.aggiungiConto(Conto(nome: 'Mutuo', classe: 'Debiti', iniziale: -100000));
    s.aggiungiConto(Conto(nome: 'Carta di credito', classe: 'Debiti'));

    final d = DateTime(2026, 12, 1);
    s.salvaMovimento(mov('Entrata', 1500, 'Stipendio', d, cat: 'Stipendio'));
    s.salvaMovimento(mov('Uscita', 600, 'Affitto', DateTime(2026, 12, 2), cat: 'Casa'));
    s.salvaMovimento(mov('Uscita', 20, 'Pizza', DateTime(2026, 12, 5), cat: 'Svago'));
    s.salvaMovimento(mov('Trasferimento', 2000, 'Acquisto ETF', DateTime(2026, 12, 3), dest: 'ETF'));
    s.salvaMovimento(mov('Trasferimento', 500, 'Rata mutuo', DateTime(2026, 12, 4), dest: 'Mutuo'));
    s.salvaMovimento(mov('Uscita', 120, 'Interessi mutuo', DateTime(2026, 12, 4), cat: 'Casa'));
    s.salvaMovimento(mov('Uscita', 100, 'Cena', DateTime(2026, 12, 8), cat: 'Ristoranti', conto: 'Carta di credito'));
    s.salvaMovimento(mov('Entrata', 1500, 'Stipendio nov', DateTime(2026, 11, 1), cat: 'Stipendio'));
    s.salvaMovimento(mov('Uscita', 200, 'Spesa nov', DateTime(2026, 11, 10), cat: 'Spesa'));

    // ordinamento per data
    for (var i = 1; i < s.movimenti.length; i++) {
      expect(chiaveData(s.movimenti[i - 1].data) <= chiaveData(s.movimenti[i].data), isTrue);
    }

    // rivalutazione dell'ETF portando il valore a 2.150
    s.modificaConto('ETF', Conto(nome: 'ETF', classe: 'Investimenti'), valoreAttuale: 2150);
    expect(s.saldoConto('ETF'), closeTo(2150, 0.001));
    final rett = s.movimenti.where((m) => m.rettifica).toList();
    expect(rett.length, 1);
    expect(rett.first.importo, closeTo(150, 0.001));

    final oggi = DateTime.now();
    final g = calcola(s, DateTime(2026, 12, 1), DateTime(2026, 12, 31));
    expect(g.ent, 1500);
    expect(g.fisse, 720); // affitto + interessi
    expect(g.discrezionali, 120); // pizza + cena
    expect(g.risparmio, 660);
    expect(g.investito, 2000);
    expect(g.rimborsi, 500);
    expect(g.speseADebito, 100);
    // quadratura del rendiconto finanziario
    expect(g.iLiq + g.fOp + g.fInv + g.fFin + g.fAlt, closeTo(g.eLiq, 0.001));
    expect(g.fOp, 1500 - 600 - 20 - 120);
    // il patrimonio varia di risparmio + rivalutazioni (se la rettifica cade nel periodo)
    final dentro = chiaveData(rett.first.data) >= 20261201 && chiaveData(rett.first.data) <= 20261231;
    expect(g.pnFin - g.pnIni, closeTo(g.risparmio + (dentro ? 150 : 0), 0.001));
    expect(g.passivo, closeTo(100000 - 500 + 100, 0.001));

    // periodo, serie, commento e indici non devono fallire
    for (final gran in granularita) {
      final per = calcolaPeriodo(gran, DateTime(2026, 12, 12), oggi);
      final cur = calcola(s, per.da, per.a);
      final prev = calcola(s, per.prevDa, per.prevA);
      final serie = serie12(s, per.fineMese);
      expect(serie.etichette.length, 12);
      expect(commento(s: s, cur: cur, prev: prev, serie: serie, per: per, gran: gran, oggi: oggi), isNotEmpty);
      expect(indici(s: s, cur: cur, prev: prev, serie: serie, per: per, gran: gran).length, greaterThan(10));
    }
    expect(calcolaPeriodo('Trimestre', DateTime(2026, 12, 12), oggi).etichetta, 'T4 2026');
    expect(calcolaPeriodo('Mese', DateTime(2026, 12, 12), oggi).etichetta, 'dicembre 2026');

    // rinomina propagata
    s.modificaConto('Conto corrente', Conto(nome: 'Banca', classe: 'Liquidità', iniziale: 5000));
    expect(s.movimenti.any((m) => m.conto == 'Conto corrente' || m.contoDest == 'Conto corrente'), isFalse);
    expect(s.movimentiDelConto('Banca'), greaterThan(0));
  });

  test('backup: esporta, ripristina, unisci senza doppioni', () async {
    final a = AppState(salvaSuDisco: false);
    await a.carica();
    a.aggiornaImpostazioni(nome: 'Marco', budget: 1500, tema: 'Scuro');
    a.salvaMovimento(mov('Entrata', 2500, 'Stipendio', DateTime(2026, 12, 1), cat: 'Stipendio'));
    a.salvaMovimento(Movimento(descrizione: 'Spesa "Esselunga", via Roma', importo: 45.9, categoria: 'Spesa',
        data: DateTime(2026, 12, 3), tipo: 'Uscita', conto: 'Conto corrente', note: 'riga1\nriga2; ok'));
    final testo = a.esportaBackup();

    final b = AppState(salvaSuDisco: false);
    await b.carica();
    final contenuto = AppState.leggiBackup(testo)!;
    expect(contenuto.movimenti.length, 2);
    b.ripristinaBackup(contenuto);
    expect(b.movimenti.map((m) => m.firma).toList(), a.movimenti.map((m) => m.firma).toList());
    expect(b.nome, 'Marco');
    expect(b.tema, 'Scuro');
    expect(b.budget, 1500);
    expect(b.movimenti[1].note, 'riga1\nriga2; ok');

    final c = AppState(salvaSuDisco: false);
    await c.carica();
    c.salvaMovimento(mov('Entrata', 2500, 'Stipendio', DateTime(2026, 12, 1), cat: 'Stipendio'));
    c.salvaMovimento(mov('Uscita', 10, 'Caffè', DateTime(2026, 12, 6), cat: 'Ristoranti'));
    final e = c.unisciBackup(AppState.leggiBackup(testo)!);
    expect(e.movimenti, 1);
    expect(e.doppioni, 1);
    expect(c.movimenti.length, 3);
    expect(c.nome, '');

    expect(AppState.leggiBackup('Data;Tipo\n1;2'), isNull);
  });

  test('backup creato dalla versione Kodular', () {
    const kodular = '"SIMPLEWALLET_BACKUP","1","2026-12-12","2"\r\n'
        '"IMP","valuta","€"\r\n'
        '"CONTO","Conto corrente","Liquidità","0"\r\n'
        '"CONTO","ETF","Investimenti","0"\r\n'
        '"CAT","Casa","Fissa"\r\n'
        '"MOV","Stipendio","1500","Lavoro","01/12/2026","Entrata","","2026-12-01","Conto corrente",""\r\n'
        '"MOV","Acquisto ETF","1000","Trasferimento","05/12/2026","Trasferimento","","2026-12-05","Conto corrente","ETF"\r\n';
    final b = AppState.leggiBackup(kodular)!;
    expect(b.movimenti.length, 2);
    expect(b.movimenti[1].trasferimento, isTrue);
    expect(b.movimenti[1].contoDest, 'ETF');
    expect(b.conti.length, 2);
    expect(b.impostazioni['valuta'], '€');
  });

  test('csv per Excel', () async {
    final s = AppState(salvaSuDisco: false);
    await s.carica();
    s.salvaMovimento(mov('Uscita', 45.9, 'Spesa', DateTime(2026, 12, 3), cat: 'Spesa'));
    final csv = s.esportaCsvExcel(s.movimenti);
    expect(csv.startsWith('﻿Data;Tipo;'), isTrue);
    expect(csv.contains('03/12/2026;Uscita;Spesa;Spesa;Spesa variabile;Conto corrente;;-45,90;'), isTrue);
  });
}

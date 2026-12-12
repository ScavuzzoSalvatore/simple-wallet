// Motore di analisi finanziaria: conto economico, stato patrimoniale, flussi e indici.
import 'app_state.dart';
import 'format.dart';

class Aggregato {
  double ent = 0, fisse = 0, variabili = 0, discrezionali = 0;
  double rett = 0, rettInv = 0;
  double fOp = 0, fInv = 0, fFin = 0, fAlt = 0;
  double investito = 0, disinvestito = 0, rimborsi = 0, nuoviDebiti = 0, speseADebito = 0;
  int nMov = 0;
  final Map<String, double> saldiIni = {};
  final Map<String, double> saldiFin = {};
  final Map<String, double> speseCat = {};
  final Map<String, String> classeCat = {};
  final Map<String, double> entrateCat = {};
  double iLiq = 0, iInv = 0, iBeni = 0, iDeb = 0;
  double eLiq = 0, eInv = 0, eBeni = 0, eDeb = 0;

  double get spese => fisse + variabili + discrezionali;
  double get risparmio => ent - spese;
  double get pnIni => iLiq + iInv + iBeni + iDeb;
  double get pnFin => eLiq + eInv + eBeni + eDeb;
  double get attivo => eLiq + eInv + eBeni;
  double get passivo => -eDeb;
  double get variazionePn => risparmio + rett;
  double get investimentoNetto => investito - disinvestito;
  double get margineFissi => ent - fisse;
  double get margineEssenziali => ent - fisse - variabili;
}

bool _invBeni(String c) => c == 'Investimenti' || c == 'Beni';

void _applica(Movimento m, Map<String, double> saldi) {
  final s = saldi[m.conto];
  if (s != null) saldi[m.conto] = s + ((m.entrata || m.rettifica) ? m.importo : -m.importo);
  if (m.trasferimento) {
    final d = saldi[m.contoDest];
    if (d != null) saldi[m.contoDest] = d + m.importo;
  }
}

void _aggrega(AppState s, Movimento m, Aggregato g) {
  final imp = m.importo;
  final c8 = s.classeConto(m.conto);
  g.nMov++;
  if (m.entrata) {
    g.ent += imp;
    g.entrateCat[m.categoria] = (g.entrateCat[m.categoria] ?? 0) + imp;
    if (c8 == 'Liquidità') g.fOp += imp;
  } else if (m.trasferimento) {
    final c9 = s.classeConto(m.contoDest);
    if (c8 == 'Liquidità') {
      if (_invBeni(c9)) {
        g.fInv -= imp;
        g.investito += imp;
      }
      if (c9 == 'Debiti') {
        g.fFin -= imp;
        g.rimborsi += imp;
      }
    }
    if (c9 == 'Liquidità') {
      if (_invBeni(c8)) {
        g.fInv += imp;
        g.disinvestito += imp;
      }
      if (c8 == 'Debiti') {
        g.fFin += imp;
        g.nuoviDebiti += imp;
      }
    }
  } else if (m.rettifica) {
    g.rett += imp;
    if (_invBeni(c8)) g.rettInv += imp;
    if (c8 == 'Liquidità') g.fAlt += imp;
  } else {
    final k = s.classeSpesa(m.categoria);
    if (k == 'Fissa') {
      g.fisse += imp;
    } else if (k == 'Discrezionale') {
      g.discrezionali += imp;
    } else {
      g.variabili += imp;
    }
    g.speseCat[m.categoria] = (g.speseCat[m.categoria] ?? 0) + imp;
    g.classeCat[m.categoria] = k;
    if (c8 == 'Liquidità') g.fOp -= imp;
    if (c8 == 'Debiti') g.speseADebito += imp;
  }
}

/// Calcola l'aggregato del periodo [da, a] (estremi inclusi) e i saldi a inizio e fine periodo.
Aggregato calcola(AppState s, DateTime da, DateTime a) {
  final g = Aggregato();
  for (final c in s.conti) {
    g.saldiIni[c.nome] = c.iniziale;
    g.saldiFin[c.nome] = c.iniziale;
  }
  final kda = chiaveData(da), ka = chiaveData(a);
  for (final m in s.movimenti) {
    final k = chiaveData(m.data);
    if (k < kda) {
      _applica(m, g.saldiIni);
      _applica(m, g.saldiFin);
    } else if (k <= ka) {
      _applica(m, g.saldiFin);
      _aggrega(s, m, g);
    }
  }
  for (final c in s.conti) {
    final vi = g.saldiIni[c.nome] ?? 0, vf = g.saldiFin[c.nome] ?? 0;
    switch (c.classe) {
      case 'Investimenti':
        g.iInv += vi;
        g.eInv += vf;
        break;
      case 'Beni':
        g.iBeni += vi;
        g.eBeni += vf;
        break;
      case 'Debiti':
        g.iDeb += vi;
        g.eDeb += vf;
        break;
      default:
        g.iLiq += vi;
        g.eLiq += vf;
    }
  }
  return g;
}

Aggregato calcolaTutto(AppState s) => calcola(s, DateTime(1900), DateTime(2999, 12, 31));

// ---------------------------------------------------------------------- periodi
const List<String> granularita = ['Mese', 'Trimestre', 'Anno', '12 mesi'];

class Periodo {
  Periodo({required this.da, required this.a, required this.prevDa, required this.prevA, required this.etichetta,
      required this.mesi, required this.fineMese, required this.corrente, required this.giorni});
  final DateTime da, a, prevDa, prevA, fineMese;
  final String etichetta;
  final int mesi;
  final bool corrente;
  final double giorni;
}

Periodo calcolaPeriodo(String gran, DateTime anc, DateTime oggi) {
  late DateTime da, a, pda, pa, fine;
  late String lab;
  late int mesi;
  switch (gran) {
    case 'Trimestre':
      final q = (anc.month - 1) ~/ 3;
      final sm = q * 3 + 1;
      da = DateTime(anc.year, sm, 1);
      a = ultimoGiorno(anc.year, sm + 2);
      pda = DateTime(anc.year, sm - 3, 1);
      pa = DateTime(anc.year, sm, 0);
      fine = DateTime(anc.year, sm + 2, 1);
      lab = 'T${q + 1} ${anc.year}';
      mesi = 3;
      break;
    case 'Anno':
      da = DateTime(anc.year, 1, 1);
      a = DateTime(anc.year, 12, 31);
      pda = DateTime(anc.year - 1, 1, 1);
      pa = DateTime(anc.year - 1, 12, 31);
      fine = DateTime(anc.year, 12, 1);
      lab = '${anc.year}';
      mesi = 12;
      break;
    case '12 mesi':
      da = DateTime(anc.year, anc.month - 11, 1);
      a = ultimoGiorno(anc.year, anc.month);
      pda = DateTime(anc.year, anc.month - 23, 1);
      pa = DateTime(anc.year, anc.month - 11, 0);
      fine = DateTime(anc.year, anc.month, 1);
      lab = '${meseBreve(da)} ${da.year} – ${meseBreve(anc)} ${anc.year}';
      mesi = 12;
      break;
    default:
      da = DateTime(anc.year, anc.month, 1);
      a = ultimoGiorno(anc.year, anc.month);
      pda = DateTime(anc.year, anc.month - 1, 1);
      pa = DateTime(anc.year, anc.month, 0);
      fine = da;
      lab = meseAnno(anc);
      mesi = 1;
  }
  final ko = chiaveData(oggi);
  final corrente = ko >= chiaveData(da) && ko <= chiaveData(a);
  double giorni;
  if (gran == 'Mese') {
    giorni = corrente ? oggi.day.toDouble() : a.day.toDouble();
  } else if (corrente) {
    giorni = oggi.difference(da).inDays + 1.0;
  } else {
    giorni = a.difference(da).inDays + 1.0;
  }
  return Periodo(da: da, a: a, prevDa: pda, prevA: pa, etichetta: lab, mesi: mesi, fineMese: fine, corrente: corrente, giorni: giorni);
}

int passoMesi(String gran) => gran == 'Trimestre' ? 3 : (gran == 'Anno' ? 12 : 1);

// ---------------------------------------------------------------------- serie di 12 mesi
class Serie {
  Serie(this.etichette, this.entrate, this.spese, this.rettifiche, this.patrimonio, this.speseCat6, this.spesaMedia, this.entrate12);
  final List<String> etichette;
  final List<double> entrate, spese, rettifiche, patrimonio;
  final Map<String, double> speseCat6; // spese per categoria nei 6 mesi precedenti l'ultimo
  final double spesaMedia; // media mensile degli ultimi 6 mesi con spese
  final double entrate12;
}

Serie serie12(AppState s, DateTime fine) {
  final chiavi = <int>[];
  final etichette = <String>[];
  for (var j = 11; j >= 0; j--) {
    final d = DateTime(fine.year, fine.month - j, 1);
    chiavi.add(d.year * 100 + d.month);
    etichette.add(meseBreve(d));
  }
  final ent = List<double>.filled(12, 0), spe = List<double>.filled(12, 0), ret = List<double>.filled(12, 0);
  final cat6 = <String, double>{};
  var base = 0.0;
  for (final c in s.conti) {
    base += c.iniziale;
  }
  for (final m in s.movimenti) {
    final mk = m.data.year * 100 + m.data.month;
    final p = chiavi.indexOf(mk);
    if (p >= 0) {
      if (m.entrata) {
        ent[p] += m.importo;
      } else if (m.uscita) {
        spe[p] += m.importo;
        if (p >= 5 && p <= 10) cat6[m.categoria] = (cat6[m.categoria] ?? 0) + m.importo;
      } else if (m.rettifica) {
        ret[p] += m.importo;
      }
    } else if (mk < chiavi.first) {
      if (m.entrata || m.rettifica) base += m.importo;
      if (m.uscita) base -= m.importo;
    }
  }
  final pn = <double>[];
  for (var i = 0; i < 12; i++) {
    base += ent[i] - spe[i] + ret[i];
    pn.add(base);
  }
  var somma = 0.0;
  var n = 0;
  for (var i = 6; i < 12; i++) {
    if (spe[i] > 0) {
      somma += spe[i];
      n++;
    }
  }
  final media = n > 0 ? somma / n : 0.0;
  return Serie(etichette, ent, spe, ret, pn, cat6, media, ent.fold(0.0, (x, y) => x + y));
}

// ---------------------------------------------------------------------- commento
/// Frasi di lettura dei numeri; il testo tra ** va in grassetto.
List<String> commento({
  required AppState s,
  required Aggregato cur,
  required Aggregato prev,
  required Serie serie,
  required Periodo per,
  required String gran,
  required DateTime oggi,
}) {
  final out = <String>[];
  if (cur.ent <= 0 && cur.spese <= 0) {
    out.add('Nessun movimento nel periodo selezionato. Cambia periodo con le frecce o registra le tue prime entrate e uscite.');
    return out;
  }
  if (cur.ent > 0) {
    final t = percentuale(cur.risparmio, cur.ent);
    if (t >= 20) {
      out.add('Hai risparmiato il **${Fmt.pct(t)}** delle entrate: sopra la soglia del 20% che, nell\'economia familiare, distingue chi accumula ricchezza da chi la mantiene soltanto.');
    } else if (t >= 10) {
      out.add('Tasso di risparmio del **${Fmt.pct(t)}**: positivo ma sotto il 20% di riferimento. Per raggiungerlo mancano circa **${Fmt.euro(0.2 * cur.ent - cur.risparmio)}**.');
    } else if (t >= 0) {
      out.add('Tasso di risparmio del **${Fmt.pct(t)}**: il margine di sicurezza è sottile, un imprevisto assorbirebbe il risparmio del periodo.');
    } else {
      out.add('Hai speso **${Fmt.euro(-cur.risparmio)}** più di quanto hai guadagnato: il disavanzo è stato coperto con la liquidità accumulata o con debito.');
    }
    final f = percentuale(cur.fisse, cur.ent);
    if (f > 50) {
      out.add('I costi fissi assorbono il **${Fmt.pct(f)}** del reddito: bilancio rigido. Sono le prime voci da rinegoziare (affitto, utenze, assicurazioni, abbonamenti), perché ogni euro risparmiato si ripete ogni mese.');
    }
    final d = percentuale(cur.discrezionali, cur.ent);
    if (d > 30) {
      out.add('Le spese discrezionali valgono il **${Fmt.pct(d)}** del reddito, oltre il 30% indicativo: è la leva più rapida per aumentare il risparmio.');
    }
  } else {
    out.add('Nel periodo non risultano entrate: le spese (${Fmt.euro(cur.spese)}) sono state coperte dal patrimonio.');
  }
  if (prev.spese > 0) {
    final v = percentuale(cur.spese - prev.spese, prev.spese);
    if (v > 15) out.add('Le spese crescono del **${Fmt.pct(v)}** rispetto al periodo precedente.');
    if (v < -15) out.add('Le spese scendono del **${Fmt.pct(-v)}** rispetto al periodo precedente.');
  }
  if (gran == 'Mese') {
    String? nome;
    var miglior = 0.0, valore = 0.0, media = 0.0;
    cur.speseCat.forEach((cat, v) {
      final m6 = serie.speseCat6[cat];
      if (m6 != null && m6 > 0 && v >= 50) {
        final r = v / (m6 / 6);
        if (r > miglior) {
          miglior = r;
          nome = cat;
          valore = v;
          media = m6 / 6;
        }
      }
    });
    if (nome != null && miglior > 1.3) {
      out.add('**$nome**: ${Fmt.euro(valore)} questo mese, **+${Fmt.pct((miglior - 1) * 100)}** rispetto alla media dei sei mesi precedenti (${Fmt.euro(media)}).');
    }
  }
  if (cur.spese > 0 && cur.speseCat.length > 1) {
    var mx = 0.0;
    var nm = '';
    cur.speseCat.forEach((k, v) {
      if (v > mx) {
        mx = v;
        nm = k;
      }
    });
    final q = percentuale(mx, cur.spese);
    if (q > 40) {
      out.add('La sola categoria **$nm** pesa il **${Fmt.pct(q)}** delle spese: la tua spesa è molto concentrata, e lì si gioca la partita del risparmio.');
    }
  }
  if (gran == 'Mese' && per.corrente && cur.spese > 0) {
    final giorniMese = ultimoGiorno(oggi.year, oggi.month).day;
    final proiezione = cur.spese / (oggi.day < 1 ? 1 : oggi.day) * giorniMese;
    final b = s.budget > 0 ? ' (budget ${Fmt.euro(s.budget)})' : '';
    out.add('Al ritmo attuale chiuderai il mese con circa **${Fmt.euro(proiezione)}** di spese$b.');
  }
  if (cur.eLiq <= 0) {
    out.add('La liquidità complessiva è negativa (**${Fmt.euro(cur.eLiq)}**): stai finanziando le spese con scoperto o debito, la situazione da correggere per prima.');
  } else if (serie.spesaMedia > 0) {
    final mesi = cur.eLiq / serie.spesaMedia;
    if (mesi < 3) {
      out.add('La liquidità copre **${Fmt.mesiDi(mesi)}** di spese: sotto i 3–6 mesi raccomandati per un fondo di emergenza.');
    } else if (mesi > 12) {
      out.add('La liquidità copre **${Fmt.mesiDi(mesi, decimali: 0)}** di spese: ben oltre il fabbisogno di emergenza. L\'eccedenza perde potere d\'acquisto con l\'inflazione e potrebbe essere investita.');
    } else {
      out.add('Fondo di emergenza adeguato: la liquidità copre **${Fmt.mesiDi(mesi)}** di spese.');
    }
  }
  if (cur.rett.abs() > 0.5) {
    out.add('Il valore di investimenti e beni è variato di **${Fmt.euro(cur.rett, segno: true)}**: è un effetto di mercato, distinto dal risparmio prodotto con la gestione corrente.');
  }
  return out;
}

// ---------------------------------------------------------------------- indici
class Indice {
  Indice(this.titolo, this.valore, this.stato, this.spiegazione);
  final String titolo, valore, stato, spiegazione; // stato: ok, att, crit, info
}

String _alto(double x, double ok, double att) => x >= ok ? 'ok' : (x >= att ? 'att' : 'crit');
String _basso(double x, double ok, double att) => x <= ok ? 'ok' : (x <= att ? 'att' : 'crit');

List<Indice> indici({required AppState s, required Aggregato cur, required Aggregato prev, required Serie serie,
    required Periodo per, required String gran}) {
  final l = <Indice>[];
  final haEnt = cur.ent > 0;
  final tasso = percentuale(cur.risparmio, cur.ent);
  l.add(Indice('Tasso di risparmio', haEnt ? Fmt.pct(tasso) : 'n.d.', haEnt ? _alto(tasso, 20, 10) : 'info',
      'Risparmio ÷ entrate. È l\'indicatore principale: obiettivo almeno 20%.'));
  final fissi = percentuale(cur.fisse, cur.ent);
  l.add(Indice('Incidenza dei costi fissi', haEnt ? Fmt.pct(fissi) : 'n.d.', haEnt ? _basso(fissi, 35, 50) : 'info',
      'Costi fissi ÷ entrate. Misura la rigidità del bilancio: entro il 35% hai flessibilità.'));
  final bisogni = percentuale(cur.fisse + cur.variabili, cur.ent);
  l.add(Indice('Quota dei bisogni', haEnt ? Fmt.pct(bisogni) : 'n.d.', haEnt ? _basso(bisogni, 50, 60) : 'info',
      'Spese essenziali (fisse + variabili) ÷ entrate. Regola 50/30/20: ≤ 50%.'));
  final desideri = percentuale(cur.discrezionali, cur.ent);
  l.add(Indice('Quota dei desideri', haEnt ? Fmt.pct(desideri) : 'n.d.', haEnt ? _basso(desideri, 30, 40) : 'info',
      'Spese discrezionali ÷ entrate. Regola 50/30/20: ≤ 30%.'));
  final inv = percentuale(cur.investimentoNetto, cur.ent);
  l.add(Indice('Tasso di investimento', haEnt ? Fmt.pct(inv) : 'n.d.', haEnt ? (inv >= 10 ? 'ok' : 'att') : 'info',
      'Investimento netto ÷ entrate. Il risparmio lasciato liquido non rende: obiettivo ≥ 10%.'));
  final sm = serie.spesaMedia;
  if (sm > 0) {
    final mesi = cur.eLiq / sm;
    l.add(Indice('Fondo di emergenza', Fmt.mesiDi(mesi), mesi < 1 ? 'crit' : (mesi < 3 ? 'att' : (mesi > 12 ? 'att' : 'ok')),
        'Liquidità ÷ spesa media mensile degli ultimi 6 mesi. Obiettivo 3–6 mesi; oltre 12 la liquidità è probabilmente eccessiva.'));
  } else {
    l.add(Indice('Fondo di emergenza', 'n.d.', 'info', 'Liquidità ÷ spesa media mensile degli ultimi 6 mesi. Obiettivo 3–6 mesi.'));
  }
  l.add(Indice('Autonomia finanziaria',
      cur.pnFin > 0 ? (sm > 0 ? Fmt.mesiDi(cur.pnFin / sm, decimali: 0) : 'n.d.') : 'n.s.',
      cur.pnFin > 0 ? 'info' : 'att',
      'Patrimonio netto ÷ spesa media mensile: per quanti mesi potresti vivere del tuo patrimonio. Non significativo se il patrimonio è negativo (es. mutuo appena acceso).'));
  if (serie.entrate12 > 0) {
    final x = cur.passivo / serie.entrate12;
    l.add(Indice('Debiti su reddito annuo', Fmt.volte(x), _basso(x, 1, 3),
        'Debito residuo ÷ entrate degli ultimi 12 mesi. Sotto 1× è contenuto, oltre 3× è impegnativo.'));
  } else {
    l.add(Indice('Debiti su reddito annuo', 'n.d.', 'info', 'Debito residuo ÷ entrate degli ultimi 12 mesi.'));
  }
  if (cur.pnFin > 0) {
    final x = cur.passivo / cur.pnFin;
    l.add(Indice('Leva finanziaria', Fmt.volte(x), _basso(x, 0.5, 1), 'Debiti ÷ patrimonio netto: quanto della tua ricchezza è finanziato da altri.'));
  } else {
    l.add(Indice('Leva finanziaria', 'n.s.', cur.passivo > 0 ? 'crit' : 'info', 'Debiti ÷ patrimonio netto: quanto della tua ricchezza è finanziato da altri.'));
  }
  l.add(Indice('Liquidità sull\'attivo', cur.attivo > 0 ? Fmt.pct(percentuale(cur.eLiq, cur.attivo)) : 'n.d.', 'info',
      'Quota di attivo immediatamente disponibile: troppo poca espone agli imprevisti, troppa rinuncia a rendimento.'));
  final baseInv = cur.iInv + cur.iBeni;
  if (baseInv > 0) {
    final r = percentuale(cur.rettInv, baseInv);
    l.add(Indice('Rendimento di investimenti e beni', '${r >= 0 ? '+' : ''}${Fmt.pct(r)}', r >= 0 ? 'ok' : 'att',
        'Variazioni di valore ÷ valore a inizio periodo. Registra gli aggiornamenti di valore toccando il conto.'));
  } else {
    l.add(Indice('Rendimento di investimenti e beni', 'n.d.', 'info', 'Variazioni di valore ÷ valore a inizio periodo.'));
  }
  if (prev.spese > 0) {
    final v = percentuale(cur.spese - prev.spese, prev.spese);
    l.add(Indice('Variazione delle spese', '${v >= 0 ? '+' : ''}${Fmt.pct(v)}', _basso(v, 0, 10), 'Rispetto al periodo precedente di pari durata.'));
  } else {
    l.add(Indice('Variazione delle spese', 'n.d.', 'info', 'Rispetto al periodo precedente di pari durata.'));
  }
  l.add(Indice('Spesa media giornaliera', Fmt.euro(cur.spese / (per.giorni < 1 ? 1 : per.giorni)), 'info',
      'Spese ÷ giorni ${per.corrente ? 'trascorsi ' : ''}del periodo.'));
  if (s.budget > 0 && gran == 'Mese') {
    final u = percentuale(cur.spese, s.budget);
    l.add(Indice('Utilizzo del budget', Fmt.pct(u), _basso(u, 85, 100), 'Spese del mese ÷ budget di ${Fmt.euro(s.budget)} impostato nel profilo.'));
  }
  return l;
}

/// Variazione percentuale rispetto al periodo precedente, oppure null se non calcolabile.
double? variazione(double ora, double prima) => prima.abs() < 0.005 ? null : (ora - prima) / prima.abs() * 100;

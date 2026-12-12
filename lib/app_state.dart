import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'csv.dart';
import 'format.dart';

const List<String> classiConto = ['Liquidità', 'Investimenti', 'Beni', 'Debiti'];
const List<String> classiCategoria = ['Entrata', 'Fissa', 'Variabile', 'Discrezionale'];
const Map<String, String> etichettaClasse = {
  'Entrata': 'Entrata',
  'Fissa': 'Spesa fissa',
  'Variabile': 'Spesa variabile',
  'Discrezionale': 'Spesa discrezionale',
};
const List<List<String>> categorieDefault = [
  ['Stipendio', 'Entrata'], ['Lavoro', 'Entrata'], ['Rendite', 'Entrata'], ['Altre entrate', 'Entrata'],
  ['Casa', 'Fissa'], ['Bollette', 'Fissa'], ['Abbonamenti', 'Fissa'], ['Assicurazioni', 'Fissa'],
  ['Spesa', 'Variabile'], ['Trasporti', 'Variabile'], ['Salute', 'Variabile'], ['Istruzione', 'Variabile'],
  ['Svago', 'Discrezionale'], ['Ristoranti', 'Discrezionale'], ['Shopping', 'Discrezionale'],
  ['Viaggi', 'Discrezionale'], ['Altro', 'Discrezionale'],
];
const List<String> coloriAvatar = ['Inchiostro', 'Oro', 'Salvia', 'Blu notte', 'Bordeaux', 'Grafite'];

int _seq = 0;
String nuovoId() => '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

class Movimento {
  Movimento({
    String? id,
    required this.descrizione,
    required this.importo,
    required this.categoria,
    required this.data,
    required this.tipo,
    this.note = '',
    required this.conto,
    this.contoDest = '',
  }) : id = id ?? nuovoId();

  String id;
  String descrizione;
  double importo; // positivo; per le rettifiche può essere negativo
  String categoria;
  DateTime data;
  String tipo; // Entrata, Uscita, Trasferimento, Rettifica
  String note;
  String conto;
  String contoDest;

  bool get entrata => tipo == 'Entrata';
  bool get uscita => tipo == 'Uscita';
  bool get trasferimento => tipo == 'Trasferimento';
  bool get rettifica => tipo == 'Rettifica';

  Movimento copia() => Movimento(
        id: id, descrizione: descrizione, importo: importo, categoria: categoria, data: data,
        tipo: tipo, note: note, conto: conto, contoDest: contoDest);

  Map<String, dynamic> toJson() => {
        'id': id, 'd': descrizione, 'i': importo, 'c': categoria, 'dt': iso(data),
        't': tipo, 'n': note, 'co': conto, 'cd': contoDest,
      };

  factory Movimento.fromJson(Map<String, dynamic> j) => Movimento(
        id: j['id'] as String?,
        descrizione: (j['d'] ?? '') as String,
        importo: ((j['i'] ?? 0) as num).toDouble(),
        categoria: (j['c'] ?? 'Altro') as String,
        data: leggiData((j['dt'] ?? '') as String) ?? soloData(DateTime.now()),
        tipo: (j['t'] ?? 'Uscita') as String,
        note: (j['n'] ?? '') as String,
        conto: (j['co'] ?? 'Conto corrente') as String,
        contoDest: (j['cd'] ?? '') as String,
      );

  /// Impronta usata per riconoscere i doppioni durante l'unione di un backup.
  String get firma =>
      '$descrizione|${importo.toStringAsFixed(2)}|$categoria|$tipo|${iso(data)}|$conto|$contoDest';
}

class Conto {
  Conto({required this.nome, required this.classe, this.iniziale = 0});
  String nome;
  String classe; // Liquidità, Investimenti, Beni, Debiti
  double iniziale; // per i debiti è negativo (importo dovuto)

  Map<String, dynamic> toJson() => {'n': nome, 'c': classe, 'i': iniziale};
  factory Conto.fromJson(Map<String, dynamic> j) => Conto(
      nome: j['n'] as String, classe: (j['c'] ?? 'Liquidità') as String, iniziale: ((j['i'] ?? 0) as num).toDouble());
}

class Categoria {
  Categoria(this.nome, this.classe);
  String nome;
  String classe; // Entrata, Fissa, Variabile, Discrezionale
  Map<String, dynamic> toJson() => {'n': nome, 'c': classe};
  factory Categoria.fromJson(Map<String, dynamic> j) => Categoria(j['n'] as String, (j['c'] ?? 'Variabile') as String);
}

class ContenutoBackup {
  ContenutoBackup({required this.data, required this.movimenti, required this.conti, required this.categorie, required this.impostazioni});
  final String data;
  final List<Movimento> movimenti;
  final List<Conto> conti;
  final List<Categoria> categorie;
  final Map<String, String> impostazioni;
}

class EsitoUnione {
  EsitoUnione(this.movimenti, this.doppioni, this.conti, this.categorie);
  final int movimenti, doppioni, conti, categorie;
}

class AppState extends ChangeNotifier {
  AppState({this.salvaSuDisco = true});

  final bool salvaSuDisco;
  final List<Movimento> movimenti = []; // ordinati per data crescente
  final List<Conto> conti = [];
  final List<Categoria> categorie = [];

  String tema = 'Chiaro';
  String dimTesto = 'Normale';
  String valuta = '€';
  bool privacy = false;
  String nome = '';
  String cognome = '';
  String saluto = '';
  String coloreAvatar = 'Inchiostro';
  double budget = 0;

  bool caricato = false;
  bool selezioneAttiva = false;
  VoidCallback? annullaSelezione;

  // ------------------------------------------------------------------ persistenza
  Future<File?> _file() async {
    if (!salvaSuDisco) return null;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/simple_wallet.json');
  }

  Future<void> carica() async {
    try {
      final f = await _file();
      if (f != null && await f.exists()) {
        final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        daJson(j);
      }
    } catch (e) {
      debugPrint('Errore di caricamento: $e');
    }
    _completaDefault();
    caricato = true;
    _sincronizzaFormato();
    notifyListeners();
  }

  void _completaDefault() {
    if (conti.isEmpty) {
      conti.addAll([Conto(nome: 'Conto corrente', classe: 'Liquidità'), Conto(nome: 'Contanti', classe: 'Liquidità')]);
    }
    if (categorie.isEmpty) {
      categorie.addAll(categorieDefault.map((c) => Categoria(c[0], c[1])));
    }
  }

  Map<String, dynamic> toJson() => {
        'versione': 5,
        'movimenti': movimenti.map((m) => m.toJson()).toList(),
        'conti': conti.map((c) => c.toJson()).toList(),
        'categorie': categorie.map((c) => c.toJson()).toList(),
        'impostazioni': {
          'tema': tema, 'dimTesto': dimTesto, 'valuta': valuta, 'privacy': privacy, 'nome': nome,
          'cognome': cognome, 'saluto': saluto, 'coloreAvatar': coloreAvatar, 'budget': budget,
        },
      };

  void daJson(Map<String, dynamic> j) {
    movimenti
      ..clear()
      ..addAll(((j['movimenti'] ?? []) as List).map((e) => Movimento.fromJson(e as Map<String, dynamic>)));
    _ordina();
    conti
      ..clear()
      ..addAll(((j['conti'] ?? []) as List).map((e) => Conto.fromJson(e as Map<String, dynamic>)));
    categorie
      ..clear()
      ..addAll(((j['categorie'] ?? []) as List).map((e) => Categoria.fromJson(e as Map<String, dynamic>)));
    final imp = (j['impostazioni'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    tema = (imp['tema'] ?? 'Chiaro') as String;
    dimTesto = (imp['dimTesto'] ?? 'Normale') as String;
    valuta = (imp['valuta'] ?? '€') as String;
    privacy = (imp['privacy'] ?? false) as bool;
    nome = (imp['nome'] ?? '') as String;
    cognome = (imp['cognome'] ?? '') as String;
    saluto = (imp['saluto'] ?? '') as String;
    coloreAvatar = (imp['coloreAvatar'] ?? 'Inchiostro') as String;
    budget = ((imp['budget'] ?? 0) as num).toDouble();
  }

  Future<void> _salva() async {
    try {
      final f = await _file();
      if (f == null) return;
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode(toJson()), flush: true);
      await tmp.rename(f.path);
    } catch (e) {
      debugPrint('Errore di salvataggio: $e');
    }
  }

  void _sincronizzaFormato() {
    Fmt.valuta = valuta;
    Fmt.privacy = privacy;
  }

  void _modificato() {
    _sincronizzaFormato();
    notifyListeners();
    _salva();
  }

  void setSelezioneAttiva(bool v) {
    if (selezioneAttiva == v) return;
    selezioneAttiva = v;
    notifyListeners();
  }

  // ------------------------------------------------------------------ impostazioni
  void aggiornaImpostazioni({
    String? tema, String? dimTesto, String? valuta, bool? privacy, String? nome, String? cognome,
    String? saluto, String? coloreAvatar, double? budget,
  }) {
    if (tema != null) this.tema = tema;
    if (dimTesto != null) this.dimTesto = dimTesto;
    if (valuta != null) this.valuta = valuta;
    if (privacy != null) this.privacy = privacy;
    if (nome != null) this.nome = nome;
    if (cognome != null) this.cognome = cognome;
    if (saluto != null) this.saluto = saluto;
    if (coloreAvatar != null) this.coloreAvatar = coloreAvatar;
    if (budget != null) this.budget = budget;
    _modificato();
  }

  double get scalaTesto {
    switch (dimTesto) {
      case 'Piccolo':
        return 0.9;
      case 'Grande':
        return 1.15;
      case 'Molto grande':
        return 1.3;
      default:
        return 1.0;
    }
  }

  String get iniziali {
    final a = nome.trim().isEmpty ? '' : nome.trim()[0].toUpperCase();
    final b = cognome.trim().isEmpty ? '' : cognome.trim()[0].toUpperCase();
    return (a + b).isEmpty ? '·' : a + b;
  }

  // ------------------------------------------------------------------ movimenti
  void _ordina() {
    // ordinamento stabile per data
    final indicizzati = movimenti.asMap().entries.toList()
      ..sort((x, y) {
        final c = chiaveData(x.value.data).compareTo(chiaveData(y.value.data));
        return c != 0 ? c : x.key.compareTo(y.key);
      });
    final ordinati = indicizzati.map((e) => e.value).toList();
    movimenti
      ..clear()
      ..addAll(ordinati);
  }

  void _inserisciOrdinato(Movimento m) {
    final k = chiaveData(m.data);
    var p = movimenti.length;
    for (var i = 0; i < movimenti.length; i++) {
      if (chiaveData(movimenti[i].data) > k) {
        p = i;
        break;
      }
    }
    movimenti.insert(p, m);
  }

  void salvaMovimento(Movimento m) {
    movimenti.removeWhere((x) => x.id == m.id);
    _inserisciOrdinato(m);
    _modificato();
  }

  void eliminaMovimenti(Set<String> ids) {
    movimenti.removeWhere((m) => ids.contains(m.id));
    _modificato();
  }

  void eliminaTuttiIMovimenti() {
    movimenti.clear();
    _modificato();
  }

  // ------------------------------------------------------------------ conti
  Conto? conto(String nome) {
    for (final c in conti) {
      if (c.nome == nome) return c;
    }
    return null;
  }

  String classeConto(String nome) => conto(nome)?.classe ?? 'Liquidità';

  bool nomeContoUsato(String nome, {String? tranne}) =>
      conti.any((c) => c.nome.toLowerCase() == nome.toLowerCase() && c.nome != tranne);

  double saldoConto(String nome) {
    final c = conto(nome);
    var s = c?.iniziale ?? 0;
    for (final m in movimenti) {
      if (m.conto == nome) s += (m.entrata || m.rettifica) ? m.importo : -m.importo;
      if (m.trasferimento && m.contoDest == nome) s += m.importo;
    }
    return s;
  }

  int movimentiDelConto(String nome) => movimenti.where((m) => m.conto == nome || m.contoDest == nome).length;

  void aggiungiConto(Conto c) {
    conti.add(c);
    _modificato();
  }

  /// Modifica un conto: rinomina nei movimenti e, se richiesto, registra
  /// un aggiornamento di valore per portare il saldo a [valoreAttuale] (con segno).
  void modificaConto(String vecchioNome, Conto nuovo, {double? valoreAttuale}) {
    final c = conto(vecchioNome);
    if (c == null) return;
    final saldoPrima = saldoConto(vecchioNome);
    final deltaIniziale = nuovo.iniziale - c.iniziale;
    if (vecchioNome != nuovo.nome) {
      for (final m in movimenti) {
        if (m.conto == vecchioNome) m.conto = nuovo.nome;
        if (m.contoDest == vecchioNome) m.contoDest = nuovo.nome;
      }
    }
    c
      ..nome = nuovo.nome
      ..classe = nuovo.classe
      ..iniziale = nuovo.iniziale;
    if (valoreAttuale != null) {
      final diff = valoreAttuale - (saldoPrima + deltaIniziale);
      if (diff.abs() >= 0.005) {
        _inserisciOrdinato(Movimento(
          descrizione: 'Aggiornamento di valore', importo: diff, categoria: 'Rivalutazione',
          data: soloData(DateTime.now()), tipo: 'Rettifica', conto: nuovo.nome));
      }
    }
    _modificato();
  }

  void eliminaConto(String nome) {
    conti.removeWhere((c) => c.nome == nome);
    _modificato();
  }

  // ------------------------------------------------------------------ categorie
  String classeCategoria(String nome) {
    for (final c in categorie) {
      if (c.nome == nome) return c.classe;
    }
    for (final c in categorieDefault) {
      if (c[0] == nome) return c[1];
    }
    return 'Variabile';
  }

  /// Classe di spesa di una categoria (una categoria di entrata usata per una spesa conta come variabile).
  String classeSpesa(String categoria) {
    final k = classeCategoria(categoria);
    return k == 'Entrata' ? 'Variabile' : k;
  }

  List<String> categoriePer(String tipo) {
    final entrata = tipo == 'Entrata';
    final l = categorie.where((c) => (c.classe == 'Entrata') == entrata).map((c) => c.nome).toList();
    if (l.isEmpty) l.add('Altro');
    return l;
  }

  String? aggiungiCategoria(String nome, String classe) {
    final n = nome.trim();
    if (n.isEmpty) return 'Scrivi il nome della categoria';
    if (categorie.any((c) => c.nome.toLowerCase() == n.toLowerCase())) return 'Questa categoria esiste già';
    categorie.add(Categoria(n, classe));
    _modificato();
    return null;
  }

  void cambiaClasseCategoria(String nome, String classe) {
    for (final c in categorie) {
      if (c.nome == nome) c.classe = classe;
    }
    _modificato();
  }

  void eliminaCategoria(String nome) {
    categorie.removeWhere((c) => c.nome == nome);
    _modificato();
  }

  // ------------------------------------------------------------------ backup (compatibile con la versione Kodular)
  String esportaBackup() {
    final righe = <List<String>>[
      ['SIMPLEWALLET_BACKUP', '1', iso(DateTime.now()), '${movimenti.length}'],
      ['IMP', 'tema', tema], ['IMP', 'dim_testo', dimTesto], ['IMP', 'valuta', valuta],
      ['IMP', 'privacy', privacy ? 'true' : 'false'], ['IMP', 'nome', nome], ['IMP', 'cognome', cognome],
      ['IMP', 'saluto', saluto], ['IMP', 'colore_avatar', coloreAvatar], ['IMP', 'budget', budget.toString()],
    ];
    for (final c in conti) {
      righe.add(['CONTO', c.nome, c.classe, c.iniziale.toString()]);
    }
    for (final c in categorie) {
      righe.add(['CAT', c.nome, c.classe]);
    }
    for (final m in movimenti) {
      righe.add(['MOV', m.descrizione, m.importo.toString(), m.categoria, dataBreve(m.data), m.tipo, m.note, iso(m.data), m.conto, m.contoDest]);
    }
    return scriviCsv(righe);
  }

  static double _numero(String s) => double.tryParse(s.trim()) ?? leggiImporto(s);

  /// Legge un file di backup. Restituisce null se il testo non è un backup di Simple Wallet.
  static ContenutoBackup? leggiBackup(String testo) {
    final t = testo.replaceFirst('﻿', '').trim();
    if (!t.contains('SIMPLEWALLET_BACKUP')) return null;
    final righe = leggiCsv(t);
    if (righe.isEmpty || righe.first.isEmpty || righe.first.first != 'SIMPLEWALLET_BACKUP') return null;
    final intestazione = righe.first;
    final data = intestazione.length >= 3 ? (leggiData(intestazione[2]) ?? DateTime.now()) : DateTime.now();
    final movs = <Movimento>[];
    final conti = <Conto>[];
    final cats = <Categoria>[];
    final imp = <String, String>{};
    for (final r in righe.skip(1)) {
      if (r.isEmpty) continue;
      switch (r[0]) {
        case 'MOV':
          if (r.length >= 10) {
            var tipo = r[5];
            if (tipo == 'Nuova Entrata') tipo = 'Entrata';
            if (tipo == 'Nuova Uscita') tipo = 'Uscita';
            if (!['Entrata', 'Uscita', 'Trasferimento', 'Rettifica'].contains(tipo)) tipo = 'Uscita';
            movs.add(Movimento(
              descrizione: r[1], importo: _numero(r[2]), categoria: r[3],
              data: leggiData(r[7]) ?? leggiData(r[4]) ?? soloData(DateTime.now()),
              tipo: tipo, note: r[6], conto: r[8].isEmpty ? 'Conto corrente' : r[8], contoDest: r[9]));
          }
          break;
        case 'CONTO':
          if (r.length >= 4) conti.add(Conto(nome: r[1], classe: r[2], iniziale: _numero(r[3])));
          break;
        case 'CAT':
          if (r.length >= 3) cats.add(Categoria(r[1], r[2]));
          break;
        case 'IMP':
          if (r.length >= 3) imp[r[1]] = r[2];
          break;
      }
    }
    return ContenutoBackup(data: dataBreve(data), movimenti: movs, conti: conti, categorie: cats, impostazioni: imp);
  }

  void ripristinaBackup(ContenutoBackup b) {
    movimenti
      ..clear()
      ..addAll(b.movimenti);
    _ordina();
    if (b.conti.isNotEmpty) {
      conti
        ..clear()
        ..addAll(b.conti);
    }
    if (b.categorie.isNotEmpty) {
      categorie
        ..clear()
        ..addAll(b.categorie);
    }
    final i = b.impostazioni;
    if (i['tema'] != null) tema = i['tema']!;
    if (i['dim_testo'] != null) dimTesto = i['dim_testo']!;
    if (i['valuta'] != null && i['valuta']!.isNotEmpty) valuta = i['valuta']!;
    if (i['privacy'] != null) privacy = i['privacy'] == 'true';
    if (i['nome'] != null) nome = i['nome']!;
    if (i['cognome'] != null) cognome = i['cognome']!;
    if (i['saluto'] != null) saluto = i['saluto']!;
    if (i['colore_avatar'] != null) coloreAvatar = i['colore_avatar']!;
    if (i['budget'] != null) budget = _numero(i['budget']!);
    _completaDefault();
    _modificato();
  }

  EsitoUnione unisciBackup(ContenutoBackup b) {
    var nc = 0, nk = 0, nm = 0, dup = 0;
    for (final c in b.conti) {
      if (!nomeContoUsato(c.nome)) {
        conti.add(c);
        nc++;
      }
    }
    for (final c in b.categorie) {
      if (!categorie.any((x) => x.nome.toLowerCase() == c.nome.toLowerCase())) {
        categorie.add(c);
        nk++;
      }
    }
    final firme = movimenti.map((m) => m.firma).toSet();
    for (final m in b.movimenti) {
      if (firme.contains(m.firma)) {
        dup++;
      } else {
        _inserisciOrdinato(m);
        firme.add(m.firma);
        nm++;
      }
    }
    _modificato();
    return EsitoUnione(nm, dup, nc, nk);
  }

  /// CSV per Excel in italiano: separatore ";" e virgola decimale.
  String esportaCsvExcel(List<Movimento> elenco) {
    final righe = <List<String>>[
      ['Data', 'Tipo', 'Descrizione', 'Categoria', 'Classe', 'Conto', 'Conto destinazione', 'Importo', 'Note'],
    ];
    for (final m in elenco) {
      final classe = m.entrata ? 'Entrata' : (m.uscita ? etichettaClasse[classeSpesa(m.categoria)]! : '');
      final imp = m.uscita ? -m.importo : m.importo;
      righe.add([dataBreve(m.data), m.tipo, m.descrizione, m.categoria, classe, m.conto, m.contoDest,
        imp.toStringAsFixed(2).replaceAll('.', ','), m.note]);
    }
    return '﻿${scriviCsv(righe, separatore: ';', virgoletteSempre: false)}';
  }
}

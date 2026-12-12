// Formattazione di importi, percentuali e date in stile italiano.

const List<String> mesi = [
  'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno',
  'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre'
];
const List<String> giorniSettimana = [
  'lunedì', 'martedì', 'mercoledì', 'giovedì', 'venerdì', 'sabato', 'domenica'
];

String due(int n) => n.toString().padLeft(2, '0');

/// Data in formato aaaa-mm-gg.
String iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${due(d.month)}-${due(d.day)}';

/// Legge una data aaaa-mm-gg (oppure gg/mm/aaaa). Se non è valida restituisce null.
DateTime? leggiData(String s) {
  final t = s.trim();
  try {
    if (t.contains('-')) {
      final p = t.split('-');
      return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2].substring(0, 2)));
    }
    if (t.contains('/')) {
      final p = t.split('/');
      return DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
    }
  } catch (_) {}
  return null;
}

String dataBreve(DateTime d) => '${due(d.day)}/${due(d.month)}/${d.year}';
String meseBreve(DateTime d) => mesi[d.month - 1].substring(0, 3);
String meseAnno(DateTime d) => '${mesi[d.month - 1]} ${d.year}';
String dataLunga(DateTime d) => '${d.day} ${mesi[d.month - 1]} ${d.year}';
String giornoEsteso(DateTime d) => '${giorniSettimana[d.weekday - 1]} ${d.day} ${mesi[d.month - 1]}';

DateTime soloData(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime ultimoGiorno(int anno, int mese) => DateTime(anno, mese + 1, 0);

/// Chiave numerica di una data (aaaammgg) per confronti veloci.
int chiaveData(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

String raggruppa(String cifre) {
  final b = StringBuffer();
  for (var i = 0; i < cifre.length; i++) {
    if (i > 0 && (cifre.length - i) % 3 == 0) b.write('.');
    b.write(cifre[i]);
  }
  return b.toString();
}

class Fmt {
  static String valuta = '€';
  static bool privacy = false;

  /// "€ 1.234,56" e "−€ 1.234,56".
  static String euro(double v, {bool segno = false}) {
    if (privacy) return '$valuta ••••';
    final neg = v <= -0.005;
    final parti = v.abs().toStringAsFixed(2).split('.');
    final prefisso = neg ? '−' : (segno && v >= 0.005 ? '+' : '');
    return '$prefisso$valuta ${raggruppa(parti[0])},${parti[1]}';
  }

  /// Importo senza valuta, per i campi di testo: "1234,56".
  static String campo(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

  static String pct(double x, {int decimali = 1}) => '${x.toStringAsFixed(decimali).replaceAll('.', ',')}%';

  static String volte(double x) => '${x.toStringAsFixed(2).replaceAll('.', ',')}×';

  static String mesiDi(double x, {int decimali = 1}) => '${x.toStringAsFixed(decimali).replaceAll('.', ',')} mesi';
}

/// Converte un importo scritto all'italiana ("1.250,50", "12,5", "12.50", "-80") in numero.
double leggiImporto(String s) {
  var r = s.trim().replaceAll('−', '-').replaceAll(' ', '').replaceAll('€', '');
  if (r.contains(',')) {
    r = r.replaceAll('.', '').replaceAll(',', '.');
  } else {
    final parti = r.split('.');
    if (parti.length > 1 && parti.last.length == 3) r = r.replaceAll('.', '');
  }
  return double.tryParse(r) ?? 0;
}

double percentuale(double x, double tot) => tot.abs() > 0.004 ? x / tot * 100 : 0;

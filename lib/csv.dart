// Lettura e scrittura CSV (RFC 4180), compatibile con il backup di Kodular.

String scriviCsv(List<List<String>> righe, {String separatore = ',', bool virgoletteSempre = true}) {
  final b = StringBuffer();
  for (final riga in righe) {
    for (var i = 0; i < riga.length; i++) {
      if (i > 0) b.write(separatore);
      b.write(campoCsv(riga[i], separatore: separatore, virgoletteSempre: virgoletteSempre));
    }
    b.write('\r\n');
  }
  return b.toString();
}

String campoCsv(String v, {String separatore = ',', bool virgoletteSempre = true}) {
  final serve = virgoletteSempre || v.contains(separatore) || v.contains('"') || v.contains('\n') || v.contains('\r');
  return serve ? '"${v.replaceAll('"', '""')}"' : v;
}

List<List<String>> leggiCsv(String testo, {String separatore = ','}) {
  final righe = <List<String>>[];
  var riga = <String>[];
  final campo = StringBuffer();
  var tra = false;
  var i = 0;
  while (i < testo.length) {
    final c = testo[i];
    if (tra) {
      if (c == '"') {
        if (i + 1 < testo.length && testo[i + 1] == '"') {
          campo.write('"');
          i++;
        } else {
          tra = false;
        }
      } else {
        campo.write(c);
      }
    } else {
      if (c == '"') {
        tra = true;
      } else if (c == separatore) {
        riga.add(campo.toString());
        campo.clear();
      } else if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < testo.length && testo[i + 1] == '\n') i++;
        riga.add(campo.toString());
        campo.clear();
        if (!(riga.length == 1 && riga[0].isEmpty)) righe.add(riga);
        riga = <String>[];
      } else {
        campo.write(c);
      }
    }
    i++;
  }
  if (campo.isNotEmpty || riga.isNotEmpty) {
    riga.add(campo.toString());
    if (!(riga.length == 1 && riga[0].isEmpty)) righe.add(riga);
  }
  return righe;
}

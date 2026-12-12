import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';

String _orario() {
  final n = DateTime.now();
  return '${iso(n)}_${due(n.hour)}${due(n.minute)}${due(n.second)}';
}

/// Chiede se salvare il file sul telefono o condividerlo, poi esegue.
Future<void> esportaFile(BuildContext context, {required String nomeFile, required String contenuto, required String messaggio}) async {
  final p = Palette.of(context);
  final scelta = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: p.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(messaggio, style: stileSerif(22, p.testo)),
          const SizedBox(height: 4),
          Text(nomeFile, style: TextStyle(fontSize: 12, color: p.sub)),
          const SizedBox(height: 18),
          Pillola(testo: 'Salva nel telefono', icona: Icons.download_outlined, primario: true, onTap: () => Navigator.pop(ctx, 'salva')),
          const SizedBox(height: 10),
          Pillola(testo: 'Condividi (Drive, email, WhatsApp…)', icona: Icons.ios_share, onTap: () => Navigator.pop(ctx, 'condividi')),
        ]),
      ),
    ),
  );
  if (scelta == null || !context.mounted) return;
  final bytes = Uint8List.fromList(utf8.encode(contenuto));
  try {
    if (scelta == 'salva') {
      final percorso = await FilePicker.platform.saveFile(dialogTitle: 'Salva file', fileName: nomeFile, bytes: bytes);
      if (percorso != null && context.mounted) avviso(context, 'File salvato');
    } else {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/$nomeFile');
      await f.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'text/csv')], subject: nomeFile));
    }
  } catch (e) {
    if (context.mounted) avviso(context, 'Impossibile esportare il file: $e');
  }
}

Future<void> esportaCsvMovimenti(BuildContext context, List<Movimento> elenco, String prefisso) async {
  final s = AppScope.read(context);
  if (elenco.isEmpty) {
    avviso(context, 'Nessun movimento da esportare');
    return;
  }
  await esportaFile(
    context,
    nomeFile: '${prefisso}_${_orario()}.csv',
    contenuto: s.esportaCsvExcel(elenco),
    messaggio: elenco.length == 1 ? '1 movimento esportato' : '${elenco.length} movimenti esportati',
  );
}

Future<void> esportaBackup(BuildContext context) async {
  final s = AppScope.read(context);
  await esportaFile(context, nomeFile: 'SimpleWallet_backup_${_orario()}.csv', contenuto: s.esportaBackup(), messaggio: 'Backup pronto');
}

/// Sceglie un file di backup dal telefono e lo importa.
Future<void> importaBackupDaFile(BuildContext context) async {
  try {
    final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (r == null || r.files.isEmpty || !context.mounted) return;
    final f = r.files.single;
    var dati = f.bytes;
    if (dati == null && f.path != null) dati = await File(f.path!).readAsBytes();
    if (dati == null) {
      if (context.mounted) avviso(context, 'Impossibile leggere il file');
      return;
    }
    if (!context.mounted) return;
    await importaTesto(context, utf8.decode(dati, allowMalformed: true));
  } catch (e) {
    if (context.mounted) avviso(context, 'Impossibile leggere il file: $e');
  }
}

/// Alternativa: incolla il contenuto del backup.
Future<void> importaIncollando(BuildContext context) async {
  final p = Palette.of(context);
  final c = TextEditingController();
  final testo = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.card,
      title: Text('Incolla il backup', style: stileSerif(21, p.testo)),
      content: SizedBox(
        width: 400,
        child: CampoTesto(controller: c, suggerimento: 'Incolla qui il contenuto del file di backup', righe: 8),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Annulla', style: TextStyle(color: p.sub))),
        TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text('Leggi', style: TextStyle(color: p.testo, fontWeight: FontWeight.w700))),
      ],
    ),
  );
  c.dispose();
  if (testo == null || !context.mounted) return;
  await importaTesto(context, testo);
}

Future<void> importaTesto(BuildContext context, String testo) async {
  final s = AppScope.read(context);
  final p = Palette.of(context);
  final b = AppState.leggiBackup(testo);
  if (b == null) {
    avviso(context, 'Questo non sembra un backup di Simple Wallet');
    return;
  }
  final scelta = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: p.card,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Importa backup', style: stileSerif(24, p.testo)),
          const SizedBox(height: 10),
          TestoMarcato('Backup del **${b.data}**\n${b.movimenti.length} movimenti  ·  ${b.conti.length} conti  ·  ${b.categorie.length} categorie',
              stile: TextStyle(fontSize: 14, color: p.testo, height: 1.4)),
          const SizedBox(height: 4),
          Text('Sul telefono ora: ${s.movimenti.length} movimenti, ${s.conti.length} conti.', style: TextStyle(fontSize: 12, color: p.sub)),
          const SizedBox(height: 18),
          Pillola(testo: 'Sostituisci tutti i dati', primario: true, onTap: () => Navigator.pop(ctx, 'sostituisci')),
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 14),
            child: Text('Cancella i dati attuali e ripristina quelli del backup, compresi profilo e impostazioni.',
                style: TextStyle(fontSize: 11.5, color: p.sub)),
          ),
          Pillola(testo: 'Aggiungi ai dati attuali', onTap: () => Navigator.pop(ctx, 'aggiungi')),
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text('Aggiunge i movimenti mancanti (salta i doppioni) e i conti e le categorie che non hai. Profilo e impostazioni restano i tuoi.',
                style: TextStyle(fontSize: 11.5, color: p.sub)),
          ),
          Center(child: TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Annulla', style: TextStyle(color: p.sub)))),
        ]),
      ),
    ),
  );
  if (scelta == null || !context.mounted) return;
  if (scelta == 'sostituisci') {
    final ok = await conferma(context,
        titolo: 'Sostituisci i dati',
        messaggio: 'I dati attuali (${s.movimenti.length} movimenti) verranno sostituiti da quelli del backup (${b.movimenti.length} movimenti). Continuare?',
        ok: 'Sostituisci');
    if (!ok || !context.mounted) return;
    s.ripristinaBackup(b);
    avviso(context, 'Backup ripristinato: ${s.movimenti.length} movimenti');
  } else {
    final e = s.unisciBackup(b);
    avviso(context, 'Aggiunti ${e.movimenti} movimenti (${e.doppioni} già presenti), ${e.conti} conti e ${e.categorie} categorie');
  }
}

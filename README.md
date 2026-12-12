# Simple Wallet

App Android per gestire e analizzare le finanze personali: movimenti, conti, patrimonio e analisi finanziaria
(conto economico riclassificato, stato patrimoniale, rendiconto finanziario, indici di salute finanziaria).

Scritta in **Flutter**: il codice è tuo, è gratuito e non dipende da nessuna piattaforma.

## Come ottenere l'app (senza installare niente sul computer)

1. Crea un account gratuito su [github.com](https://github.com).
2. In alto a destra: **+ → New repository**.
   - Nome: `simple-wallet`
   - Scegli **Public** se vuoi che chiunque possa scaricare l'app (il codice sarà visibile), oppure **Private**.
   - Spunta **Add a README file** e premi **Create repository**.
3. Nel repository: **Add file → Upload files**. Trascina **tutto il contenuto** della cartella del progetto
   (comprese le cartelle `.github`, `ci`, `lib`, `test`, `assets`) e premi **Commit changes**.
   - La cartella `.github` è "nascosta": se non la vedi, attiva la visualizzazione dei file nascosti
     (Windows: Esplora file → Visualizza → Elementi nascosti; Mac: Cmd + Maiusc + .).
4. Apri la scheda **Actions**: parte da sola la compilazione "Compila Simple Wallet" (circa 8–10 minuti).
5. Quando è verde, vai su **Releases** (colonna a destra della pagina del repository): trovi **SimpleWallet.apk**.
   Aprilo dal telefono, consenti l'installazione da questa fonte e installa.

Ogni volta che modifichi un file e fai "Commit", GitHub compila una nuova versione e la pubblica nelle Releases.
Il link della pagina Releases è quello da condividere per far scaricare l'app.

## Aggiornamenti

L'app è firmata sempre con la stessa chiave (`ci/debug.keystore`), quindi ogni nuova versione si installa
sopra la precedente **senza perdere i dati**. Prima di pubblicare sul Play Store verrà creata una chiave definitiva.

## Passare dalla versione Kodular

Nella versione Kodular: Impostazioni → **Esporta backup**. In questa app: Impostazioni → **Importa backup**
→ **Sostituisci tutti i dati**. Il formato del backup è lo stesso.

## Struttura del codice

| File | Contenuto |
| --- | --- |
| `lib/app_state.dart` | Dati (movimenti, conti, categorie, impostazioni), salvataggio, backup e CSV |
| `lib/engine.dart` | Motore di analisi: conto economico, saldi, flussi, serie a 12 mesi, commento, indici |
| `lib/format.dart` | Importi, percentuali e date in italiano |
| `lib/theme.dart`, `lib/widgets.dart` | Stile grafico e componenti |
| `lib/screens/` | Le schermate |
| `test/` | Test automatici eseguiti a ogni compilazione |
| `.github/workflows/build.yml` | Compilazione automatica dell'APK |

## Compilare sul proprio computer (facoltativo)

Con Flutter e Android Studio installati:

```
flutter create --platforms=android --org it.simplewallet --project-name simple_wallet .
flutter pub get
dart run flutter_launcher_icons
flutter run
```

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'screens/analysis_screen.dart';
import 'screens/home_screen.dart';
import 'screens/movements_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/wealth_screen.dart';
import 'theme.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  state.carica();
  runApp(SimpleWalletApp(state: state));
}

class SimpleWalletApp extends StatelessWidget {
  const SimpleWalletApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final scuro = state.tema == 'Scuro';
          return MaterialApp(
            title: 'Simple Wallet',
            debugShowCheckedModeBanner: false,
            theme: costruisciTema(Brightness.light),
            darkTheme: costruisciTema(Brightness.dark),
            themeMode: state.tema == 'Sistema' ? ThemeMode.system : (scuro ? ThemeMode.dark : ThemeMode.light),
            locale: const Locale('it'),
            supportedLocales: const [Locale('it')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(textScaler: TextScaler.linear(state.scalaTesto)),
                child: child ?? const SizedBox(),
              );
            },
            home: const SchermataPrincipale(),
          );
        },
      ),
    );
  }
}

class SchermataPrincipale extends StatefulWidget {
  const SchermataPrincipale({super.key});
  @override
  State<SchermataPrincipale> createState() => _SchermataPrincipaleState();
}

class _SchermataPrincipaleState extends State<SchermataPrincipale> {
  int scheda = 0;

  void vai(int i) {
    final s = AppScope.read(context);
    if (s.selezioneAttiva) s.annullaSelezione?.call();
    setState(() => scheda = i);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = Palette.of(context);
    final scuro = Theme.of(context).brightness == Brightness.dark;
    if (!s.caricato) {
      return Scaffold(body: Center(child: CircularProgressIndicator(color: p.oro)));
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (scuro ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
          statusBarColor: Colors.transparent, systemNavigationBarColor: p.card,
          systemNavigationBarIconBrightness: scuro ? Brightness.light : Brightness.dark),
      child: PopScope(
        canPop: scheda == 0 && !s.selezioneAttiva,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (s.selezioneAttiva) {
            s.annullaSelezione?.call();
          } else if (scheda != 0) {
            setState(() => scheda = 0);
          }
        },
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: IndexedStack(index: scheda, children: [
              SchermataHome(onAnalisi: () => vai(3), onMovimenti: () => vai(1)),
              const SchermataMovimenti(),
              const SchermataPatrimonio(),
              const SchermataAnalisi(),
              const SchermataImpostazioni(),
            ]),
          ),
          bottomNavigationBar: s.selezioneAttiva ? null : _BarraNavigazione(attiva: scheda, onTap: vai),
        ),
      ),
    );
  }
}

class _BarraNavigazione extends StatelessWidget {
  const _BarraNavigazione({required this.attiva, required this.onTap});
  final int attiva;
  final ValueChanged<int> onTap;

  static const voci = [
    (Icons.home_outlined, Icons.home, 'Home'),
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Movimenti'),
    (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, 'Patrimonio'),
    (Icons.insights_outlined, Icons.insights, 'Analisi'),
    (Icons.settings_outlined, Icons.settings, 'Impostazioni'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      decoration: BoxDecoration(color: p.card, border: Border(top: BorderSide(color: p.bordo))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: [
            for (var i = 0; i < voci.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(i == attiva ? voci[i].$2 : voci[i].$1, size: 23, color: i == attiva ? p.testo : p.sub),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(voci[i].$3, style: TextStyle(fontSize: 10.5, color: i == attiva ? p.testo : p.sub,
                          fontWeight: i == attiva ? FontWeight.w700 : FontWeight.w500)),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

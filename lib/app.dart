import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/barreiras360_provedor.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/provedores/ingressos_provedor.dart';
import 'package:afest/provedores/servicos_provedor.dart';
import 'package:afest/provedores/tema_provedor.dart';
import 'package:afest/router.dart';

class AfestApp extends StatelessWidget {
  const AfestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TemaProvedor()),
        ChangeNotifierProvider(create: (_) => AuthProvedor()..init()),
        ChangeNotifierProvider(create: (_) => ConteudoProvedor()),
        ChangeNotifierProvider(create: (_) => Barreiras360Provedor()),
        ChangeNotifierProvider(create: (_) => ServicosProvedor()),
        ChangeNotifierProvider(create: (_) => IngressosProvedor()),
      ],
      child: const _AppMaterial(),
    );
  }
}

class _AppMaterial extends StatelessWidget {
  const _AppMaterial();

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<TemaProvedor>();
    return MaterialApp.router(
      title: 'Afest',
      debugShowCheckedModeBanner: false,
      theme: AfestTema.tema(false),
      darkTheme: AfestTema.tema(true),
      themeMode: tema.modoNoturno ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}

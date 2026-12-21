import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:afest/app.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/preferencias.dart';
import 'package:afest/core/supabase_config.dart';
import 'package:afest/core/tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await AppPreferencias.init();
  await AppPreferencias.garantirCidadePadrao();

  final erros = SupabaseConfig.validarConfiguracao();
  if (erros.isNotEmpty) {
    runApp(_TelaErroConfig(erros: erros));
    return;
  }

  runApp(const _BootApp());
}

class _BootApp extends StatefulWidget {
  const _BootApp();

  @override
  State<_BootApp> createState() => _BootAppState();
}

class _BootAppState extends State<_BootApp> {
  bool _pronto = false;
  Object? _falha;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      ).timeout(SupabaseConfig.inicializacaoTimeout);
      if (!mounted) return;
      setState(() => _pronto = true);
    } catch (e, stack) {
      AppLog.erro('supabase_init', e, {'stack': stack.toString()});
      if (!mounted) return;
      setState(() => _falha = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_falha != null) {
      return _TelaErroConfig(
        erros: const [
          'Não foi possível conectar ao Supabase. Verifique a rede e a chave pública.',
        ],
        detalhe: _falha.runtimeType.toString(),
      );
    }
    if (_pronto) return const AfestApp();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AfestCores.bgDark,
        body: Container(
          decoration: const BoxDecoration(
            gradient: AfestGradientes.fundoEscuro,
          ),
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      gradient: AfestGradientes.primario,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AfestCores.primary.withValues(alpha: 0.5),
                          blurRadius: 30,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.celebration_rounded,
                      color: Colors.white,
                      size: 52,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    Constantes.appName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sua festa, sua vibe.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TelaErroConfig extends StatelessWidget {
  final List<String> erros;
  final String? detalhe;

  const _TelaErroConfig({required this.erros, this.detalhe});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AfestTema.tema(true),
      home: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: AfestGradientes.fundoEscuro,
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.settings_suggest_rounded,
                        size: 54,
                        color: AfestCores.primary,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Configuração necessária',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'O Afest 1.0 não conseguiu conectar ao backend. Nenhum dado fictício será exibido.',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 18),
                      ...erros.map(
                        (erro) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AfestCores.danger,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  erro,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (detalhe != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Detalhe técnico: $detalhe',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'flutter run --dart-define-from-file=env.json\nProjeto: ${SupabaseConfig.projectId}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

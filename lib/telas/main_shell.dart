import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/provedores/ingressos_provedor.dart';
import 'package:afest/telas/barreiras360_tab.dart';
import 'package:afest/telas/home_tab.dart';
import 'package:afest/telas/ingressos_tab.dart';
import 'package:afest/telas/perfil_tab.dart';
import 'package:afest/telas/servicos_tab.dart';
import 'package:afest/widgets/nav_curvo.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _indice;
  late final List<Widget> _paginas;

  @override
  void initState() {
    super.initState();
    _indice = widget.initialIndex.clamp(0, 4);
    _paginas = [
      HomeTab(
        onVerTodos: () => _trocarTab(1),
        onAbrirPerfil: () => _trocarTab(4),
      ),
      const Barreiras360Tab(),
      const ServicosTab(),
      IngressosTab(onExplorar: () => _trocarTab(0)),
      PerfilTab(onAbrirIngressos: () => _trocarTab(3)),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ConteudoProvedor>().carregar(forcar: true);
      context.read<IngressosProvedor>().carregar(forcar: true);
    });
  }

  void _trocarTab(int indice) {
    setState(() => _indice = indice);
    if (indice == 3) {
      context.read<IngressosProvedor>().carregar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _indice,
        children: List.generate(
          _paginas.length,
          (i) => HeroMode(enabled: i == _indice, child: _paginas[i]),
        ),
      ),
      bottomNavigationBar: NavCurvo(indice: _indice, onTap: _trocarTab),
    );
  }
}

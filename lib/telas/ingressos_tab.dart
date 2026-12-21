import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/ingresso_model.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/ingressos_provedor.dart';
import 'package:afest/widgets/botao_gradiente.dart';
import 'package:afest/widgets/cartao_ingresso.dart';

class IngressosTab extends StatefulWidget {
  final VoidCallback onExplorar;

  const IngressosTab({super.key, required this.onExplorar});

  @override
  State<IngressosTab> createState() => _IngressosTabState();
}

class _IngressosTabState extends State<IngressosTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  int _indice = 0;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) {
        setState(() => _indice = _tabs.index);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<IngressosProvedor>().carregar(forcar: true);
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _mostrarQr(IngressoModel ingresso) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final codigo = ingresso.qrCode ?? '';
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Seu ingresso',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  ingresso.eventoNome ?? 'Evento',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${ingresso.tipo} • ${ingresso.dataEvento ?? ''}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AfestCores.mutedDark
                        : AfestCores.mutedLight,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: codigo.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'QR Code ainda não disponível.',
                            style: TextStyle(color: Colors.black54),
                          ),
                        )
                      : QrImageView(
                          data: codigo,
                          version: QrVersions.auto,
                          size: 230,
                          backgroundColor: Colors.white,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Colors.black,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Colors.black,
                          ),
                        ),
                ),
                if (codigo.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    codigo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: codigo));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Código copiado.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copiar código'),
                  ),
                ],
                const SizedBox(height: 6),
                const Text(
                  'Apresente este QR Code no check-in do evento.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (auth.inicializando) {
      return Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (auth.usuarioAtual == null) {
      return _IngressosVisitante(
        escuro: escuro,
        onExplorar: widget.onExplorar,
      );
    }
    final provedor = context.watch<IngressosProvedor>();
    final listas = [provedor.ativos, provedor.usados, provedor.cancelados];
    final visiveis = listas[_indice];

    return Container(
      decoration: BoxDecoration(
        gradient: escuro
            ? AfestGradientes.fundoEscuro
            : AfestGradientes.fundoClaro,
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Meus ingressos',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: escuro ? Colors.white : AfestCores.textLight,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Seus acessos, na palma da mão.',
                          style: TextStyle(
                            fontSize: 12,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => provedor.carregar(forcar: true),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: escuro
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: escuro
                      ? AfestCores.borderDark
                      : AfestCores.borderLight,
                ),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(
                  gradient: AfestGradientes.primario,
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: escuro
                    ? AfestCores.mutedDark
                    : AfestCores.mutedLight,
                labelStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
                tabs: [
                  Tab(text: 'Ativos (${provedor.ativos.length})'),
                  Tab(text: 'Usados (${provedor.usados.length})'),
                  Tab(text: 'Cancelados (${provedor.cancelados.length})'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provedor.carregar(forcar: true),
                child: provedor.carregando && provedor.ingressos.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : visiveis.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(30, 60, 30, 140),
                        children: [
                          Icon(
                            Icons.confirmation_number_outlined,
                            size: 70,
                            color: escuro
                                ? AfestCores.borderDark
                                : AfestCores.borderLight,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Nenhum ingresso por aqui',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            provedor.erro ??
                                'Quando você garantir um evento, seu passe digital aparece aqui.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Center(
                            child: ElevatedButton.icon(
                              onPressed: widget.onExplorar,
                              icon: const Icon(Icons.explore_rounded),
                              label: const Text('Explorar eventos'),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 8, bottom: 130),
                        itemCount: visiveis.length,
                        itemBuilder: (context, index) {
                          final ingresso = visiveis[index];
                          return CartaoIngresso(
                            ingresso: ingresso,
                            onTap: () => _mostrarQr(ingresso),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IngressosVisitante extends StatelessWidget {
  final bool escuro;
  final VoidCallback onExplorar;

  const _IngressosVisitante({
    required this.escuro,
    required this.onExplorar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: escuro
            ? AfestGradientes.fundoEscuro
            : AfestGradientes.fundoClaro,
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 140),
          children: [
            Text(
              'Meus ingressos',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: escuro ? Colors.white : AfestCores.textLight,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Seus acessos, na palma da mão.',
              style: TextStyle(
                fontSize: 12,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            ),
            const SizedBox(height: 60),
            Icon(
              Icons.confirmation_number_outlined,
              size: 74,
              color: AfestCores.primary.withValues(alpha: 0.85),
            ),
            const SizedBox(height: 16),
            const Text(
              'Seus ingressos ficam aqui',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Entre ou crie sua conta para comprar e acessar seus ingressos digitais.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            ),
            const SizedBox(height: 24),
            BotaoGradiente(
              texto: 'Entrar',
              icone: Icons.login_rounded,
              onPressed: () =>
                  context.push(rotaLogin(redirect: '/meus-ingressos')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () =>
                  context.push(rotaCadastro(redirect: '/meus-ingressos')),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Criar uma conta'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onExplorar,
              icon: const Icon(Icons.explore_rounded, size: 18),
              label: const Text('Explorar eventos sem conta'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/repositorios/checkin_repositorio.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/ingresso_repositorio.dart';
import 'package:afest/dados/repositorios/pedido_repositorio.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';

class PainelOrganizadorScreen extends StatefulWidget {
  const PainelOrganizadorScreen({super.key});

  @override
  State<PainelOrganizadorScreen> createState() =>
      _PainelOrganizadorScreenState();
}

class _PainelOrganizadorScreenState extends State<PainelOrganizadorScreen> {
  final EventoRepositorio _repo = EventoRepositorio();
  final IngressoRepositorio _ingressoRepo = IngressoRepositorio();
  final PedidoRepositorio _pedidoRepo = PedidoRepositorio();
  final CheckinRepositorio _checkinRepo = CheckinRepositorio();
  final UsuarioRepositorio _usuarioRepo = UsuarioRepositorio();
  final CidadeRepositorio _cidadeRepo = CidadeRepositorio();
  Map<String, dynamic> _dashboard = {};
  List<EventoModel> _eventos = [];
  List<CidadeModel> _cidades = [];
  bool _carregando = true;
  String? _erro;
  int _periodoDias = 30;
  String _cidadeFiltro = 'Todas';

  @override
  void initState() {
    super.initState();
    _carregar();
    _carregarCidades();
  }

  Future<void> _carregarCidades() async {
    try {
      final cidades = await _cidadeRepo.listarAtivas();
      if (!mounted) return;
      setState(() => _cidades = cidades);
    } catch (_) {}
  }

  Future<void> _carregar() async {
    final auth = context.read<AuthProvedor>();
    final uid = auth.usuarioAtual?.id;
    if (uid == null) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final todos = auth.isAdmin
          ? await _repo.listarTodos()
          : await _repo.listarPorOrganizador(uid);
      final eventos = todos
          .where((evento) {
            if (_cidadeFiltro == 'Todas') return true;
            return Constantes.normalizarCidade(evento.cidade) ==
                Constantes.normalizarCidade(_cidadeFiltro);
          })
          .toList();
      final ids = eventos.map((e) => e.id).whereType<String>().toSet();
      final limite = _periodoDias == 0
          ? null
          : agoraBrasilia().subtract(Duration(days: _periodoDias));
      bool noPeriodo(String? iso) {
        if (limite == null || iso == null || iso.isEmpty) return true;
        final data = DateTime.tryParse(iso);
        return data == null || !data.isBefore(limite);
      }

      final ingressos = (await _ingressoRepo.listarTodos())
          .where(
            (item) =>
                ids.contains(item.eventoId) &&
                noPeriodo(item.compradoEm) &&
                (item.status == 'ativo' || item.status == 'usado'),
          )
          .toList();
      final pedidos = (await _pedidoRepo.listarTodos(limite: 1000))
          .where(
            (pedido) =>
                ids.contains(pedido.eventoId) && noPeriodo(pedido.criadoEm),
          )
          .toList();
      final checkins = (await _checkinRepo.listarTodos())
          .where(
            (item) =>
                ids.contains(item.eventoId) &&
                noPeriodo(item.checkedEm) &&
                item.resultado == 'aprovado',
          )
          .toList();

      final organizadores = auth.isAdmin
          ? (await _usuarioRepo.listarPorCargo('organizador')).length
          : 0;
      final usuarios = auth.isAdmin
          ? (await _usuarioRepo.listarTodos()).length
          : 0;
      final agora = agoraBrasilia();
      final receita = pedidos
          .where((pedido) => pedido.status == 'pago')
          .fold<double>(0, (soma, pedido) => soma + pedido.valorTotal);
      final dashboard = <String, dynamic>{
        'eventos': eventos.length,
        'eventos_publicados': eventos
            .where((e) => e.status == 'publicado')
            .length,
        'eventos_pendentes': eventos
            .where((e) => e.status == 'pendente')
            .length,
        'eventos_recusados': eventos
            .where((e) => e.status == 'recusado')
            .length,
        'eventos_proximos': eventos
            .where((e) => e.dataInicio?.isAfter(agora) ?? false)
            .length,
        'ingressos_vendidos': ingressos.length,
        'ingressos_gratuitos': ingressos
            .where((i) => (i.preco ?? 0) <= 0)
            .length,
        'receita_total': receita,
        'checkins': checkins.length,
        'organizadores': organizadores,
        'usuarios': usuarios,
      };
      if (!mounted) return;
      setState(() {
        _dashboard = dashboard;
        _eventos = eventos;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o painel. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _publicar(EventoModel evento) async {
    if (evento.id == null) return;
    try {
      final status = await _repo.publicar(evento.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'publicado'
                ? 'Evento publicado no Afest.'
                : 'Evento enviado para moderação (status: $status).',
          ),
        ),
      );
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não foi possível publicar: $e')));
    }
  }

  String _valor(String chave) => '${_dashboard[chave] ?? 0}';

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isOrganizador && !auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Painel do organizador')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Acesso restrito a organizadores e administradores.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final receita = double.tryParse(_valor('receita_total')) ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel do organizador'),
        actions: [
          IconButton(
            onPressed: _carregar,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: RefreshIndicator(
          onRefresh: _carregar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _periodoDias,
                      decoration: const InputDecoration(
                        labelText: 'Período',
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 30, child: Text('30 dias')),
                        DropdownMenuItem(value: 90, child: Text('90 dias')),
                        DropdownMenuItem(value: 365, child: Text('1 ano')),
                        DropdownMenuItem(value: 0, child: Text('Tudo')),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _periodoDias = v);
                        _carregar();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _cidadeFiltro,
                      decoration: const InputDecoration(
                        labelText: 'Cidade',
                        isDense: true,
                      ),
                      items: [
                        ..._cidades.map(
                          (cidade) => DropdownMenuItem(
                            value: cidade.nome,
                            child: Text(cidade.nome),
                          ),
                        ),
                        const DropdownMenuItem(
                          value: 'Todas',
                          child: Text('Todas'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _cidadeFiltro = v);
                        _carregar();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Visão geral',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: escuro ? Colors.white : AfestCores.textLight,
                ),
              ),
              const SizedBox(height: 10),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_erro != null)
                _ErroCard(mensagem: _erro!, onTentar: _carregar)
              else ...[
                Row(
                  children: [
                    _Metrica(
                      titulo: 'Eventos',
                      valor: _valor('eventos'),
                      icone: Icons.event_rounded,
                      cor: AfestCores.primary,
                    ),
                    const SizedBox(width: 10),
                    _Metrica(
                      titulo: 'Publicados',
                      valor: _valor('eventos_publicados'),
                      icone: Icons.verified_rounded,
                      cor: AfestCores.success,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _Metrica(
                      titulo: 'Ingressos',
                      valor: _valor('ingressos_vendidos'),
                      icone: Icons.confirmation_number_rounded,
                      cor: AfestCores.accent,
                    ),
                    const SizedBox(width: 10),
                    _Metrica(
                      titulo: 'Check-ins',
                      valor: _valor('checkins'),
                      icone: Icons.qr_code_scanner_rounded,
                      cor: AfestCores.amber,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _Metrica(
                      titulo: 'Aguardando',
                      valor: _valor('eventos_pendentes'),
                      icone: Icons.hourglass_top_rounded,
                      cor: AfestCores.amber,
                    ),
                    const SizedBox(width: 10),
                    _Metrica(
                      titulo: 'Recusados',
                      valor: _valor('eventos_recusados'),
                      icone: Icons.block_rounded,
                      cor: AfestCores.danger,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _Metrica(
                      titulo: 'Gratuitos',
                      valor: _valor('ingressos_gratuitos'),
                      icone: Icons.sell_rounded,
                      cor: AfestCores.success,
                    ),
                    const SizedBox(width: 10),
                    _Metrica(
                      titulo: 'Próximos',
                      valor: _valor('eventos_proximos'),
                      icone: Icons.event_available_rounded,
                      cor: AfestCores.primary,
                    ),
                  ],
                ),
                if (auth.isAdmin) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Metrica(
                        titulo: 'Organizadores',
                        valor: _valor('organizadores'),
                        icone: Icons.storefront_rounded,
                        cor: AfestCores.secondary,
                      ),
                      const SizedBox(width: 10),
                      _Metrica(
                        titulo: 'Usuários',
                        valor: _valor('usuarios'),
                        icone: Icons.people_alt_rounded,
                        cor: AfestCores.accent,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: AfestGradientes.primario,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Receita confirmada',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatarPreco(receita),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Somente pedidos com pagamento confirmado.',
                        style: TextStyle(color: Colors.white60, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await context.push('/criar-evento');
                          if (mounted) _carregar();
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Criar evento'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/scanner'),
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        label: const Text('Validar QR'),
                      ),
                    ),
                  ],
                ),
                if (auth.isAdmin) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/administracao'),
                    icon: const Icon(Icons.admin_panel_settings_rounded),
                    label: const Text('Painel administrativo completo'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/moderadores'),
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('Moderadores de cidade'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/organizadores'),
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Organizadores e aprovações'),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  auth.isAdmin ? 'Eventos da operação' : 'Meus eventos',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: escuro ? Colors.white : AfestCores.textLight,
                  ),
                ),
                const SizedBox(height: 10),
                if (_eventos.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: escuro ? AfestCores.cardDark : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: escuro
                            ? AfestCores.borderDark
                            : AfestCores.borderLight,
                      ),
                    ),
                    child: const Text(
                      'Nenhum evento criado ainda. Comece com "Criar evento".',
                      style: TextStyle(fontSize: 12),
                    ),
                  )
                else
                  ..._eventos.map(
                    (evento) => _CardEventoAdmin(
                      evento: evento,
                      escuro: escuro,
                      onPublicar: () => _publicar(evento),
                      onAbrir: () => context.push('/evento/${evento.id}'),
                      onGerenciar: () =>
                          context.push('/gerenciar-evento/${evento.id}'),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icone;
  final Color cor;

  const _Metrica({
    required this.titulo,
    required this.valor,
    required this.icone,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: cor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icone, color: cor, size: 19),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(titulo, style: const TextStyle(fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CardEventoAdmin extends StatelessWidget {
  final EventoModel evento;
  final bool escuro;
  final VoidCallback onPublicar;
  final VoidCallback onAbrir;
  final VoidCallback onGerenciar;

  const _CardEventoAdmin({
    required this.evento,
    required this.escuro,
    required this.onPublicar,
    required this.onAbrir,
    required this.onGerenciar,
  });

  Color get _corStatus {
    switch (evento.status) {
      case 'publicado':
        return AfestCores.success;
      case 'pendente':
        return AfestCores.amber;
      case 'recusado':
      case 'cancelado':
        return AfestCores.danger;
      default:
        return AfestCores.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final podePublicar =
        evento.status == 'rascunho' || evento.status == 'pendente';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  evento.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _corStatus.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  evento.status.toUpperCase(),
                  style: TextStyle(
                    color: _corStatus,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatarDataHora(evento.dataInicioIso)} • ${evento.cidade ?? ''}',
            style: TextStyle(
              fontSize: 11,
              color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(onPressed: onAbrir, child: const Text('Abrir')),
              TextButton(
                onPressed: onGerenciar,
                child: const Text('Gerenciar'),
              ),
              if (podePublicar)
                TextButton(
                  onPressed: onPublicar,
                  child: const Text('Publicar'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErroCard extends StatelessWidget {
  final String mensagem;
  final VoidCallback onTentar;

  const _ErroCard({required this.mensagem, required this.onTentar});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AfestCores.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(mensagem, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: onTentar,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/checkin_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/ingresso_model.dart';
import 'package:afest/dados/modelos/pedido_model.dart';
import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/repositorios/checkin_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/ingresso_repositorio.dart';
import 'package:afest/dados/repositorios/pedido_repositorio.dart';
import 'package:afest/dados/repositorios/tipo_ingresso_repositorio.dart';

class GerenciarEventoScreen extends StatefulWidget {
  final String eventoId;

  const GerenciarEventoScreen({super.key, required this.eventoId});

  @override
  State<GerenciarEventoScreen> createState() => _GerenciarEventoScreenState();
}

class _GerenciarEventoScreenState extends State<GerenciarEventoScreen> {
  final _eventoRepo = EventoRepositorio();
  final _loteRepo = TipoIngressoRepositorio();
  final _pedidoRepo = PedidoRepositorio();
  final _ingressoRepo = IngressoRepositorio();
  final _checkinRepo = CheckinRepositorio();

  EventoModel? _evento;
  List<TipoIngressoModel> _lotes = [];
  List<PedidoModel> _pedidos = [];
  List<IngressoModel> _ingressos = [];
  List<CheckinModel> _checkins = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final evento = await _eventoRepo.buscarPorId(widget.eventoId);
      final lotes = await _loteRepo.listarPorEvento(widget.eventoId);
      final pedidos = await _pedidoRepo.listarPorEvento(widget.eventoId);
      final ingressos = await _ingressoRepo.listarPorEvento(widget.eventoId);
      final checkins = await _checkinRepo.listarPorEvento(widget.eventoId);
      if (!mounted) return;
      setState(() {
        _evento = evento;
        _lotes = lotes;
        _pedidos = pedidos;
        _ingressos = ingressos;
        _checkins = checkins;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o evento. $e';
        _carregando = false;
      });
    }
  }

  void _compartilhar() {
    final evento = _evento;
    if (evento == null) return;
    Share.share(
      '${evento.titulo}\n'
      '${formatarDataHora(evento.dataInicioIso)}\n'
      '${evento.local ?? ''} ${evento.cidade ?? ''}\n\n'
      'Afest 1.0 â€” eventos em Barreiras.',
    );
  }

  double get _receita => _pedidos
      .where((pedido) => pedido.status == 'pago')
      .fold(0.0, (soma, pedido) => soma + pedido.valorTotal);

  int get _pedidosPagos =>
      _pedidos.where((pedido) => pedido.status == 'pago').length;

  int get _checkinsAprovados =>
      _checkins.where((c) => c.resultado == 'aprovado').length;

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final evento = _evento;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gerenciar evento'),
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
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : evento == null
            ? Center(child: Text(_erro ?? 'Evento não encontrado.'))
            : RefreshIndicator(
                onRefresh: _carregar,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                  children: [
                    Text(
                      evento.titulo,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatarDataHora(evento.dataInicioIso)} • ${evento.cidade ?? ''}',
                      style: TextStyle(
                        fontSize: 11,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Status: ${evento.status.toUpperCase()} • ${evento.ingressosDisponiveis} ingressos disponíveis',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AfestCores.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                context.push('/editar-evento/${evento.id}'),
                            icon: const Icon(Icons.edit_rounded, size: 17),
                            label: const Text('Editar'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                context.push('/lotes/${evento.id}'),
                            icon: const Icon(
                              Icons.confirmation_number_outlined,
                              size: 17,
                            ),
                            label: const Text('Lotes'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _compartilhar,
                            icon: const Icon(Icons.share_rounded, size: 17),
                            label: const Text('Compartilhar'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.push('/scanner'),
                            icon: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 17,
                            ),
                            label: const Text('Validar QR'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _Metrica(
                          valor: '$_pedidosPagos',
                          label: 'Pedidos pagos',
                          icone: Icons.receipt_long_outlined,
                        ),
                        const SizedBox(width: 8),
                        _Metrica(
                          valor: '${_ingressos.length}',
                          label: 'Ingressos',
                          icone: Icons.confirmation_number_outlined,
                        ),
                        const SizedBox(width: 8),
                        _Metrica(
                          valor: '$_checkinsAprovados',
                          label: 'Check-ins',
                          icone: Icons.how_to_reg_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: AfestGradientes.primario,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Receita confirmada',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            formatarPreco(_receita),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Lotes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (_lotes.isEmpty)
                      const Text('Nenhum lote cadastrado.')
                    else
                      ..._lotes.map(
                        (lote) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${lote.nome} • ${lote.quantidadeRestante} restantes',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                lote.preco <= 0
                                    ? 'Grátis'
                                    : formatarPreco(lote.preco),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AfestCores.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    Text(
                      'Pedidos recentes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (_pedidos.isEmpty)
                      const Text('Nenhum pedido ainda.')
                    else
                      ..._pedidos
                          .take(8)
                          .map(
                            (pedido) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '#${pedido.id.split('-').first.toUpperCase()} • ${formatarData(pedido.criadoEm ?? '')}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                  Text(
                                    pedido.status.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: AfestCores.secondary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    formatarPreco(pedido.valorTotal),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/organizador/${evento.organizadorId}'),
                      icon: const Icon(Icons.public_rounded),
                      label: const Text('Página pública do organizador'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  final String valor;
  final String label;
  final IconData icone;

  const _Metrica({
    required this.valor,
    required this.label,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
        ),
        child: Column(
          children: [
            Icon(icone, color: AfestCores.primary, size: 18),
            const SizedBox(height: 4),
            Text(
              valor,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

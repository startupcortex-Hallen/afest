import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/pedido_model.dart';
import 'package:afest/dados/repositorios/pedido_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';

class MeusPedidosScreen extends StatefulWidget {
  const MeusPedidosScreen({super.key});

  @override
  State<MeusPedidosScreen> createState() => _MeusPedidosScreenState();
}

class _MeusPedidosScreenState extends State<MeusPedidosScreen> {
  final _repo = PedidoRepositorio();
  List<PedidoModel> _pedidos = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final id = context.read<AuthProvedor>().usuarioAtual?.id;
    if (id == null) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final lista = await _repo.listarMeusPedidos(id);
      if (!mounted) return;
      setState(() {
        _pedidos = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar seus pedidos. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _cancelar(PedidoModel pedido) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar pedido?'),
        content: const Text(
          'O pedido será cancelado e os ingressos vinculados a ele não poderão ser utilizados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Cancelar pedido',
              style: TextStyle(color: AfestCores.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    try {
      await _repo.cancelar(pedido.id, motivo: 'Cancelado pelo participante');
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não foi possível cancelar: $e')));
    }
  }

  Color _cor(String status) {
    switch (status) {
      case 'pago':
        return AfestCores.success;
      case 'pendente':
      case 'aguardando_pagamento':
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
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus pedidos'),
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
            : _erro != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(_erro!, textAlign: TextAlign.center),
                ),
              )
            : _pedidos.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 64,
                        color: AfestCores.primary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Nenhum pedido ainda',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Seus pedidos e cancelamentos aparecem aqui.',
                        textAlign: TextAlign.center,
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
              )
            : RefreshIndicator(
                onRefresh: _carregar,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                  itemCount: _pedidos.length,
                  itemBuilder: (context, index) {
                    final pedido = _pedidos[index];
                    final cor = _cor(pedido.status);
                    final podeCancelar =
                        pedido.status == 'pendente' ||
                        pedido.status == 'aguardando_pagamento';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: escuro ? AfestCores.cardDark : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: escuro
                              ? AfestCores.borderDark
                              : AfestCores.borderLight,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Pedido #${pedido.id.split('-').first.toUpperCase()}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: cor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  pedido.status.toUpperCase(),
                                  style: TextStyle(
                                    color: cor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatarDataHora(pedido.criadoEm),
                            style: TextStyle(
                              fontSize: 10,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pedido.valorTotal <= 0
                                ? 'Grátis'
                                : formatarPreco(pedido.valorTotal),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AfestCores.primary,
                            ),
                          ),
                          if (pedido.eventoId.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: () =>
                                  context.push('/evento/${pedido.eventoId}'),
                              child: const Text('Ver evento'),
                            ),
                          ],
                          if (podeCancelar)
                            TextButton(
                              onPressed: () => _cancelar(pedido),
                              child: const Text(
                                'Cancelar pedido',
                                style: TextStyle(color: AfestCores.danger),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

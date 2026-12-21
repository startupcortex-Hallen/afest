import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/pedido_model.dart';
import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/repositorios/pagamento_repositorio.dart';
import 'package:afest/dados/repositorios/pedido_repositorio.dart';
import 'package:afest/dados/repositorios/tipo_ingresso_repositorio.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class CheckoutScreen extends StatefulWidget {
  final String eventoId;
  final Map<String, dynamic>? argumentos;

  const CheckoutScreen({super.key, required this.eventoId, this.argumentos});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final PedidoRepositorio _pedidoRepo = PedidoRepositorio();
  final PagamentoServico _pagamento = PagamentoServico();
  final TipoIngressoRepositorio _tipoRepo = TipoIngressoRepositorio();

  EventoModel? _evento;
  Map<String, int> _itens = {};
  List<TipoIngressoModel> _tipos = [];
  bool _carregando = true;
  bool _enviando = false;
  String _metodo = 'pix';
  String? _erro;

  @override
  void initState() {
    super.initState();
    final args = widget.argumentos;
    final evento = args?['evento'];
    final itens = args?['itens'];
    if (evento is EventoModel) _evento = evento;
    if (itens is Map) {
      _itens = itens.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    }
    _carregarTipos();
  }

  Future<void> _carregarTipos() async {
    try {
      final tipos = await _tipoRepo.listarPorEvento(widget.eventoId);
      if (!mounted) return;
      setState(() {
        _tipos = tipos;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o resumo do pedido. $e';
        _carregando = false;
      });
    }
  }

  List<TipoIngressoModel> get _selecionados =>
      _tipos.where((t) => (_itens[t.id] ?? 0) > 0).toList();

  double get _total {
    var total = 0.0;
    for (final tipo in _selecionados) {
      total += tipo.preco * (_itens[tipo.id] ?? 0);
    }
    return total;
  }

  bool get _gratuito => _total <= 0;

  Future<void> _finalizar() async {
    if (_enviando) return;
    if (_selecionados.isEmpty) {
      setState(() => _erro = 'Nenhum ingresso selecionado.');
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    PedidoModel? pedido;
    try {
      pedido = await _pedidoRepo.criar(
        eventoId: widget.eventoId,
        itens: _itens,
        metodoPagamento: _metodo,
        idempotencyKey: const Uuid().v4(),
      );
      if (!mounted) return;

      if (!pedido.requerPagamento || pedido.pago) {
        setState(() => _enviando = false);
        await _mostrarSucesso();
        return;
      }

      final pagamento = await _pagamento.iniciar(
        pedidoId: pedido.id,
        metodo: _metodo,
      );
      if (!mounted) return;

      if (pagamento.jaPago) {
        setState(() => _enviando = false);
        await _mostrarSucesso();
        return;
      }

      final url = pagamento.urlCheckout;
      if ((_metodo == 'cartao') && url != null && url.isNotEmpty) {
        final uri = Uri.tryParse(url);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }

      if (!mounted) return;
      final pago = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PagamentoDialog(
          pedidoId: pedido!.id,
          metodo: _metodo,
          pagamento: pagamento,
          pedidoRepo: _pedidoRepo,
        ),
      );
      if (!mounted) return;
      setState(() => _enviando = false);
      if (pago == true) {
        await _mostrarSucesso();
      }
    } catch (e) {
      if (pedido != null) {
        try {
          await _pedidoRepo.cancelar(
            pedido.id,
            motivo: 'falha ao iniciar pagamento',
          );
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = _mensagemErro(e);
      });
    }
  }

  String _mensagemErro(Object e) {
    final texto = e.toString();
    if (texto.contains('GATEWAY_NAO_CONFIGURADO') ||
        texto.contains('não configurado') ||
        texto.contains('nao configurado') ||
        texto.contains('not found') ||
        texto.contains('FunctionException')) {
      return 'O pagamento online ainda não está disponível neste ambiente '
          '(função de pagamento não publicada). O pedido foi cancelado e '
          'nenhum valor foi cobrado.';
    }
    if (texto.contains('ESGOTADO')) {
      return 'Um dos lotes esgotou enquanto você finalizava. Volte e escolha outro.';
    }
    return 'Não foi possível finalizar a compra. Tente novamente em instantes.';
  }

  Future<void> _mostrarSucesso() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tudo pronto!'),
        content: const Text(
          'Seu pedido foi concluído e os ingressos digitais já estão disponíveis em "Meus ingressos".',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/meus-ingressos');
            },
            child: const Text('Ver meus ingressos'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final evento = _evento;

    return Scaffold(
      appBar: AppBar(title: const Text('Finalizar compra')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  if (evento != null) ...[
                    Container(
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
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: AfestGradientes.primario,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.celebration_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  evento.titulo,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  formatarDataHora(evento.dataInicioIso),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: escuro
                                        ? AfestCores.mutedDark
                                        : AfestCores.mutedLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  Text(
                    'Resumo do pedido',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: escuro ? Colors.white : AfestCores.textLight,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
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
                      children: [
                        ..._selecionados.map(
                          (tipo) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${_itens[tipo.id]}x ${tipo.nome}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                Text(
                                  formatarPreco(
                                    tipo.preco * (_itens[tipo.id] ?? 0),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              _gratuito ? 'Grátis' : formatarPreco(_total),
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AfestCores.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_gratuito) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Forma de pagamento',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _MetodoPagamento(
                      selecionado: _metodo == 'pix',
                      icone: Icons.qr_code_2_rounded,
                      titulo: 'Pix',
                      subtitulo: 'Aprovação rápida e segura',
                      onTap: () => setState(() => _metodo = 'pix'),
                    ),
                    const SizedBox(height: 8),
                    _MetodoPagamento(
                      selecionado: _metodo == 'cartao',
                      icone: Icons.credit_card_rounded,
                      titulo: 'Cartão de crédito',
                      subtitulo: 'Finalize no ambiente do gateway',
                      onTap: () => setState(() => _metodo = 'cartao'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'O pagamento é processado por um gateway externo. O Afest 1.0 não aprova pagamentos localmente.',
                      style: TextStyle(
                        fontSize: 10,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                  ],
                  if (_erro != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AfestCores.danger.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _erro!,
                        style: const TextStyle(
                          color: AfestCores.danger,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  BotaoGradiente(
                    texto: _gratuito
                        ? 'Confirmar pedido grátis'
                        : 'Ir para o pagamento',
                    icone: Icons.lock_outline_rounded,
                    carregando: _enviando,
                    onPressed: _finalizar,
                  ),
                ],
              ),
      ),
    );
  }
}

class _MetodoPagamento extends StatelessWidget {
  final bool selecionado;
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;

  const _MetodoPagamento({
    required this.selecionado,
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selecionado
                ? AfestCores.primary
                : (escuro ? AfestCores.borderDark : AfestCores.borderLight),
            width: selecionado ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icone, color: AfestCores.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitulo,
                    style: TextStyle(
                      fontSize: 10,
                      color: escuro
                          ? AfestCores.mutedDark
                          : AfestCores.mutedLight,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selecionado
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selecionado ? AfestCores.primary : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PagamentoDialog extends StatefulWidget {
  final String pedidoId;
  final String metodo;
  final PagamentoIniciadoModel pagamento;
  final PedidoRepositorio pedidoRepo;

  const _PagamentoDialog({
    required this.pedidoId,
    required this.metodo,
    required this.pagamento,
    required this.pedidoRepo,
  });

  @override
  State<_PagamentoDialog> createState() => _PagamentoDialogState();
}

class _PagamentoDialogState extends State<_PagamentoDialog> {
  Timer? _timer;
  bool _verificando = false;
  String? _aviso;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_verificando) _verificar();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _verificar() async {
    setState(() => _verificando = true);
    try {
      final pedido = await widget.pedidoRepo.consultar(widget.pedidoId);
      if (!mounted) return;
      if (pedido?.pago == true) {
        _timer?.cancel();
        Navigator.pop(context, true);
        return;
      }
      if (pedido == null || pedido.expirado || pedido.recusado) {
        _timer?.cancel();
        setState(() {
          _aviso = 'O pedido expirou ou foi recusado. Tente novamente.';
        });
      }
    } catch (_) {
      // A cobrança continua válida; nova tentativa no próximo ciclo.
    } finally {
      if (mounted) setState(() => _verificando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final base64Qr = widget.pagamento.qrCodeBase64;
    final codigo = widget.pagamento.qrCode;
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Aguardando pagamento',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              widget.metodo == 'pix'
                  ? 'Escaneie o QR Code ou copie o código Pix.'
                  : 'Finalize o pagamento na janela do gateway e volte aqui.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            if (widget.metodo == 'pix' &&
                base64Qr != null &&
                base64Qr.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Image.memory(
                  base64Decode(base64Qr),
                  width: 220,
                  height: 220,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.qr_code_2_rounded, size: 160),
                ),
              )
            else
              const Icon(Icons.account_balance_rounded, size: 76),
            if (codigo != null && codigo.isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectableText(
                codigo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
            if (_aviso != null) ...[
              const SizedBox(height: 12),
              Text(
                _aviso!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AfestCores.danger, fontSize: 12),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _verificando ? null : _verificar,
                icon: _verificando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: const Text('Já paguei / verificar'),
              ),
            ),
            TextButton(
              onPressed: () {
                _timer?.cancel();
                Navigator.pop(context, false);
              },
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }
}

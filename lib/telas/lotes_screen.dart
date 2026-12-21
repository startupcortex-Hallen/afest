import 'package:flutter/material.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/tipo_ingresso_repositorio.dart';

class LotesScreen extends StatefulWidget {
  final String eventoId;

  const LotesScreen({super.key, required this.eventoId});

  @override
  State<LotesScreen> createState() => _LotesScreenState();
}

class _LotesScreenState extends State<LotesScreen> {
  final _repo = TipoIngressoRepositorio();
  final _eventoRepo = EventoRepositorio();
  EventoModel? _evento;
  List<TipoIngressoModel> _lotes = [];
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
      final lotes = await _repo.listarPorEvento(widget.eventoId);
      if (!mounted) return;
      setState(() {
        _evento = evento;
        _lotes = lotes;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar os lotes. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _abrirFormulario([TipoIngressoModel? lote]) async {
    final resultado = await showDialog<TipoIngressoModel>(
      context: context,
      builder: (_) => _LoteDialog(
        eventoId: widget.eventoId,
        lote: lote,
        proximaOrdem: (_lotes.length + 1),
      ),
    );
    if (resultado == null || !mounted) return;
    try {
      if (lote?.id == null) {
        await _repo.inserir(resultado);
      } else {
        await _repo.atualizar(resultado);
      }
      await _carregar();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lote salvo.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar o lote: $e')),
      );
    }
  }

  Future<void> _excluir(TipoIngressoModel lote) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir lote?'),
        content: Text('O lote "${lote.nome}" será removido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Excluir',
              style: TextStyle(color: AfestCores.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmar != true || lote.id == null || !mounted) return;
    try {
      await _repo.deletar(lote.id!);
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não foi possível excluir: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lotes e ingressos'),
        actions: [
          IconButton(
            onPressed: _carregar,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo lote'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
                children: [
                  Text(
                    _evento?.titulo ?? 'Evento',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: escuro ? Colors.white : AfestCores.textLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'O valor cobrado é definido por lote. Estoque e vendas são controlados pelo servidor.',
                    style: TextStyle(
                      fontSize: 11,
                      color: escuro
                          ? AfestCores.mutedDark
                          : AfestCores.mutedLight,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_erro != null)
                    Text(
                      _erro!,
                      style: const TextStyle(color: AfestCores.danger),
                    )
                  else if (_lotes.isEmpty)
                    const Text('Nenhum lote cadastrado ainda.')
                  else
                    ..._lotes.map((lote) {
                      final cor = lote.ativo
                          ? AfestCores.success
                          : AfestCores.danger;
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
                                    lote.nome,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  lote.preco <= 0
                                      ? 'Grátis'
                                      : formatarPreco(lote.preco),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AfestCores.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Disponível: ${lote.quantidadeRestante} • Vendidos: ${lote.quantidadeVendida} • Reservados: ${lote.quantidadeReservada}',
                              style: TextStyle(
                                fontSize: 10,
                                color: escuro
                                    ? AfestCores.mutedDark
                                    : AfestCores.mutedLight,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    lote.ativo ? 'ATIVO' : 'INATIVO',
                                    style: TextStyle(
                                      color: cor,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => _abrirFormulario(lote),
                                  child: const Text('Editar'),
                                ),
                                TextButton(
                                  onPressed: () => _excluir(lote),
                                  child: const Text(
                                    'Excluir',
                                    style: TextStyle(color: AfestCores.danger),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}

class _LoteDialog extends StatefulWidget {
  final String eventoId;
  final TipoIngressoModel? lote;
  final int proximaOrdem;

  const _LoteDialog({
    required this.eventoId,
    required this.lote,
    required this.proximaOrdem,
  });

  @override
  State<_LoteDialog> createState() => _LoteDialogState();
}

class _LoteDialogState extends State<_LoteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _preco = TextEditingController(text: '0,00');
  final _quantidade = TextEditingController(text: '100');
  bool _ativo = true;

  @override
  void initState() {
    super.initState();
    final lote = widget.lote;
    if (lote != null) {
      _nome.text = lote.nome;
      _descricao.text = lote.descricao ?? '';
      _preco.text = lote.preco.toStringAsFixed(2).replaceAll('.', ',');
      _quantidade.text = '${lote.quantidadeDisponivel}';
      _ativo = lote.ativo;
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _preco.dispose();
    _quantidade.dispose();
    super.dispose();
  }

  void _salvar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final preco =
        double.tryParse(_preco.text.replaceAll('.', '').replaceAll(',', '.')) ??
        0;
    final quantidade = int.tryParse(_quantidade.text.trim()) ?? 0;
    final lote = widget.lote;
    final model = TipoIngressoModel(
      id: lote?.id,
      eventoId: widget.eventoId,
      nome: _nome.text.trim(),
      descricao: _descricao.text.trim(),
      preco: preco,
      quantidadeDisponivel: quantidade,
      quantidadeVendida: lote?.quantidadeVendida ?? 0,
      quantidadeReservada: lote?.quantidadeReservada ?? 0,
      quantidadeRestante:
          quantidade -
          (lote?.quantidadeVendida ?? 0) -
          (lote?.quantidadeReservada ?? 0),
      vendasInicio: lote?.vendasInicio,
      vendasFim: lote?.vendasFim,
      status: _ativo ? 'ativo' : 'inativo',
      ordem: lote?.ordem ?? widget.proximaOrdem,
    );
    Navigator.pop(context, model);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.lote == null ? 'Novo lote' : 'Editar lote'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nome,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe o nome do lote'
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Nome (ex.: Lote 2, VIP)',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _descricao,
                  decoration: const InputDecoration(
                    labelText: 'Descrição (opcional)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _preco,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Preço (R\$)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _quantidade,
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final q = int.tryParse(v ?? '');
                          return (q == null || q < 0)
                              ? 'Quantidade inválida'
                              : null;
                        },
                        decoration: const InputDecoration(
                          labelText: 'Quantidade',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _ativo,
                  onChanged: (v) => setState(() => _ativo = v),
                  title: const Text(
                    'Lote ativo',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _salvar, child: const Text('Salvar lote')),
      ],
    );
  }
}

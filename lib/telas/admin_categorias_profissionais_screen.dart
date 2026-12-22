import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/categoria_profissional_model.dart';
import 'package:afest/dados/repositorios/categoria_profissional_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/admin_ui.dart';

class AdminCategoriasProfissionaisScreen extends StatefulWidget {
  const AdminCategoriasProfissionaisScreen({super.key});

  @override
  State<AdminCategoriasProfissionaisScreen> createState() =>
      _AdminCategoriasProfissionaisScreenState();
}

class _AdminCategoriasProfissionaisScreenState
    extends State<AdminCategoriasProfissionaisScreen> {
  final _repo = CategoriaProfissionalRepositorio();
  List<CategoriaProfissionalModel> _lista = [];
  bool _carregando = true;
  String? _erro;
  String? _processando;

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
      final lista = await _repo.listarTodas();
      if (!mounted) return;
      setState(() {
        _lista = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar as categorias. $e';
        _carregando = false;
      });
    }
  }

  void _avisar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _abrirDialog([CategoriaProfissionalModel? categoria]) async {
    final nomeCtrl = TextEditingController(text: categoria?.nome ?? '');
    final iconeCtrl = TextEditingController(text: categoria?.icone ?? '');
    final descCtrl = TextEditingController(text: categoria?.descricao ?? '');
    final ordemCtrl = TextEditingController(
      text: '${categoria?.ordem ?? 0}',
    );
    var ativo = categoria?.ativo ?? true;
    final formKey = GlobalKey<FormState>();

    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            categoria == null ? 'Nova categoria' : 'Editar categoria',
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nomeCtrl,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome da categoria'
                        : null,
                    decoration: const InputDecoration(labelText: 'Nome'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: iconeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ícone (opcional)',
                      hintText: 'ex.: room_service',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Descrição (opcional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: ordemCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Ordem'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: ativo,
                    onChanged: (v) => setDialogState(() => ativo = v),
                    title: const Text(
                      'Categoria ativa',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: const Text(
                      'Categorias inativas não aparecem nos filtros do app.',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    final dados = (
      nome: nomeCtrl.text.trim(),
      icone: iconeCtrl.text.trim(),
      descricao: descCtrl.text.trim(),
      ordem: int.tryParse(ordemCtrl.text.trim()) ?? 0,
      ativo: ativo,
    );
    nomeCtrl.dispose();
    iconeCtrl.dispose();
    descCtrl.dispose();
    ordemCtrl.dispose();
    if (salvar != true || !mounted) return;

    setState(() => _processando = categoria?.id ?? 'nova');
    try {
      await _repo.salvarAdmin(
        id: categoria?.id,
        nome: dados.nome,
        icone: dados.icone.isEmpty ? null : dados.icone,
        descricao: dados.descricao.isEmpty ? null : dados.descricao,
        ativo: dados.ativo,
        ordem: dados.ordem,
      );
      _avisar(
        categoria == null ? 'Categoria criada.' : 'Categoria atualizada.',
      );
      await _carregar();
    } catch (e) {
      _avisar(
        Erros.mensagem(e, fallback: 'Não foi possível salvar a categoria.'),
      );
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _excluir(CategoriaProfissionalModel categoria) async {
    if (categoria.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir categoria?'),
        content: Text(
          'A categoria "${categoria.nome}" será removida. Categorias em uso por profissionais não podem ser excluídas.',
        ),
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
    if (confirmar != true || !mounted) return;
    setState(() => _processando = categoria.id);
    try {
      await _repo.excluirAdmin(categoria.id!);
      _avisar('Categoria excluída.');
      await _carregar();
    } catch (e) {
      _avisar(
        Erros.mensagem(e, fallback: 'Não foi possível excluir a categoria.'),
      );
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Categorias profissionais')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorias profissionais'),
        actions: [
          IconButton(
            onPressed: _carregar,
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _processando == 'nova' ? null : () => _abrirDialog(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova categoria'),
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
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
            children: [
              Text(
                'Catálogo de profissões usado no cadastro e nos filtros da aba Serviços.',
                style: TextStyle(
                  fontSize: 11,
                  color: escuro
                      ? AfestCores.mutedDark
                      : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 12),
              if (_erro != null) AdminErroBox(mensagem: _erro!, onTentar: _carregar),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_lista.isEmpty)
                const AdminVazio(
                  icone: Icons.category_outlined,
                  titulo: 'Nenhuma categoria cadastrada',
                  subtitulo: 'Crie a primeira profissão para os prestadores de serviço.',
                )
              else
                ..._lista.map((categoria) {
                  final ocupado = _processando == categoria.id;
                  return AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                categoria.nome,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AdminBadge(
                              label: categoria.ativo ? 'Ativa' : 'Inativa',
                              color: categoria.ativo
                                  ? AfestCores.success
                                  : AfestCores.mutedLight,
                            ),
                          ],
                        ),
                        if ((categoria.descricao ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            categoria.descricao!,
                            style: TextStyle(
                              fontSize: 11,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          'Ordem ${categoria.ordem}${(categoria.icone ?? '').isNotEmpty ? ' • Ícone ${categoria.icone}' : ''}',
                          style: TextStyle(
                            fontSize: 10,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                        Wrap(
                          spacing: 2,
                          children: [
                            TextButton(
                              onPressed: ocupado
                                  ? null
                                  : () => _abrirDialog(categoria),
                              child: const Text(
                                'Editar',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                            TextButton(
                              onPressed: ocupado
                                  ? null
                                  : () => _excluir(categoria),
                              child: const Text(
                                'Excluir',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AfestCores.danger,
                                ),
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
      ),
    );
  }
}

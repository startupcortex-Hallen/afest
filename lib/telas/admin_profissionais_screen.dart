import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/categoria_profissional_model.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/profissional_model.dart';
import 'package:afest/dados/modelos/servico_model.dart';
import 'package:afest/dados/repositorios/categoria_profissional_repositorio.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/profissional_repositorio.dart';
import 'package:afest/dados/repositorios/servico_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/admin_ui.dart';
import 'package:afest/widgets/avatar_usuario.dart';

class AdminProfissionaisScreen extends StatefulWidget {
  const AdminProfissionaisScreen({super.key});

  @override
  State<AdminProfissionaisScreen> createState() =>
      _AdminProfissionaisScreenState();
}

class _AdminProfissionaisScreenState extends State<AdminProfissionaisScreen> {
  final _profissionalRepo = ProfissionalRepositorio();
  final _servicoRepo = ServicoRepositorio();
  final _categoriaRepo = CategoriaProfissionalRepositorio();
  final _cidadeRepo = CidadeRepositorio();

  List<ProfissionalModel> _profissionais = [];
  List<ServicoModel> _servicos = [];
  List<CategoriaProfissionalModel> _categorias = [];
  List<CidadeModel> _cidades = [];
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
      final resultados = await Future.wait([
        _profissionalRepo.listarAdmin(),
        _servicoRepo.listarAdmin(),
        _categoriaRepo.listarTodas(),
        _cidadeRepo.listarAtivas(),
      ]);
      if (!mounted) return;
      setState(() {
        _profissionais = resultados[0] as List<ProfissionalModel>;
        _servicos = resultados[1] as List<ServicoModel>;
        _categorias = resultados[2] as List<CategoriaProfissionalModel>;
        _cidades = resultados[3] as List<CidadeModel>;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar profissionais e serviços. $e';
        _carregando = false;
      });
    }
  }

  Future<String?> _pedirMotivo(String titulo, String acao) async {
    final controller = TextEditingController();
    final resultado = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(acao),
          ),
        ],
      ),
    );
    controller.dispose();
    return resultado;
  }

  void _avisar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _moderarProfissional(
    ProfissionalModel profissional,
    String status,
  ) async {
    String? motivo;
    if (status == 'rejeitado' || status == 'suspenso') {
      motivo = await _pedirMotivo(
        status == 'rejeitado'
            ? 'Rejeitar profissional'
            : 'Suspender profissional',
        status == 'rejeitado' ? 'Rejeitar' : 'Suspender',
      );
      if (motivo == null) return;
    }
    setState(() => _processando = 'prof-${profissional.id}');
    try {
      await _profissionalRepo.moderarAdmin(
        profissional.id,
        status,
        motivo: motivo == null || motivo.isEmpty ? null : motivo,
      );
      _avisar('Situação do profissional atualizada.');
      await _carregar();
    } catch (e) {
      _avisar(
        Erros.mensagem(e, fallback: 'Não foi possível moderar o profissional.'),
      );
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _editarProfissional(ProfissionalModel profissional) async {
    final nomeCtrl = TextEditingController(text: profissional.nomeProfissional);
    final descCtrl = TextEditingController(text: profissional.descricao ?? '');
    final telCtrl = TextEditingController(text: profissional.telefone ?? '');
    final zapCtrl = TextEditingController(text: profissional.whatsapp ?? '');
    final instaCtrl = TextEditingController(text: profissional.instagram ?? '');
    final siteCtrl = TextEditingController(text: profissional.site ?? '');
    var categoriaId = profissional.categoriaId ?? '';
    var cidadeId = profissional.cidadeId ?? '';
    var disponivel = profissional.disponivel;
    final formKey = GlobalKey<FormState>();

    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Editar profissional'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: categoriaId.isEmpty ? null : categoriaId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Profissão'),
                    items: [
                      ..._categorias.map(
                        (c) => DropdownMenuItem(
                          value: c.id!,
                          child: Text(c.nome),
                        ),
                      ),
                      if (categoriaId.isNotEmpty &&
                          !_categorias.any((c) => c.id == categoriaId))
                        DropdownMenuItem(
                          value: categoriaId,
                          child: Text(
                            profissional.categoriaNome ?? 'Categoria atual',
                          ),
                        ),
                    ],
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Selecione a profissão' : null,
                    onChanged: (v) {
                      if (v != null) setDialogState(() => categoriaId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nomeCtrl,
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Informe o nome profissional'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Nome profissional',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Descrição'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: cidadeId.isEmpty ? '' : cidadeId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Cidade'),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Sem cidade definida'),
                      ),
                      ..._cidades.map(
                        (c) => DropdownMenuItem(
                          value: c.id!,
                          child: Text('${c.nome} (${c.uf})'),
                        ),
                      ),
                      if (cidadeId.isNotEmpty &&
                          !_cidades.any((c) => c.id == cidadeId))
                        DropdownMenuItem(
                          value: cidadeId,
                          child: Text(
                            profissional.cidadeNome ?? 'Cidade atual',
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => cidadeId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: telCtrl,
                    decoration: const InputDecoration(labelText: 'Telefone'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: zapCtrl,
                    decoration: const InputDecoration(labelText: 'WhatsApp'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: instaCtrl,
                    decoration: const InputDecoration(labelText: 'Instagram'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: siteCtrl,
                    decoration: const InputDecoration(labelText: 'Site'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: disponivel,
                    onChanged: (v) => setDialogState(() => disponivel = v),
                    title: const Text(
                      'Disponível para eventos',
                      style: TextStyle(fontSize: 12),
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
      descricao: descCtrl.text.trim(),
      telefone: telCtrl.text.trim(),
      whatsapp: zapCtrl.text.trim(),
      instagram: instaCtrl.text.trim(),
      site: siteCtrl.text.trim(),
      categoriaId: categoriaId,
      cidadeId: cidadeId,
      disponivel: disponivel,
    );
    nomeCtrl.dispose();
    descCtrl.dispose();
    telCtrl.dispose();
    zapCtrl.dispose();
    instaCtrl.dispose();
    siteCtrl.dispose();
    if (salvar != true || !mounted) return;

    setState(() => _processando = 'prof-${profissional.id}');
    try {
      await _profissionalRepo.salvarAdmin(
        id: profissional.id,
        categoriaId: dados.categoriaId,
        nomeProfissional: dados.nome,
        descricao: dados.descricao.isEmpty ? null : dados.descricao,
        cidadeId: dados.cidadeId.isEmpty ? null : dados.cidadeId,
        telefone: dados.telefone.isEmpty ? null : dados.telefone,
        whatsapp: dados.whatsapp.isEmpty ? null : dados.whatsapp,
        instagram: dados.instagram.isEmpty ? null : dados.instagram,
        site: dados.site.isEmpty ? null : dados.site,
        disponivel: dados.disponivel,
      );
      _avisar('Dados do profissional atualizados.');
      await _carregar();
    } catch (e) {
      _avisar(Erros.mensagem(e, fallback: 'Não foi possível salvar o profissional.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _excluirProfissional(ProfissionalModel profissional) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir perfil profissional?'),
        content: Text(
          'O perfil de ${profissional.nomeExibicao} e seus serviços serão removidos. A conta do usuário continua ativa.',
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
    setState(() => _processando = 'prof-${profissional.id}');
    try {
      await _profissionalRepo.excluirAdmin(profissional.id);
      _avisar('Perfil profissional excluído.');
      await _carregar();
    } catch (e) {
      _avisar(Erros.mensagem(e, fallback: 'Não foi possível excluir o profissional.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _moderarServico(ServicoModel servico, String status) async {
    if (servico.id == null) return;
    String? motivo;
    if (status == 'rejeitado' || status == 'suspenso') {
      motivo = await _pedirMotivo(
        status == 'rejeitado' ? 'Rejeitar serviço' : 'Suspender serviço',
        status == 'rejeitado' ? 'Rejeitar' : 'Suspender',
      );
      if (motivo == null) return;
    }
    setState(() => _processando = 'serv-${servico.id}');
    try {
      await _servicoRepo.moderarAdmin(
        servico.id!,
        status,
        motivo: motivo == null || motivo.isEmpty ? null : motivo,
      );
      _avisar('Situação do serviço atualizada.');
      await _carregar();
    } catch (e) {
      _avisar(Erros.mensagem(e, fallback: 'Não foi possível moderar o serviço.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _excluirServico(ServicoModel servico) async {
    if (servico.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover serviço?'),
        content: Text(
          'O serviço "${servico.nome}" será removido do profissional sem excluir a conta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Remover',
              style: TextStyle(color: AfestCores.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _processando = 'serv-${servico.id}');
    try {
      await _servicoRepo.excluirAdmin(servico.id!);
      _avisar('Serviço removido.');
      await _carregar();
    } catch (e) {
      _avisar(Erros.mensagem(e, fallback: 'Não foi possível remover o serviço.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  String _rotuloPrecoTipo(String? tipo) {
    switch (tipo) {
      case 'por_hora':
        return 'por hora';
      case 'por_pessoa':
        return 'por pessoa';
      case 'por_evento':
        return 'por evento';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profissionais e serviços')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Profissionais e serviços'),
          actions: [
            IconButton(
              onPressed: _carregar,
              tooltip: 'Atualizar',
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            labelColor: AfestCores.primary,
            unselectedLabelColor: escuro
                ? AfestCores.mutedDark
                : AfestCores.mutedLight,
            indicatorColor: AfestCores.primary,
            tabs: [
              Tab(text: 'Profissionais (${_profissionais.length})'),
              Tab(text: 'Serviços (${_servicos.length})'),
            ],
          ),
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: escuro
                ? AfestGradientes.fundoEscuro
                : AfestGradientes.fundoClaro,
          ),
          child: _carregando
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  children: [
                    RefreshIndicator(
                      onRefresh: _carregar,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
                        children: [
                          if (_erro != null)
                            AdminErroBox(mensagem: _erro!, onTentar: _carregar),
                          if (_profissionais.isEmpty)
                            const AdminVazio(
                              icone: Icons.handyman_outlined,
                              titulo: 'Nenhum profissional cadastrado',
                              subtitulo: 'Os profissionais aparecem aqui após criarem o perfil na aba Serviços.',
                            )
                          else
                            ..._profissionais.map((p) {
                              final ocupado =
                                  _processando == 'prof-${p.id}';
                              final status = p.statusAprovacao;
                              final cor = adminCorStatus(status);
                              final cidade = [
                                p.cidadeNome,
                                p.cidadeUf,
                              ].whereType<String>().where((v) => v.isNotEmpty).join(', ');
                              return AdminCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        AvatarUsuario(
                                          nome: p.nomeExibicao,
                                          url: p.avatarUrl,
                                          raio: 22,
                                          borda: true,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.nomeExibicao,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              Text(
                                                '${p.nome ?? ''} • ${p.email ?? ''}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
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
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        AdminBadge(
                                          label: p.categoriaNome ?? 'Sem categoria',
                                          color: AfestCores.primary,
                                        ),
                                        AdminBadge(
                                          label: adminRotuloStatus(status),
                                          color: cor,
                                        ),
                                        if (p.cidadeNome != null)
                                          AdminBadge(
                                            label: cidade,
                                            color: AfestCores.accent,
                                          ),
                                        AdminBadge(
                                          label: p.disponivel
                                              ? 'Disponível'
                                              : 'Pausado',
                                          color: p.disponivel
                                              ? AfestCores.success
                                              : AfestCores.mutedLight,
                                        ),
                                      ],
                                    ),
                                    if ((p.descricao ?? '').trim().isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        p.descricao!.trim(),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ],
                                    if ((p.motivoStatus ?? '').trim().isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Motivo: ${p.motivoStatus}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AfestCores.mutedLight,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 2,
                                      runSpacing: 2,
                                      children: [
                                        if (status != 'aprovado')
                                          TextButton(
                                            onPressed: ocupado
                                                ? null
                                                : () => _moderarProfissional(
                                                    p,
                                                    'aprovado',
                                                  ),
                                            child: const Text(
                                              'Aprovar',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AfestCores.success,
                                              ),
                                            ),
                                          ),
                                        if (status == 'aprovado')
                                          TextButton(
                                            onPressed: ocupado
                                                ? null
                                                : () => _moderarProfissional(
                                                    p,
                                                    'suspenso',
                                                  ),
                                            child: const Text(
                                              'Suspender',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AfestCores.amber,
                                              ),
                                            ),
                                          ),
                                        if (status == 'pendente' ||
                                            status == 'aprovado')
                                          TextButton(
                                            onPressed: ocupado
                                                ? null
                                                : () => _moderarProfissional(
                                                    p,
                                                    'rejeitado',
                                                  ),
                                            child: const Text(
                                              'Rejeitar',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AfestCores.danger,
                                              ),
                                            ),
                                          ),
                                        TextButton(
                                          onPressed: ocupado
                                              ? null
                                              : () => _editarProfissional(p),
                                          child: const Text(
                                            'Editar',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: ocupado
                                              ? null
                                              : () => _excluirProfissional(p),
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
                    RefreshIndicator(
                      onRefresh: _carregar,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
                        children: [
                          if (_erro != null)
                            AdminErroBox(mensagem: _erro!, onTentar: _carregar),
                          if (_servicos.isEmpty)
                            const AdminVazio(
                              icone: Icons.room_service_outlined,
                              titulo: 'Nenhum serviço cadastrado',
                              subtitulo: 'Os serviços criados pelos profissionais aparecem aqui para aprovação.',
                            )
                          else
                            ..._servicos.map((s) {
                              final ocupado = _processando == 'serv-${s.id}';
                              final status = s.statusAprovacao ?? 'pendente';
                              final cor = adminCorStatus(status);
                              final precoTipo = _rotuloPrecoTipo(s.precoTipo);
                              return AdminCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            s.nome,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${formatarPreco(s.preco)}${precoTipo.isEmpty ? '' : ' $precoTipo'}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AfestCores.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.prestadorNome ?? 'Profissional'} • ${s.prestadorEmail ?? ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: escuro
                                            ? AfestCores.mutedDark
                                            : AfestCores.mutedLight,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        AdminBadge(
                                          label: adminRotuloStatus(status),
                                          color: cor,
                                        ),
                                        AdminBadge(
                                          label: s.categoria ?? 'Serviço',
                                          color: AfestCores.secondary,
                                        ),
                                        if ((s.cidadeNome ?? '').isNotEmpty)
                                          AdminBadge(
                                            label: s.cidadeNome!,
                                            color: AfestCores.accent,
                                          ),
                                        AdminBadge(
                                          label: s.disponivel == 1
                                              ? 'Disponível'
                                              : 'Pausado',
                                          color: s.disponivel == 1
                                              ? AfestCores.success
                                              : AfestCores.mutedLight,
                                        ),
                                      ],
                                    ),
                                    if ((s.descricao ?? '').trim().isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        s.descricao!.trim(),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 2,
                                      runSpacing: 2,
                                      children: [
                                        if (status != 'aprovado')
                                          TextButton(
                                            onPressed: ocupado
                                                ? null
                                                : () => _moderarServico(
                                                    s,
                                                    'aprovado',
                                                  ),
                                            child: const Text(
                                              'Aprovar',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AfestCores.success,
                                              ),
                                            ),
                                          ),
                                        if (status == 'aprovado')
                                          TextButton(
                                            onPressed: ocupado
                                                ? null
                                                : () => _moderarServico(
                                                    s,
                                                    'suspenso',
                                                  ),
                                            child: const Text(
                                              'Suspender',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AfestCores.amber,
                                              ),
                                            ),
                                          ),
                                        if (status == 'pendente' ||
                                            status == 'aprovado')
                                          TextButton(
                                            onPressed: ocupado
                                                ? null
                                                : () => _moderarServico(
                                                    s,
                                                    'rejeitado',
                                                  ),
                                            child: const Text(
                                              'Rejeitar',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AfestCores.danger,
                                              ),
                                            ),
                                          ),
                                        TextButton(
                                          onPressed: ocupado
                                              ? null
                                              : () => _excluirServico(s),
                                          child: const Text(
                                            'Remover serviço',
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
                  ],
                ),
        ),
      ),
    );
  }
}

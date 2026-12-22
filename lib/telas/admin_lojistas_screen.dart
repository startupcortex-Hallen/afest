import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/lojista_model.dart';
import 'package:afest/dados/modelos/usuario_model.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/lojista_repositorio.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/admin_ui.dart';
import 'package:afest/widgets/avatar_usuario.dart';

class AdminLojistasScreen extends StatefulWidget {
  const AdminLojistasScreen({super.key});

  @override
  State<AdminLojistasScreen> createState() => _AdminLojistasScreenState();
}

class _AdminLojistasScreenState extends State<AdminLojistasScreen> {
  final _lojistaRepo = LojistaRepositorio();
  final _usuarioRepo = UsuarioRepositorio();
  final _cidadeRepo = CidadeRepositorio();

  List<LojistaModel> _lojistas = [];
  List<UsuarioModel> _usuarios = [];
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
        _lojistaRepo.listarAdmin(),
        _usuarioRepo.listarTodos(),
        _cidadeRepo.listarAtivas(),
      ]);
      if (!mounted) return;
      setState(() {
        _lojistas = resultados[0] as List<LojistaModel>;
        _usuarios = resultados[1] as List<UsuarioModel>;
        _cidades = resultados[2] as List<CidadeModel>;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar os lojistas. $e';
        _carregando = false;
      });
    }
  }

  void _avisar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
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

  Future<void> _abrirDialog([LojistaModel? lojista]) async {
    final usuariosOrdenados = [..._usuarios]
      ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    var profileId = lojista?.profileId ?? '';
    final nomeCtrl = TextEditingController(text: lojista?.nomeLoja ?? '');
    final descCtrl = TextEditingController(text: lojista?.descricao ?? '');
    final docCtrl = TextEditingController(text: lojista?.documento ?? '');
    final telCtrl = TextEditingController(text: lojista?.telefone ?? '');
    final zapCtrl = TextEditingController(text: lojista?.whatsapp ?? '');
    final instaCtrl = TextEditingController(text: lojista?.instagram ?? '');
    final siteCtrl = TextEditingController(text: lojista?.site ?? '');
    var cidadeId = lojista?.cidadeId ?? '';
    final formKey = GlobalKey<FormState>();

    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(lojista == null ? 'Atribuir lojista' : 'Editar lojista'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lojista == null)
                    DropdownButtonFormField<String>(
                      initialValue: profileId.isEmpty ? null : profileId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Conta do usuário',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Selecione um usuário' : null,
                      items: usuariosOrdenados
                          .where((u) => (u.id ?? '').isNotEmpty)
                          .map(
                            (u) => DropdownMenuItem(
                              value: u.id,
                              child: Text(
                                '${u.nome} • ${u.email}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => profileId = v);
                      },
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '${lojista.nome ?? ''} • ${lojista.email ?? ''}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nomeCtrl,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome da loja'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Nome da loja',
                      prefixIcon: Icon(Icons.storefront_outlined),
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
                  TextFormField(
                    controller: docCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Documento (opcional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: cidadeId.isEmpty ? '' : cidadeId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Cidade',
                      prefixIcon: Icon(Icons.location_city_rounded),
                    ),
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
                          child: Text(lojista?.cidadeNome ?? 'Cidade atual'),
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
      profileId: profileId,
      nomeLoja: nomeCtrl.text.trim(),
      descricao: descCtrl.text.trim(),
      documento: docCtrl.text.trim(),
      telefone: telCtrl.text.trim(),
      whatsapp: zapCtrl.text.trim(),
      instagram: instaCtrl.text.trim(),
      site: siteCtrl.text.trim(),
      cidadeId: cidadeId,
    );
    nomeCtrl.dispose();
    descCtrl.dispose();
    docCtrl.dispose();
    telCtrl.dispose();
    zapCtrl.dispose();
    instaCtrl.dispose();
    siteCtrl.dispose();
    if (salvar != true || !mounted) return;
    if (dados.profileId.isEmpty) return;

    setState(() => _processando = dados.profileId);
    try {
      await _lojistaRepo.salvarAdmin(
        profileId: dados.profileId,
        nomeLoja: dados.nomeLoja,
        descricao: dados.descricao.isEmpty ? null : dados.descricao,
        documento: dados.documento.isEmpty ? null : dados.documento,
        cidadeId: dados.cidadeId.isEmpty ? null : dados.cidadeId,
        telefone: dados.telefone.isEmpty ? null : dados.telefone,
        whatsapp: dados.whatsapp.isEmpty ? null : dados.whatsapp,
        instagram: dados.instagram.isEmpty ? null : dados.instagram,
        site: dados.site.isEmpty ? null : dados.site,
      );
      _avisar(
        lojista == null
            ? 'Lojista cadastrado. Aprove o cadastro para liberar a função.'
            : 'Cadastro do lojista atualizado.',
      );
      await _carregar();
    } catch (e) {
      _avisar(
        Erros.mensagem(e, fallback: 'Não foi possível salvar o lojista.'),
      );
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _moderar(LojistaModel lojista, String status) async {
    String? motivo;
    if (status == 'rejeitado' || status == 'suspenso') {
      motivo = await _pedirMotivo(
        status == 'rejeitado' ? 'Rejeitar lojista' : 'Suspender lojista',
        status == 'rejeitado' ? 'Rejeitar' : 'Suspender',
      );
      if (motivo == null) return;
    }
    setState(() => _processando = lojista.profileId);
    try {
      await _lojistaRepo.moderarAdmin(
        lojista.profileId,
        status,
        motivo: motivo == null || motivo.isEmpty ? null : motivo,
      );
      _avisar('Situação do lojista atualizada.');
      await _carregar();
    } catch (e) {
      _avisar(
        Erros.mensagem(e, fallback: 'Não foi possível moderar o lojista.'),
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
        appBar: AppBar(title: const Text('Lojistas')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lojistas'),
        actions: [
          IconButton(
            onPressed: _carregar,
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _processando != null ? null : () => _abrirDialog(),
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('Atribuir lojista'),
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
                'Lojistas são contas atribuídas e aprovadas pela administração. A aprovação adiciona a função de lojista sem duplicar a conta.',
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
              else if (_lojistas.isEmpty)
                const AdminVazio(
                  icone: Icons.storefront_outlined,
                  titulo: 'Nenhum lojista cadastrado',
                  subtitulo: 'Atribua uma conta existente como lojista pelo botão acima.',
                )
              else
                ..._lojistas.map((lojista) {
                  final ocupado = _processando == lojista.profileId;
                  final status = lojista.statusAprovacao;
                  final cor = adminCorStatus(status);
                  final cidade = [
                    lojista.cidadeNome,
                    lojista.cidadeUf,
                  ].whereType<String>().where((v) => v.isNotEmpty).join(', ');
                  return AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AvatarUsuario(
                              nome: lojista.nomeLoja,
                              url: lojista.avatarUrl,
                              raio: 22,
                              borda: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lojista.nomeLoja,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${lojista.nome ?? ''} • ${lojista.email ?? ''}',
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
                              label: adminRotuloStatus(status),
                              color: cor,
                            ),
                            if (cidade.isNotEmpty)
                              AdminBadge(
                                label: cidade,
                                color: AfestCores.accent,
                              ),
                          ],
                        ),
                        if ((lojista.descricao ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            lojista.descricao!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                        if ((lojista.motivoStatus ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Motivo: ${lojista.motivoStatus}',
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
                                    : () => _moderar(lojista, 'aprovado'),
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
                                    : () => _moderar(lojista, 'suspenso'),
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
                                    : () => _moderar(lojista, 'rejeitado'),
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
                                  : () => _abrirDialog(lojista),
                              child: const Text(
                                'Editar',
                                style: TextStyle(fontSize: 11),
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

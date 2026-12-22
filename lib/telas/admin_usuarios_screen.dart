import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/usuario_model.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/admin_ui.dart';
import 'package:afest/widgets/avatar_usuario.dart';

class AdminUsuariosScreen extends StatefulWidget {
  const AdminUsuariosScreen({super.key});

  @override
  State<AdminUsuariosScreen> createState() => _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends State<AdminUsuariosScreen> {
  static const _tipos = [
    'usuario',
    'artista',
    'prestador',
    'lojista',
    'organizador',
    'estabelecimento',
    'admin',
  ];
  static const _funcoesExtras = [
    'prestador',
    'lojista',
    'organizador',
    'artista',
    'estabelecimento',
  ];

  final _repo = UsuarioRepositorio();
  final _busca = TextEditingController();
  List<UsuarioModel> _usuarios = [];
  Map<String, Set<String>> _funcoes = {};
  bool _carregando = true;
  String? _erro;
  String? _processando;
  String _termo = '';

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final resultados = await Future.wait([
        _repo.listarTodos(),
        _repo.listarFuncoes(),
      ]);
      if (!mounted) return;
      final usuarios = resultados[0] as List<UsuarioModel>;
      final funcoesBrutas = resultados[1] as List<Map<String, dynamic>>;
      final mapa = <String, Set<String>>{};
      for (final row in funcoesBrutas) {
        if ((row['status'] ?? '') != 'ativo') continue;
        final profileId = row['profile_id']?.toString() ?? '';
        final funcao = row['funcao']?.toString() ?? '';
        if (profileId.isEmpty || funcao.isEmpty) continue;
        mapa.putIfAbsent(profileId, () => <String>{}).add(funcao);
      }
      setState(() {
        _usuarios = usuarios;
        _funcoes = mapa;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar os usuários. $e';
        _carregando = false;
      });
    }
  }

  Color _corTipo(String tipo) {
    switch (tipo) {
      case 'admin':
        return AfestCores.primary;
      case 'organizador':
        return AfestCores.secondary;
      case 'prestador':
        return AfestCores.accent;
      case 'lojista':
        return AfestCores.amber;
      case 'estabelecimento':
        return AfestCores.accent;
      case 'artista':
        return AfestCores.success;
      default:
        return AfestCores.mutedLight;
    }
  }

  String _rotuloTipo(String tipo) {
    switch (tipo) {
      case 'admin':
        return 'Administrador';
      case 'organizador':
        return 'Organizador';
      case 'prestador':
        return 'Prestador';
      case 'lojista':
        return 'Lojista';
      case 'estabelecimento':
        return 'Estabelecimento';
      case 'artista':
        return 'Artista';
      default:
        return 'Usuário';
    }
  }

  Future<void> _editarTipo(UsuarioModel usuario) async {
    final meuId = context.read<AuthProvedor>().usuarioAtual?.id;
    if (usuario.id == meuId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não é permitido alterar o próprio tipo de conta.'),
        ),
      );
      return;
    }
    var selecionado = usuario.cargo;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tipo de conta'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                usuario.nome,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(usuario.email, style: const TextStyle(fontSize: 11)),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: selecionado,
                decoration: const InputDecoration(labelText: 'Função principal'),
                items: _tipos
                    .map(
                      (tipo) => DropdownMenuItem(
                        value: tipo,
                        child: Text(_rotuloTipo(tipo)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selecionado = v);
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'A alteração é validada e registrada no servidor.',
                style: TextStyle(fontSize: 10),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    if (confirmar != true || !mounted) return;
    if (usuario.id == null || selecionado == usuario.cargo) return;
    setState(() => _processando = usuario.id);
    try {
      await _repo.alterarTipoUsuario(usuario.id!, selecionado);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tipo de conta atualizado para ${_rotuloTipo(selecionado)}.')),
      );
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Erros.mensagem(e, fallback: 'Não foi possível alterar o tipo de conta.'))),
      );
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _editarFuncoes(UsuarioModel usuario) async {
    final id = usuario.id;
    if (id == null) return;
    final atuais = {...?_funcoes[id]};
    final selecionadas = {...atuais};
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Funções extras'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${usuario.nome} • ${usuario.email}',
                style: const TextStyle(fontSize: 11),
              ),
              const SizedBox(height: 8),
              ..._funcoesExtras.map(
                (funcao) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: selecionadas.contains(funcao),
                  onChanged: (v) {
                    setDialogState(() {
                      if (v == true) {
                        selecionadas.add(funcao);
                      } else {
                        selecionadas.remove(funcao);
                      }
                    });
                  },
                  title: Text(
                    _rotuloTipo(funcao),
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: const Text(
                    'Permite acumular funções sem duplicar a conta.',
                    style: TextStyle(fontSize: 10),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _processando = id);
    try {
      for (final funcao in _funcoesExtras) {
        final tinha = atuais.contains(funcao);
        final tem = selecionadas.contains(funcao);
        if (tem && !tinha) {
          await _repo.atribuirFuncao(id, funcao, status: 'ativo');
        } else if (!tem && tinha) {
          await _repo.removerFuncao(id, funcao);
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Funções atualizadas.')));
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Erros.mensagem(e, fallback: 'Não foi possível atualizar as funções.'))),
      );
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _alterarStatus(UsuarioModel usuario, String novoStatus) async {
    final id = usuario.id;
    if (id == null) return;
    final meuId = context.read<AuthProvedor>().usuarioAtual?.id;
    if (id == meuId && novoStatus != 'ativo') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Você não pode suspender ou banir a própria conta.'),
        ),
      );
      return;
    }
    final motivoCtrl = TextEditingController();
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          novoStatus == 'banido'
              ? 'Banir conta?'
              : novoStatus == 'suspenso'
              ? 'Suspender conta?'
              : 'Reativar conta?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${usuario.nome} (${usuario.email})',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (novoStatus != 'ativo')
              TextField(
                controller: motivoCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Motivo (opcional)',
                ),
              ),
            if (novoStatus == 'banido')
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'A conta banida não acessa o app e seus perfis públicos ficam ocultos.',
                  style: TextStyle(fontSize: 10),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              novoStatus == 'ativo' ? 'Reativar' : 'Confirmar',
              style: TextStyle(
                color: novoStatus == 'ativo'
                    ? AfestCores.success
                    : AfestCores.danger,
              ),
            ),
          ),
        ],
      ),
    );
    final motivo = motivoCtrl.text.trim();
    if (confirmar != true || !mounted) return;
    setState(() => _processando = id);
    try {
      await _repo.alterarStatusUsuario(
        id,
        novoStatus,
        motivo: motivo.isEmpty ? null : motivo,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            novoStatus == 'ativo'
                ? 'Conta reativada.'
                : novoStatus == 'banido'
                ? 'Conta banida.'
                : 'Conta suspensa.',
          ),
        ),
      );
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Erros.mensagem(e, fallback: 'Não foi possível alterar o status da conta.'))),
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
        appBar: AppBar(title: const Text('Usuários e contas')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }
    final termo = _termo.trim().toLowerCase();
    final lista = _usuarios.where((u) {
      if (termo.isEmpty) return true;
      return u.nome.toLowerCase().contains(termo) ||
          u.email.toLowerCase().contains(termo) ||
          (u.telefone ?? '').toLowerCase().contains(termo);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuários e contas'),
        actions: [
          IconButton(
            onPressed: _carregar,
            tooltip: 'Atualizar',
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
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
            children: [
              TextField(
                controller: _busca,
                onChanged: (v) => setState(() => _termo = v),
                decoration: const InputDecoration(
                  hintText: 'Buscar por nome, e-mail ou telefone',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${lista.length} conta(s)',
                style: TextStyle(
                  fontSize: 11,
                  color: escuro
                      ? AfestCores.mutedDark
                      : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 8),
              if (_erro != null) AdminErroBox(mensagem: _erro!, onTentar: _carregar),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (lista.isEmpty)
                const AdminVazio(
                  icone: Icons.people_outline_rounded,
                  titulo: 'Nenhum usuário encontrado',
                  subtitulo: 'Ajuste a busca ou verifique se há contas cadastradas.',
                )
              else
                ...lista.map((usuario) {
                  final id = usuario.id ?? '';
                  final ocupado = _processando == id;
                  final funcoesAtivas = _funcoes[id] ?? <String>{};
                  final corStatus = adminCorStatus(usuario.status);
                  return AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AvatarUsuario(
                              nome: usuario.nome,
                              url: usuario.avatarUrl,
                              raio: 22,
                              borda: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    usuario.nome,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    usuario.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: escuro
                                          ? AfestCores.mutedDark
                                          : AfestCores.mutedLight,
                                    ),
                                  ),
                                  if ((usuario.telefone ?? '').isNotEmpty)
                                    Text(
                                      usuario.telefone!,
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
                              label: _rotuloTipo(usuario.cargo),
                              color: _corTipo(usuario.cargo),
                            ),
                            AdminBadge(
                              label: adminRotuloStatus(usuario.status),
                              color: corStatus,
                            ),
                            ...funcoesAtivas.map(
                              (f) => AdminBadge(
                                label: '+ ${_rotuloTipo(f)}',
                                color: _corTipo(f),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 2,
                          runSpacing: 2,
                          children: [
                            TextButton(
                              onPressed: ocupado
                                  ? null
                                  : () => _editarTipo(usuario),
                              child: const Text(
                                'Editar tipo',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                            TextButton(
                              onPressed: ocupado
                                  ? null
                                  : () => _editarFuncoes(usuario),
                              child: const Text(
                                'Funções extras',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                            if (usuario.status == 'ativo') ...[
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _alterarStatus(usuario, 'suspenso'),
                                child: const Text(
                                  'Suspender',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AfestCores.amber,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _alterarStatus(usuario, 'banido'),
                                child: const Text(
                                  'Banir',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AfestCores.danger,
                                  ),
                                ),
                              ),
                            ],
                            if (usuario.status == 'suspenso') ...[
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _alterarStatus(usuario, 'ativo'),
                                child: const Text(
                                  'Reativar',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AfestCores.success,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _alterarStatus(usuario, 'banido'),
                                child: const Text(
                                  'Banir',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AfestCores.danger,
                                  ),
                                ),
                              ),
                            ],
                            if (usuario.status == 'banido')
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _alterarStatus(usuario, 'ativo'),
                                child: const Text(
                                  'Reativar',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AfestCores.success,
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

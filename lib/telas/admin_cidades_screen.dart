import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/widgets/admin_ui.dart';

class AdminCidadesScreen extends StatefulWidget {
  const AdminCidadesScreen({super.key});

  @override
  State<AdminCidadesScreen> createState() => _AdminCidadesScreenState();
}

class _AdminCidadesScreenState extends State<AdminCidadesScreen> {
  final _repo = CidadeRepositorio();
  List<CidadeModel> _lista = [];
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
        _erro = 'Não foi possível carregar as cidades. $e';
        _carregando = false;
      });
    }
  }

  void _avisar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _atualizarApp() async {
    if (!mounted) return;
    try {
      await context.read<ConteudoProvedor>().carregar(forcar: true);
    } catch (_) {}
  }

  Future<void> _abrirDialog([CidadeModel? cidade]) async {
    final nomeCtrl = TextEditingController(text: cidade?.nome ?? '');
    final estadoCtrl = TextEditingController(text: cidade?.estado ?? '');
    final ufCtrl = TextEditingController(text: cidade?.uf ?? '');
    var ativo = cidade != null ? cidade.ativo == 1 : true;
    final formKey = GlobalKey<FormState>();

    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(cidade == null ? 'Nova cidade' : 'Editar cidade'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nomeCtrl,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome da cidade'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Nome da cidade',
                      prefixIcon: Icon(Icons.location_city_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: estadoCtrl,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o estado'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Estado',
                      prefixIcon: Icon(Icons.map_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: ufCtrl,
                    maxLength: 2,
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) => (v == null || v.trim().length != 2)
                        ? 'UF com 2 letras'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'UF',
                      counterText: '',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: ativo,
                    onChanged: (v) => setDialogState(() => ativo = v),
                    title: const Text(
                      'Cidade publicada no app',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: const Text(
                      'Cidades desativadas continuam no histórico, mas saem do seletor e bloqueiam novos eventos.',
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
      estado: estadoCtrl.text.trim(),
      uf: ufCtrl.text.trim().toUpperCase(),
      ativo: ativo,
    );
    nomeCtrl.dispose();
    estadoCtrl.dispose();
    ufCtrl.dispose();
    if (salvar != true || !mounted) return;

    setState(() => _processando = cidade?.id ?? 'nova');
    try {
      await _repo.salvarAdmin(
        id: cidade?.id,
        nome: dados.nome,
        estado: dados.estado,
        uf: dados.uf,
        ativo: dados.ativo,
      );
      _avisar(cidade == null ? 'Cidade criada.' : 'Cidade atualizada.');
      await _carregar();
      await _atualizarApp();
    } catch (e) {
      _avisar(
        Erros.mensagem(e, fallback: 'Não foi possível salvar a cidade.'),
      );
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _excluir(CidadeModel cidade) async {
    if (cidade.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir cidade?'),
        content: Text(
          '"${cidade.nome} (${cidade.uf})" só pode ser excluída se não houver usuários, profissionais, lojistas, serviços, eventos ou moderadores vinculados. Para ocultar do app, desative a cidade.',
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
    setState(() => _processando = cidade.id);
    try {
      await _repo.excluirAdmin(cidade.id!);
      _avisar('Cidade excluída.');
      await _carregar();
      await _atualizarApp();
    } catch (e) {
      _avisar(
        Erros.mensagem(e, fallback: 'Não foi possível excluir a cidade.'),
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
        appBar: AppBar(title: const Text('Cidades')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cidades'),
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
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Nova cidade'),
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
                'Cidades publicadas aparecem no seletor da página inicial sem precisar atualizar o aplicativo.',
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
                  icone: Icons.location_city_outlined,
                  titulo: 'Nenhuma cidade cadastrada',
                  subtitulo: 'Cadastre a primeira cidade para liberar eventos e serviços.',
                )
              else
                ..._lista.map((cidade) {
                  final ocupado = _processando == cidade.id;
                  final ativa = cidade.ativo == 1;
                  return AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                cidade.nome,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AdminBadge(
                              label: ativa ? 'Publicada' : 'Desativada',
                              color: ativa
                                  ? AfestCores.success
                                  : AfestCores.mutedLight,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${cidade.estado} • ${cidade.uf}',
                          style: TextStyle(
                            fontSize: 11,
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
                                  : () => _abrirDialog(cidade),
                              child: const Text(
                                'Editar',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                            TextButton(
                              onPressed: ocupado
                                  ? null
                                  : () => _excluir(cidade),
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

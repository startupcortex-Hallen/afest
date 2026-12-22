import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/preferencias.dart';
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
import 'package:afest/widgets/botao_gradiente.dart';

class MeuPerfilProfissionalScreen extends StatefulWidget {
  const MeuPerfilProfissionalScreen({super.key});

  @override
  State<MeuPerfilProfissionalScreen> createState() =>
      _MeuPerfilProfissionalScreenState();
}

class _MeuPerfilProfissionalScreenState
    extends State<MeuPerfilProfissionalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _telefone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _instagram = TextEditingController();
  final _site = TextEditingController();

  final _categoriaRepo = CategoriaProfissionalRepositorio();
  final _cidadeRepo = CidadeRepositorio();
  final _profissionalRepo = ProfissionalRepositorio();
  final _servicoRepo = ServicoRepositorio();

  List<CategoriaProfissionalModel> _categorias = [];
  List<CidadeModel> _cidades = [];
  List<ServicoModel> _servicos = [];
  ProfissionalModel? _perfilAtual;
  String? _categoriaId;
  String? _cidadeId;
  bool _disponivel = true;
  bool _carregando = true;
  bool _salvando = false;
  bool _removendo = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _telefone.dispose();
    _whatsapp.dispose();
    _instagram.dispose();
    _site.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final auth = context.read<AuthProvedor>();
    final profileId = auth.usuarioAtual?.id;
    if (profileId == null) {
      setState(() {
        _carregando = false;
        _erro = 'Entre na sua conta para acessar o perfil profissional.';
      });
      return;
    }
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final resultados = await Future.wait([
        _categoriaRepo.listarAtivas(),
        _cidadeRepo.listarAtivas(),
        _profissionalRepo.buscarPorProfileId(profileId),
        _servicoRepo.listarMeus(profileId),
      ]);
      if (!mounted) return;
      final categorias = resultados[0] as List<CategoriaProfissionalModel>;
      final cidades = resultados[1] as List<CidadeModel>;
      final perfil = resultados[2] as ProfissionalModel?;
      final servicos = resultados[3] as List<ServicoModel>;

      if (perfil != null) {
        _nome.text = perfil.nomeProfissional;
        _descricao.text = perfil.descricao ?? '';
        _telefone.text = perfil.telefone ?? '';
        _whatsapp.text = perfil.whatsapp ?? '';
        _instagram.text = perfil.instagram ?? '';
        _site.text = perfil.site ?? '';
        _categoriaId = perfil.categoriaId;
        _cidadeId = perfil.cidadeId;
        _disponivel = perfil.disponivel;
      } else {
        _nome.text = auth.usuarioAtual?.nome ?? '';
        final idSalvo = AppPreferencias.cidadeId;
        for (final cidade in cidades) {
          if (idSalvo != null && cidade.id == idSalvo) {
            _cidadeId = cidade.id;
            break;
          }
        }
        _cidadeId ??= cidades.isNotEmpty ? cidades.first.id : null;
        _categoriaId ??= categorias.isNotEmpty ? categorias.first.id : null;
        _disponivel = true;
      }

      setState(() {
        _categorias = categorias;
        _cidades = cidades;
        _perfilAtual = perfil;
        _servicos = servicos;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar seu perfil profissional. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _recarregarPerfilEsalvar() async {
    final profileId = context.read<AuthProvedor>().usuarioAtual?.id;
    if (profileId == null) return;
    final perfil = await _profissionalRepo.buscarPorProfileId(profileId);
    final servicos = await _servicoRepo.listarMeus(profileId);
    if (!mounted) return;
    setState(() {
      _perfilAtual = perfil;
      _servicos = servicos;
    });
  }

  Future<void> _salvarPerfil() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final profileId = context.read<AuthProvedor>().usuarioAtual?.id;
    if (profileId == null) return;
    if (_categoriaId == null) {
      setState(() => _erro = 'Selecione sua profissão.');
      return;
    }
    if (_cidadeId == null && _cidades.isNotEmpty) {
      setState(() => _erro = 'Selecione sua cidade.');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await _profissionalRepo.salvarMeu(
        profileId: profileId,
        categoriaId: _categoriaId!,
        nomeProfissional: _nome.text.trim(),
        descricao: _descricao.text,
        cidadeId: _cidadeId,
        telefone: _telefone.text,
        whatsapp: _whatsapp.text,
        instagram: _instagram.text,
        site: _site.text,
        disponivel: _disponivel,
        existente: _perfilAtual != null,
      );
      await _recarregarPerfilEsalvar();
      if (!mounted) return;
      final status = _perfilAtual?.statusAprovacao ?? 'pendente';
      final mensagem = status == 'aprovado'
          ? 'Perfil profissional salvo.'
          : 'Perfil salvo! O cadastro fica em análise até a aprovação da administração.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagem)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível salvar o perfil. $e');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _removerPerfil() async {
    final perfil = _perfilAtual;
    final profileId = context.read<AuthProvedor>().usuarioAtual?.id;
    if (perfil == null || profileId == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover perfil profissional?'),
        content: const Text(
          'Seu perfil e seus serviços deixarão de aparecer na aba Serviços. Sua conta continua ativa.',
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
    setState(() {
      _removendo = true;
      _erro = null;
    });
    try {
      for (final servico in _servicos) {
        if (servico.id != null) {
          await _servicoRepo.deletar(servico.id!);
        }
      }
      await _profissionalRepo.deletarMeu(profileId);
      if (!mounted) return;
      setState(() {
        _perfilAtual = null;
        _servicos = [];
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Perfil profissional removido.')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível remover o perfil. $e');
    } finally {
      if (mounted) setState(() => _removendo = false);
    }
  }

  Future<void> _abrirDialogServico([ServicoModel? servico]) async {
    if (_perfilAtual == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Salve seu perfil profissional antes de cadastrar serviços.'),
        ),
      );
      return;
    }
    final nomeCtrl = TextEditingController(text: servico?.nome ?? '');
    final descCtrl = TextEditingController(text: servico?.descricao ?? '');
    final subCtrl = TextEditingController(text: servico?.subcategoria ?? '');
    final precoCtrl = TextEditingController(
      text: servico != null
          ? servico.preco.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    var precoTipo = servico?.precoTipo ?? 'por_evento';
    var disponivel = servico == null ? true : servico.disponivel == 1;
    final formKey = GlobalKey<FormState>();

    final dados = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(servico == null ? 'Adicionar serviço' : 'Editar serviço'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nomeCtrl,
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Informe o nome do serviço'
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Nome do serviço',
                      prefixIcon: Icon(Icons.work_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Descrição (opcional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: subCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Especialidade (opcional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: precoCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (v) {
                      final texto = (v ?? '')
                          .trim()
                          .replaceAll('R\$', '')
                          .replaceAll('.', '')
                          .replaceAll(',', '.');
                      final valor = double.tryParse(texto);
                      return (valor == null || valor < 0)
                          ? 'Informe um preço válido'
                          : null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Preço (R\$)',
                      prefixIcon: Icon(Icons.attach_money_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: precoTipo,
                    decoration: const InputDecoration(
                      labelText: 'Cobrança',
                      prefixIcon: Icon(Icons.schedule_rounded),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'por_evento',
                        child: Text('Por evento'),
                      ),
                      DropdownMenuItem(
                        value: 'por_hora',
                        child: Text('Por hora'),
                      ),
                      DropdownMenuItem(
                        value: 'por_pessoa',
                        child: Text('Por pessoa'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => precoTipo = v);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: disponivel,
                    onChanged: (v) => setDialogState(() => disponivel = v),
                    title: const Text(
                      'Disponível para eventos',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final texto = precoCtrl.text
                    .trim()
                    .replaceAll('R\$', '')
                    .replaceAll('.', '')
                    .replaceAll(',', '.');
                Navigator.pop(ctx, {
                  'nome': nomeCtrl.text.trim(),
                  'descricao': descCtrl.text.trim(),
                  'subcategoria': subCtrl.text.trim(),
                  'preco': double.tryParse(texto) ?? 0,
                  'precoTipo': precoTipo,
                  'disponivel': disponivel,
                });
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    nomeCtrl.dispose();
    descCtrl.dispose();
    subCtrl.dispose();
    precoCtrl.dispose();
    if (dados == null || !mounted) return;

    final profileId = context.read<AuthProvedor>().usuarioAtual?.id;
    if (profileId == null) return;
    String? categoriaNome;
    for (final categoria in _categorias) {
      if (categoria.id == _categoriaId) {
        categoriaNome = categoria.nome;
        break;
      }
    }
    categoriaNome ??= _perfilAtual?.categoriaNome;
    final modelo = ServicoModel(
      id: servico?.id,
      prestadorId: profileId,
      nome: dados['nome'] as String,
      descricao: (dados['descricao'] as String).isEmpty
          ? null
          : dados['descricao'] as String,
      subcategoria: (dados['subcategoria'] as String).isEmpty
          ? null
          : dados['subcategoria'] as String,
      preco: dados['preco'] as double,
      categoria: categoriaNome,
      disponivel: (dados['disponivel'] as bool) ? 1 : 0,
      precoTipo: dados['precoTipo'] as String,
      cidadeId: _cidadeId,
    );
    setState(() => _salvando = true);
    try {
      if (servico == null) {
        await _servicoRepo.inserir(modelo);
      } else {
        await _servicoRepo.atualizar(modelo);
      }
      await _recarregarPerfilEsalvar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Serviço salvo. Serviços novos ou alterados passam por aprovação.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível salvar o serviço. $e');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _removerServico(ServicoModel servico) async {
    if (servico.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir serviço?'),
        content: Text('O serviço "${servico.nome}" será removido.'),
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
    setState(() => _erro = null);
    try {
      await _servicoRepo.deletar(servico.id!);
      await _recarregarPerfilEsalvar();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Serviço excluído.')));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível excluir o serviço. $e');
    }
  }

  Color _corStatus(String status) {
    switch (status) {
      case 'aprovado':
        return AfestCores.success;
      case 'rejeitado':
      case 'suspenso':
        return AfestCores.danger;
      default:
        return AfestCores.amber;
    }
  }

  String _rotuloStatus(String status) {
    switch (status) {
      case 'aprovado':
        return 'Aprovado';
      case 'rejeitado':
        return 'Rejeitado';
      case 'suspenso':
        return 'Suspenso';
      default:
        return 'Em análise';
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final perfil = _perfilAtual;

    return Scaffold(
      appBar: AppBar(title: const Text('Meu perfil profissional')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
                children: [
                  if (perfil != null) _CartaoSituacao(perfil: perfil),
                  if (perfil == null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AfestCores.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AfestCores.primary,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Informe sua profissão e seus dados. Seu perfil só aparece na aba Serviços depois da aprovação administrativa.',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          key: ValueKey('cat-${_categoriaId ?? ''}'),
                          initialValue: _categoriaId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Profissão',
                            prefixIcon: Icon(Icons.work_outline_rounded),
                          ),
                          items: [
                            ..._categorias.map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.nome),
                              ),
                            ),
                            if (_categoriaId != null &&
                                !_categorias.any((c) => c.id == _categoriaId))
                              DropdownMenuItem(
                                value: _categoriaId,
                                child: Text(
                                  perfil?.categoriaNome ?? 'Profissão atual',
                                ),
                              ),
                          ],
                          validator: (v) =>
                              v == null ? 'Selecione sua profissão' : null,
                          onChanged: (v) => setState(() => _categoriaId = v),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nome,
                          validator: (v) =>
                              (v == null || v.trim().length < 2)
                              ? 'Informe seu nome profissional'
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Nome profissional',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descricao,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            labelText: 'Sobre seu trabalho (opcional)',
                            alignLabelWithHint: true,
                            prefixIcon: Icon(Icons.notes_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: ValueKey('cid-${_cidadeId ?? ''}'),
                          initialValue: _cidadeId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Cidade de atendimento',
                            prefixIcon: Icon(Icons.location_city_rounded),
                          ),
                          items: [
                            ..._cidades.map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text('${c.nome} (${c.uf})'),
                              ),
                            ),
                            if (_cidadeId != null &&
                                !_cidades.any((c) => c.id == _cidadeId))
                              DropdownMenuItem(
                                value: _cidadeId,
                                child: Text(
                                  perfil?.cidadeNome ?? 'Cidade atual',
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() => _cidadeId = v),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _telefone,
                          keyboardType: TextInputType.phone,
                          validator: validarTelefone,
                          decoration: const InputDecoration(
                            labelText: 'Telefone (opcional)',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _whatsapp,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'WhatsApp (opcional)',
                            prefixIcon: Icon(Icons.chat_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _instagram,
                          decoration: const InputDecoration(
                            labelText: 'Instagram (opcional)',
                            prefixIcon: Icon(Icons.camera_alt_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _site,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Site ou portfólio (opcional)',
                            prefixIcon: Icon(Icons.language_rounded),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _disponivel,
                          onChanged: (v) => setState(() => _disponivel = v),
                          secondary: const Icon(
                            Icons.event_available_rounded,
                            color: AfestCores.primary,
                          ),
                          title: const Text(
                            'Disponível para novos eventos',
                            style: TextStyle(fontSize: 13),
                          ),
                          subtitle: const Text(
                            'Você pode pausar sua disponibilidade quando quiser.',
                            style: TextStyle(fontSize: 10),
                          ),
                        ),
                        if (_erro != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AfestCores.danger.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _erro!,
                              style: const TextStyle(
                                color: AfestCores.danger,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        BotaoGradiente(
                          texto: perfil == null
                              ? 'Cadastrar perfil profissional'
                              : 'Salvar alterações',
                          icone: Icons.save_rounded,
                          carregando: _salvando,
                          onPressed: _salvarPerfil,
                        ),
                        if (perfil != null) ...[
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: _removendo ? null : _removerPerfil,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AfestCores.danger,
                              size: 18,
                            ),
                            label: const Text(
                              'Remover meu perfil profissional',
                              style: TextStyle(
                                color: AfestCores.danger,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Meus serviços',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: escuro
                                ? Colors.white
                                : AfestCores.textLight,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: perfil == null || _salvando
                            ? null
                            : () => _abrirDialogServico(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Adicionar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (perfil == null)
                    Text(
                      'Salve o perfil profissional para cadastrar serviços.',
                      style: TextStyle(
                        fontSize: 11,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    )
                  else if (_servicos.isEmpty)
                    Text(
                      'Nenhum serviço cadastrado ainda.',
                      style: TextStyle(
                        fontSize: 12,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    )
                  else
                    ..._servicos.map(
                      (servico) => _CartaoServico(
                        servico: servico,
                        corStatus: _corStatus(servico.statusAprovacao ?? 'pendente'),
                        rotuloStatus: _rotuloStatus(
                          servico.statusAprovacao ?? 'pendente',
                        ),
                        onEditar: () => _abrirDialogServico(servico),
                        onExcluir: () => _removerServico(servico),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _CartaoSituacao extends StatelessWidget {
  final ProfissionalModel perfil;

  const _CartaoSituacao({required this.perfil});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final aprovado = perfil.aprovado;
    final cor = aprovado
        ? AfestCores.success
        : (perfil.statusAprovacao == 'rejeitado' ||
                  perfil.statusAprovacao == 'suspenso'
              ? AfestCores.danger
              : AfestCores.amber);
    final rotulo = aprovado
        ? 'Perfil aprovado e visível na aba Serviços'
        : (perfil.statusAprovacao == 'rejeitado'
              ? 'Cadastro rejeitado'
              : perfil.statusAprovacao == 'suspenso'
              ? 'Perfil suspenso'
              : 'Cadastro em análise pela administração');
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                aprovado
                    ? Icons.verified_rounded
                    : Icons.hourglass_top_rounded,
                color: cor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  rotulo,
                  style: TextStyle(
                    color: cor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if ((perfil.motivoStatus ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              perfil.motivoStatus!,
              style: TextStyle(
                fontSize: 11,
                color: escuro ? Colors.white70 : AfestCores.textLight,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartaoServico extends StatelessWidget {
  final ServicoModel servico;
  final Color corStatus;
  final String rotuloStatus;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  const _CartaoServico({
    required this.servico,
    required this.corStatus,
    required this.rotuloStatus,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        servico.nome,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: corStatus.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        rotuloStatus,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: corStatus,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatarPreco(servico.preco)} • ${servico.disponivel == 1 ? 'Disponível' : 'Pausado'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: escuro
                        ? AfestCores.mutedDark
                        : AfestCores.mutedLight,
                  ),
                ),
                if ((servico.descricao ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    servico.descricao!.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: escuro
                          ? AfestCores.mutedDark
                          : AfestCores.mutedLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onEditar,
            tooltip: 'Editar serviço',
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
          IconButton(
            onPressed: onExcluir,
            tooltip: 'Excluir serviço',
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: AfestCores.danger,
            ),
          ),
        ],
      ),
    );
  }
}

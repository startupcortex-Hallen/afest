import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/usuario_model.dart';
import 'package:afest/dados/repositorios/estabelecimento_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/presenca_repositorio.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/admin_ui.dart';

class AdminBarreiras360Screen extends StatefulWidget {
  const AdminBarreiras360Screen({super.key});

  @override
  State<AdminBarreiras360Screen> createState() =>
      _AdminBarreiras360ScreenState();
}

class _AdminBarreiras360ScreenState extends State<AdminBarreiras360Screen> {
  final _estabRepo = EstabelecimentoRepositorio();
  final _eventoRepo = EventoRepositorio();
  final _presencaRepo = PresencaRepositorio();
  final _usuarioRepo = UsuarioRepositorio();

  List<EstabelecimentoModel> _estabelecimentos = [];
  List<CategoriaEstabelecimentoModel> _categorias = [];
  List<EventoModel> _eventos = [];
  List<Map<String, dynamic>> _presencas = [];
  List<UsuarioModel> _usuarios = [];
  Map<String, String> _vinculos = {};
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
        _estabRepo.listarAdmin(),
        _estabRepo.listarCategoriasTodas(),
        _eventoRepo.listarTodos(),
        _presencaRepo.listarAdminPresencas(),
        _usuarioRepo.listarTodos(),
        _estabRepo.listarVinculosAdmin(),
      ]);
      if (!mounted) return;
      setState(() {
        _estabelecimentos = resultados[0] as List<EstabelecimentoModel>;
        _categorias =
            resultados[1] as List<CategoriaEstabelecimentoModel>;
        _eventos = resultados[2] as List<EventoModel>
          ..sort(
            (a, b) => (b.dataInicio ?? DateTime(2000)).compareTo(
              a.dataInicio ?? DateTime(2000),
            ),
          );
        _presencas = resultados[3] as List<Map<String, dynamic>>;
        _usuarios = resultados[4] as List<UsuarioModel>;
        _vinculos = resultados[5] as Map<String, String>;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o Barreiras 360°. $e';
        _carregando = false;
      });
    }
  }

  void _avisar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  String? _estabelecimentoNomePorId(String? id) {
    if (id == null) return null;
    for (final e in _estabelecimentos) {
      if (e.id == id) return e.nome;
    }
    return null;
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
    return resultado;
  }

  Future<void> _abrirEditarEstab([EstabelecimentoModel? e]) async {
    final usuariosOrdenados = [..._usuarios]
      ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    var profileId = e?.profileId ?? '';
    var categoriaId = e?.categoriaId ?? '';
    var faixaPreco = e?.faixaPreco;
    var statusVerificacao = e?.statusVerificacao ?? 'parcial';
    var verificado = e?.verificado ?? false;
    var destaque = e?.destaque ?? false;
    final nomeCtrl = TextEditingController(text: e?.nome ?? '');
    final descCtrl = TextEditingController(text: e?.descricao ?? '');
    final endCtrl = TextEditingController(text: e?.endereco ?? '');
    final bairroCtrl = TextEditingController(text: e?.bairro ?? '');
    final latCtrl = TextEditingController(text: e?.latitude?.toString() ?? '');
    final lngCtrl = TextEditingController(text: e?.longitude?.toString() ?? '');
    final telCtrl = TextEditingController(text: e?.telefone ?? '');
    final zapCtrl = TextEditingController(text: e?.whatsapp ?? '');
    final fonteNomeCtrl = TextEditingController(text: e?.fonteNome ?? '');
    final fonteUrlCtrl = TextEditingController(text: e?.fonteUrl ?? '');
    final formKey = GlobalKey<FormState>();

    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(e == null ? 'Novo estabelecimento' : 'Editar estabelecimento'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (e == null)
                    DropdownButtonFormField<String>(
                      initialValue: profileId.isEmpty ? null : profileId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Conta do estabelecimento',
                      ),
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
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Selecione a conta responsável'
                          : null,
                      onChanged: (v) {
                        if (v != null) setDialogState(() => profileId = v);
                      },
                    ),
                  if (e != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Conta: ${e.profileNome ?? ''} • ${e.profileEmail ?? ''}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: categoriaId.isEmpty ? null : categoriaId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Categoria'),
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
                          child: Text(e?.categoriaNome ?? 'Categoria atual'),
                        ),
                    ],
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Selecione a categoria' : null,
                    onChanged: (v) {
                      if (v != null) setDialogState(() => categoriaId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nomeCtrl,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome'
                        : null,
                    decoration: const InputDecoration(labelText: 'Nome'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Descrição'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: endCtrl,
                    decoration: const InputDecoration(labelText: 'Endereço'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bairroCtrl,
                    decoration: const InputDecoration(labelText: 'Bairro'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: latCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Latitude',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: lngCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Longitude',
                          ),
                        ),
                      ),
                    ],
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
                  DropdownButtonFormField<int?>(
                    initialValue: faixaPreco,
                    decoration: const InputDecoration(
                      labelText: 'Faixa de preço',
                    ),
                    items: const [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Não informado'),
                      ),
                      DropdownMenuItem<int?>(value: 1, child: Text(r'R$')),
                      DropdownMenuItem<int?>(value: 2, child: Text(r'R$$')),
                      DropdownMenuItem<int?>(value: 3, child: Text(r'R$$$')),
                      DropdownMenuItem<int?>(value: 4, child: Text(r'R$$$$')),
                    ],
                    onChanged: (v) => setDialogState(() => faixaPreco = v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: fonteNomeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Fonte (nome)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: fonteUrlCtrl,
                    decoration: const InputDecoration(labelText: 'Fonte (URL)'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: statusVerificacao,
                    decoration: const InputDecoration(
                      labelText: 'Status de verificação',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'verificado',
                        child: Text('Verificado'),
                      ),
                      DropdownMenuItem(value: 'parcial', child: Text('Parcial')),
                      DropdownMenuItem(
                        value: 'desatualizado',
                        child: Text('Desatualizado'),
                      ),
                      DropdownMenuItem(
                        value: 'nao_confirmado',
                        child: Text('Não confirmado'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() => statusVerificacao = v);
                      }
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: verificado,
                    onChanged: (v) => setDialogState(() => verificado = v),
                    title: const Text(
                      'Verificado',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: destaque,
                    onChanged: (v) => setDialogState(() => destaque = v),
                    title: const Text(
                      'Destaque',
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
    if (salvar != true || !mounted) return;
    final dados = (
      nome: nomeCtrl.text.trim(),
      descricao: descCtrl.text.trim(),
      endereco: endCtrl.text.trim(),
      bairro: bairroCtrl.text.trim(),
      lat: double.tryParse(latCtrl.text.trim().replaceAll(',', '.')),
      lng: double.tryParse(lngCtrl.text.trim().replaceAll(',', '.')),
      telefone: telCtrl.text.trim(),
      whatsapp: zapCtrl.text.trim(),
      fonteNome: fonteNomeCtrl.text.trim(),
      fonteUrl: fonteUrlCtrl.text.trim(),
      profileId: profileId,
      categoriaId: categoriaId,
      faixaPreco: faixaPreco,
      statusVerificacao: statusVerificacao,
      verificado: verificado,
      destaque: destaque,
    );
    setState(() => _processando = e?.id ?? 'novo-estab');
    try {
      await _estabRepo.salvarAdmin(
        id: e?.id,
        profileId: dados.profileId,
        categoriaId: dados.categoriaId,
        nome: dados.nome,
        descricao: dados.descricao,
        endereco: dados.endereco,
        bairro: dados.bairro,
        latitude: dados.lat,
        longitude: dados.lng,
        telefone: dados.telefone,
        whatsapp: dados.whatsapp,
        faixaPreco: dados.faixaPreco,
        fonteNome: dados.fonteNome,
        fonteUrl: dados.fonteUrl,
        statusVerificacao: dados.statusVerificacao,
        verificado: dados.verificado,
        destaque: dados.destaque,
        statusAprovacao: e?.statusAprovacao ?? 'aprovado',
      );
      _avisar(e == null ? 'Estabelecimento criado.' : 'Estabelecimento atualizado.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível salvar o estabelecimento.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _abrirExtras(EstabelecimentoModel e) async {
    List<EstabelecimentoFotoModel> fotos = [];
    List<EstabelecimentoLinkModel> links = [];
    List<EstabelecimentoFonteModel> fontes = [];
    var carregando = true;
    final urlFoto = TextEditingController();
    final legendaFoto = TextEditingController();
    final linkValor = TextEditingController();
    final linkUrl = TextEditingController();
    var linkTipo = 'instagram';
    var fotoPrincipal = false;

    Future<void> recarregar() async {
      final r = await Future.wait([
        _estabRepo.listarFotosAdmin(e.id),
        _estabRepo.listarLinksAdmin(e.id),
        _estabRepo.listarFontesAdmin(e.id),
      ]);
      fotos = r[0] as List<EstabelecimentoFotoModel>;
      links = r[1] as List<EstabelecimentoLinkModel>;
      fontes = r[2] as List<EstabelecimentoFonteModel>;
    }

    await recarregar();
    carregando = false;
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Future<void> acao(Future<void> Function() fn, String ok) async {
            setSheet(() => carregando = true);
            try {
              await fn();
              await recarregar();
              _avisar(ok);
            } catch (err) {
              _avisar(Erros.mensagem(err, fallback: 'Não foi possível concluir a ação.'));
            } finally {
              setSheet(() => carregando = false);
            }
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                0,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.72,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fotos, links e fontes — ${e.nome}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (carregando)
                      const LinearProgressIndicator(minHeight: 2)
                    else
                      const SizedBox(height: 2),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView(
                        children: [
                          const Text(
                            'Fotos',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          ...fotos.map(
                            (f) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              leading: Icon(
                                f.principal
                                    ? Icons.star_rounded
                                    : Icons.photo_outlined,
                                color: AfestCores.primary,
                              ),
                              title: Text(
                                f.legenda ?? f.url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11),
                              ),
                              subtitle: Text(
                                f.url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 9),
                              ),
                              trailing: IconButton(
                                onPressed: () => acao(
                                  () => _estabRepo.excluirFotoAdmin(f.id),
                                  'Foto removida.',
                                ),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AfestCores.danger,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          TextField(
                            controller: urlFoto,
                            decoration: const InputDecoration(
                              labelText: 'URL da foto',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: legendaFoto,
                                  decoration: const InputDecoration(
                                    labelText: 'Legenda',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              Checkbox(
                                value: fotoPrincipal,
                                onChanged: (v) =>
                                    setSheet(() => fotoPrincipal = v ?? false),
                              ),
                              const Text(
                                'Principal',
                                style: TextStyle(fontSize: 10),
                              ),
                              TextButton(
                                onPressed: () {
                                  if (urlFoto.text.trim().isEmpty) return;
                                  acao(
                                    () => _estabRepo.adicionarFotoAdmin(
                                      estabelecimentoId: e.id,
                                      url: urlFoto.text.trim(),
                                      legenda: legendaFoto.text.trim().isEmpty
                                          ? null
                                          : legendaFoto.text.trim(),
                                      principal: fotoPrincipal,
                                    ),
                                    'Foto adicionada.',
                                  );
                                  urlFoto.clear();
                                  legendaFoto.clear();
                                },
                                child: const Text('Adicionar'),
                              ),
                            ],
                          ),
                          const Divider(),
                          const Text(
                            'Links e redes sociais',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          ...links.map(
                            (l) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: Text(
                                '${l.tipo}: ${l.valor}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              subtitle: l.url == null
                                  ? null
                                  : Text(
                                      l.url!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 9),
                                    ),
                              trailing: IconButton(
                                onPressed: () => acao(
                                  () => _estabRepo.excluirLinkAdmin(l.id),
                                  'Link removido.',
                                ),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AfestCores.danger,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              DropdownButton<String>(
                                value: linkTipo,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'instagram',
                                    child: Text('Instagram'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'facebook',
                                    child: Text('Facebook'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'site',
                                    child: Text('Site'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'whatsapp',
                                    child: Text('WhatsApp'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'telefone',
                                    child: Text('Telefone'),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null) setSheet(() => linkTipo = v);
                                },
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TextField(
                                  controller: linkValor,
                                  decoration: const InputDecoration(
                                    labelText: 'Valor/@',
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          TextField(
                            controller: linkUrl,
                            decoration: const InputDecoration(
                              labelText: 'URL (opcional)',
                              isDense: true,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                if (linkValor.text.trim().isEmpty) return;
                                acao(
                                  () => _estabRepo.salvarLinkAdmin(
                                    estabelecimentoId: e.id,
                                    tipo: linkTipo,
                                    valor: linkValor.text.trim(),
                                    url: linkUrl.text.trim().isEmpty
                                        ? null
                                        : linkUrl.text.trim(),
                                  ),
                                  'Link salvo.',
                                );
                                linkValor.clear();
                                linkUrl.clear();
                              },
                              child: const Text('Adicionar link'),
                            ),
                          ),
                          const Divider(),
                          const Text(
                            'Fontes registradas',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          if (fontes.isEmpty)
                            const Text(
                              'Nenhuma fonte registrada.',
                              style: TextStyle(fontSize: 11),
                            )
                          else
                            ...fontes.map(
                              (f) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                title: Text(
                                  f.fonteNome,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                subtitle: Text(
                                  '${f.statusVerificacao}${f.verificadoEm != null ? ' • ${f.verificadoEm}' : ''}',
                                  style: const TextStyle(fontSize: 9),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _abrirHorarios(EstabelecimentoModel e) async {
    final atuais = await _estabRepo.listarHorariosAdmin(e.id);
    if (!mounted) return;
    final abreCtrl = <int, TextEditingController>{};
    final fechaCtrl = <int, TextEditingController>{};
    final fechado = <int, bool>{};
    for (var dia = 1; dia <= 7; dia++) {
      EstabelecimentoHorarioModel? h;
      for (final item in atuais) {
        if (item.diaSemana == dia) {
          h = item;
          break;
        }
      }
      abreCtrl[dia] = TextEditingController(text: h?.abre ?? '');
      fechaCtrl[dia] = TextEditingController(text: h?.fecha ?? '');
      fechado[dia] = h?.fechado ?? false;
    }

    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Horários — ${e.nome}'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var dia = 1; dia <= 7; dia++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 68,
                            child: Text(
                              _diaSemana(dia),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: abreCtrl[dia],
                              enabled: !fechado[dia]!,
                              decoration: const InputDecoration(
                                hintText: 'HH:MM',
                                isDense: true,
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text('às', style: TextStyle(fontSize: 10)),
                          ),
                          Expanded(
                            child: TextField(
                              controller: fechaCtrl[dia],
                              enabled: !fechado[dia]!,
                              decoration: const InputDecoration(
                                hintText: 'HH:MM',
                                isDense: true,
                              ),
                            ),
                          ),
                          Checkbox(
                            value: fechado[dia]!,
                            onChanged: (v) => setDialogState(
                              () => fechado[dia] = v ?? false,
                            ),
                          ),
                          const Text('Fechado', style: TextStyle(fontSize: 9)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  const Text(
                    'Horários que passam da meia-noite podem ser cadastrados normalmente (ex.: 22:00 às 04:00).',
                    style: TextStyle(fontSize: 9),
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
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    if (salvar != true || !mounted) return;

    final lista = <Map<String, dynamic>>[];
    for (var dia = 1; dia <= 7; dia++) {
      final fech = fechado[dia] ?? false;
      final abre = abreCtrl[dia]!.text.trim();
      final fecha = fechaCtrl[dia]!.text.trim();
      if (!fech) {
        final regex = RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$');
        if (!regex.hasMatch(abre) || !regex.hasMatch(fecha)) {
          _avisar('Horário inválido em ${_diaSemana(dia)}. Use HH:MM.');
          return;
        }
      }
      lista.add({
        'dia_semana': dia,
        'fechado': fech,
        'abre': fech ? null : abre,
        'fecha': fech ? null : fecha,
        'observacao': null,
      });
    }
    setState(() => _processando = e.id);
    try {
      await _estabRepo.salvarHorariosAdmin(e.id, lista);
      _avisar('Horários salvos.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível salvar os horários.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  String _diaSemana(int dia) {
    const nomes = ['', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    return nomes[dia];
  }

  Future<void> _moderarEstab(EstabelecimentoModel e, String status) async {
    String? motivo;
    if (status == 'rejeitado' || status == 'suspenso') {
      motivo = await _pedirMotivo(
        status == 'rejeitado' ? 'Rejeitar estabelecimento' : 'Suspender estabelecimento',
        status == 'rejeitado' ? 'Rejeitar' : 'Suspender',
      );
      if (motivo == null) return;
    }
    setState(() => _processando = e.id);
    try {
      await _estabRepo.moderarAdmin(
        e.id,
        status,
        motivo: motivo == null || motivo.isEmpty ? null : motivo,
      );
      _avisar('Situação do estabelecimento atualizada.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível moderar o estabelecimento.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _alternarVerificado(EstabelecimentoModel e) async {
    setState(() => _processando = e.id);
    try {
      await _estabRepo.moderarAdmin(
        e.id,
        e.statusAprovacao,
        verificado: !e.verificado,
      );
      _avisar(e.verificado ? 'Verificação removida.' : 'Estabelecimento verificado.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível alterar a verificação.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _alternarDestaque(EstabelecimentoModel e) async {
    setState(() => _processando = e.id);
    try {
      await _estabRepo.definirDestaqueAdmin(e.id, !e.destaque);
      _avisar(e.destaque ? 'Destaque removido.' : 'Estabelecimento destacado.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível alterar o destaque.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _excluirEstab(EstabelecimentoModel e) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir estabelecimento?'),
        content: Text(
          '"${e.nome}" e seus dados vinculados (fotos, horários, links, favoritos) serão removidos. A conta continua ativa.',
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
    setState(() => _processando = e.id);
    try {
      await _estabRepo.excluirAdmin(e.id);
      _avisar('Estabelecimento excluído.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível excluir o estabelecimento.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _abrirCategoria([CategoriaEstabelecimentoModel? c]) async {
    final nomeCtrl = TextEditingController(text: c?.nome ?? '');
    final slugCtrl = TextEditingController(text: c?.slug ?? '');
    final iconeCtrl = TextEditingController(text: c?.icone ?? '');
    final ordemCtrl = TextEditingController(text: '${c?.ordem ?? 0}');
    var ativo = c?.ativo ?? true;
    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(c == null ? 'Nova categoria' : 'Editar categoria'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nomeCtrl,
                decoration: const InputDecoration(labelText: 'Nome'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: slugCtrl,
                decoration: const InputDecoration(
                  labelText: 'Slug (opcional)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: iconeCtrl,
                decoration: const InputDecoration(labelText: 'Ícone'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ordemCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Ordem'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: ativo,
                onChanged: (v) => setDialogState(() => ativo = v ?? true),
                title: const Text('Ativa', style: TextStyle(fontSize: 13)),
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
    if (salvar != true || !mounted) return;
    if (nomeCtrl.text.trim().isEmpty) {
      _avisar('Informe o nome da categoria.');
      return;
    }
    setState(() => _processando = c?.id ?? 'nova-cat');
    try {
      await _estabRepo.salvarCategoriaAdmin(
        id: c?.id,
        nome: nomeCtrl.text.trim(),
        slug: slugCtrl.text.trim().isEmpty ? null : slugCtrl.text.trim(),
        icone: iconeCtrl.text.trim().isEmpty ? null : iconeCtrl.text.trim(),
        ordem: int.tryParse(ordemCtrl.text.trim()) ?? 0,
        ativo: ativo,
      );
      _avisar(c == null ? 'Categoria criada.' : 'Categoria atualizada.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível salvar a categoria.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _excluirCategoria(CategoriaEstabelecimentoModel c) async {
    if (c.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir categoria?'),
        content: Text(
          'A categoria "${c.nome}" só pode ser excluída se não houver estabelecimentos vinculados.',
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
    setState(() => _processando = c.id);
    try {
      await _estabRepo.excluirCategoriaAdmin(c.id!);
      _avisar('Categoria excluída.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível excluir a categoria.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _abrirVerificarEvento(EventoModel ev) async {
    final id = ev.id;
    if (id == null) return;
    var status = ev.statusVerificacao;
    var destaque = ev.destaque;
    final fonteNomeCtrl = TextEditingController(text: ev.fonteNome ?? '');
    final fonteUrlCtrl = TextEditingController(text: ev.fonteUrl ?? '');
    final ingressoCtrl = TextEditingController(
      text: ev.informacaoIngresso ?? '',
    );
    final atracoesCtrl = TextEditingController(text: ev.atracoes ?? '');
    final salvar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Verificar evento — ${ev.titulo}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Status de verificação',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'verificado',
                      child: Text('Verificado'),
                    ),
                    DropdownMenuItem(value: 'parcial', child: Text('Parcial')),
                    DropdownMenuItem(
                      value: 'desatualizado',
                      child: Text('Desatualizado'),
                    ),
                    DropdownMenuItem(
                      value: 'nao_verificado',
                      child: Text('Não verificado'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => status = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: fonteNomeCtrl,
                  decoration: const InputDecoration(labelText: 'Fonte (nome)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: fonteUrlCtrl,
                  decoration: const InputDecoration(labelText: 'Fonte (URL)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ingressoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Informação de ingresso',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: atracoesCtrl,
                  decoration: const InputDecoration(labelText: 'Atrações'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: destaque,
                  onChanged: (v) => setDialogState(() => destaque = v ?? false),
                  title: const Text('Destaque', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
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
    if (salvar != true || !mounted) return;
    setState(() => _processando = id);
    try {
      await _eventoRepo.verificar360(
        id,
        statusVerificacao: status,
        fonteNome: fonteNomeCtrl.text.trim().isEmpty
            ? null
            : fonteNomeCtrl.text.trim(),
        fonteUrl: fonteUrlCtrl.text.trim().isEmpty
            ? null
            : fonteUrlCtrl.text.trim(),
        informacaoIngresso: ingressoCtrl.text.trim().isEmpty
            ? null
            : ingressoCtrl.text.trim(),
        atracoes: atracoesCtrl.text.trim().isEmpty
            ? null
            : atracoesCtrl.text.trim(),
        destaque: destaque,
      );
      _avisar('Evento atualizado.');
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível atualizar o evento.'));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Future<void> _abrirVincularEvento(EventoModel ev) async {
    final eventoId = ev.id;
    if (eventoId == null) return;
    final atualId = _vinculos[eventoId];
    var selecionado = atualId ?? '';
    final salvar = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Estabelecimento do evento'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ev.titulo,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selecionado.isEmpty ? null : selecionado,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Estabelecimento'),
                items: _estabelecimentos
                    .where((e) => e.statusAprovacao == 'aprovado')
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.id,
                        child: Text(e.nome, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selecionado = v);
                },
              ),
            ],
          ),
          actions: [
            if (atualId != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'desvincular'),
                child: const Text(
                  'Desvincular',
                  style: TextStyle(color: AfestCores.danger),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: selecionado.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, selecionado),
              child: const Text('Vincular'),
            ),
          ],
        ),
      ),
    );
    if (salvar == null || !mounted) return;
    setState(() => _processando = eventoId);
    try {
      if (salvar == 'desvincular') {
        await _estabRepo.desvincularEventoAdmin(eventoId);
        _avisar('Evento desvinculado.');
      } else {
        await _estabRepo.vincularEventoAdmin(salvar, eventoId);
        _avisar('Evento vinculado.');
      }
      await _carregar();
    } catch (err) {
      _avisar(Erros.mensagem(err, fallback: 'Não foi possível atualizar o vínculo.'));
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
        appBar: AppBar(title: const Text('Barreiras 360°')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }
    final confirmados = _presencas
        .where((p) => p['status'] == 'confirmado')
        .length;
    final interessados = _presencas
        .where((p) => p['status'] == 'interesse')
        .length;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Barreiras 360°'),
          actions: [
            IconButton(
              onPressed: _carregar,
              tooltip: 'Atualizar',
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            labelColor: AfestCores.primary,
            indicatorColor: AfestCores.primary,
            unselectedLabelColor: AfestCores.mutedLight,
            tabs: [
              Tab(text: 'Estabelecimentos'),
              Tab(text: 'Eventos'),
              Tab(text: 'Categorias'),
              Tab(text: 'Presenças'),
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
                    _abaEstabelecimentos(escuro),
                    _abaEventos(escuro),
                    _abaCategorias(escuro),
                    _abaPresencas(escuro, confirmados, interessados),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _abaEstabelecimentos(bool escuro) {
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
        children: [
          if (_erro != null) AdminErroBox(mensagem: _erro!, onTentar: _carregar),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_estabelecimentos.length} estabelecimento(s)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: () => _abrirEditarEstab(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Novo'),
              ),
            ],
          ),
          if (_estabelecimentos.isEmpty)
            const AdminVazio(
              icone: Icons.storefront_outlined,
              titulo: 'Nenhum estabelecimento',
              subtitulo: 'Cadastre ou aguarde cadastros enviados pelos estabelecimentos.',
            )
          else
            ..._estabelecimentos.map((e) {
              final ocupado = _processando == e.id;
              final status = e.statusAprovacao;
              return AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.nome,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        AdminBadge(
                          label: adminRotuloStatus(status),
                          color: adminCorStatus(status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${e.categoriaNome ?? ''} • ${e.enderecoCompleto}',
                      style: TextStyle(
                        fontSize: 10,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (e.verificado)
                          const AdminBadge(
                            label: 'Verificado',
                            color: AfestCores.accent,
                          ),
                        if (e.destaque)
                          const AdminBadge(
                            label: 'Destaque',
                            color: AfestCores.amber,
                          ),
                        AdminBadge(
                          label: e.statusVerificacao,
                          color: e.statusVerificacao == 'verificado'
                              ? AfestCores.success
                              : AfestCores.amber,
                        ),
                        AdminBadge(
                          label: '${e.favoritosCount} favorito(s)',
                          color: AfestCores.secondary,
                        ),
                      ],
                    ),
                    if ((e.motivoStatus ?? '').trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Motivo: ${e.motivoStatus}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 2,
                      runSpacing: 2,
                      children: [
                        if (status == 'pendente') ...[
                          TextButton(
                            onPressed: ocupado
                                ? null
                                : () => _moderarEstab(e, 'aprovado'),
                            child: const Text(
                              'Aprovar',
                              style: TextStyle(
                                fontSize: 11,
                                color: AfestCores.success,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: ocupado
                                ? null
                                : () => _moderarEstab(e, 'rejeitado'),
                            child: const Text(
                              'Rejeitar',
                              style: TextStyle(
                                fontSize: 11,
                                color: AfestCores.danger,
                              ),
                            ),
                          ),
                        ],
                        if (status == 'aprovado')
                          TextButton(
                            onPressed: ocupado
                                ? null
                                : () => _moderarEstab(e, 'suspenso'),
                            child: const Text(
                              'Suspender',
                              style: TextStyle(
                                fontSize: 11,
                                color: AfestCores.amber,
                              ),
                            ),
                          ),
                        if (status == 'suspenso' || status == 'rejeitado')
                          TextButton(
                            onPressed: ocupado
                                ? null
                                : () => _moderarEstab(e, 'aprovado'),
                            child: const Text(
                              'Reativar',
                              style: TextStyle(
                                fontSize: 11,
                                color: AfestCores.success,
                              ),
                            ),
                          ),
                        TextButton(
                          onPressed: ocupado ? null : () => _alternarVerificado(e),
                          child: Text(
                            e.verificado ? 'Remover verificação' : 'Verificar',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: ocupado ? null : () => _alternarDestaque(e),
                          child: Text(
                            e.destaque ? 'Remover destaque' : 'Destacar',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: ocupado ? null : () => _abrirEditarEstab(e),
                          child: const Text(
                            'Editar',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: ocupado ? null : () => _abrirHorarios(e),
                          child: const Text(
                            'Horários',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: ocupado ? null : () => _abrirExtras(e),
                          child: const Text(
                            'Fotos/links',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: ocupado ? null : () => _excluirEstab(e),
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
    );
  }

  Widget _abaEventos(bool escuro) {
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_eventos.length} evento(s)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: () => context.push('/criar-evento'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Novo evento'),
              ),
            ],
          ),
          if (_eventos.isEmpty)
            const AdminVazio(
              icone: Icons.event_busy_outlined,
              titulo: 'Nenhum evento',
              subtitulo: 'Crie um evento para vinculá-lo ao Barreiras 360°.',
            )
          else
            ..._eventos.map((ev) {
              final ocupado = _processando == ev.id;
              final vinculadoId = ev.id != null ? _vinculos[ev.id!] : null;
              final vinculadoNome = _estabelecimentoNomePorId(vinculadoId);
              final verificado = ev.statusVerificacao == 'verificado';
              return AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ev.titulo,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        AdminBadge(
                          label: verificado ? 'Verificado' : ev.statusVerificacao,
                          color: verificado
                              ? AfestCores.success
                              : AfestCores.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${ev.dataTexto360} • ${ev.local ?? ''} • ${ev.cidade ?? ''}',
                      style: TextStyle(
                        fontSize: 10,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Status: ${ev.status}${vinculadoNome != null ? ' • Local: $vinculadoNome' : ' • Sem estabelecimento vinculado'}',
                      style: const TextStyle(fontSize: 10),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 2,
                      runSpacing: 2,
                      children: [
                        TextButton(
                          onPressed: ocupado
                              ? null
                              : () => _abrirVerificarEvento(ev),
                          child: const Text(
                            'Verificar/editar dados',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: ocupado
                              ? null
                              : () => _abrirVincularEvento(ev),
                          child: Text(
                            vinculadoId == null ? 'Vincular local' : 'Trocar local',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        if (ev.id != null)
                          TextButton(
                            onPressed: ocupado
                                ? null
                                : () => context.push('/editar-evento/${ev.id}'),
                            child: const Text(
                              'Editar evento',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        if (ev.id != null)
                          TextButton(
                            onPressed: ocupado
                                ? null
                                : () async {
                                    setState(() => _processando = ev.id);
                                    try {
                                      await _eventoRepo.definirDestaque360(
                                        ev.id!,
                                        !ev.destaque,
                                      );
                                      _avisar(
                                        ev.destaque
                                            ? 'Destaque removido.'
                                            : 'Evento destacado.',
                                      );
                                      await _carregar();
                                    } catch (e) {
                                      _avisar(
                                        Erros.mensagem(
                                          e,
                                          fallback:
                                              'Não foi possível alterar o destaque.',
                                        ),
                                      );
                                    } finally {
                                      if (mounted) {
                                        setState(() => _processando = null);
                                      }
                                    }
                                  },
                            child: Text(
                              ev.destaque ? 'Remover destaque' : 'Destacar',
                              style: const TextStyle(fontSize: 11),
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
    );
  }

  Widget _abaCategorias(bool escuro) {
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_categorias.length} categoria(s)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: () => _abrirCategoria(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nova categoria'),
              ),
            ],
          ),
          ..._categorias.map((c) {
            final ocupado = _processando == c.id;
            return AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.nome,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      AdminBadge(
                        label: c.ativo ? 'Ativa' : 'Inativa',
                        color: c.ativo
                            ? AfestCores.success
                            : AfestCores.mutedLight,
                      ),
                    ],
                  ),
                  Text(
                    'slug: ${c.slug} • ordem ${c.ordem}${(c.icone ?? '').isNotEmpty ? ' • ícone ${c.icone}' : ''}',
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
                        onPressed: ocupado ? null : () => _abrirCategoria(c),
                        child: const Text(
                          'Editar',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                      TextButton(
                        onPressed: ocupado ? null : () => _excluirCategoria(c),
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
    );
  }

  Widget _abaPresencas(bool escuro, int confirmados, int interessados) {
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
        children: [
          AdminCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: AfestCores.success,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$confirmados',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Presenças confirmadas',
                        style: TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.favorite_border_rounded,
                        color: AfestCores.secondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$interessados',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Interessados',
                        style: TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_presencas.isEmpty)
            const AdminVazio(
              icone: Icons.groups_outlined,
              titulo: 'Nenhuma confirmação registrada',
              subtitulo: 'As confirmações de presença dos eventos aparecem aqui.',
            )
          else
            ..._presencas.map((p) {
              final status = '${p['status'] ?? 'interesse'}';
              return AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p['evento_nome']?.toString() ?? 'Evento',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        AdminBadge(
                          label: status == 'confirmado'
                              ? 'Presença confirmada'
                              : 'Tenho interesse',
                          color: status == 'confirmado'
                              ? AfestCores.success
                              : AfestCores.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${p['usuario_nome'] ?? 'Usuário'} • ${p['usuario_email'] ?? ''}',
                      style: const TextStyle(fontSize: 10),
                    ),
                    Text(
                      'Evento: ${formatarDataHora(p['evento_data']?.toString())} • Registrado em ${formatarDataHora(p['criado_em']?.toString())}',
                      style: TextStyle(
                        fontSize: 9,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

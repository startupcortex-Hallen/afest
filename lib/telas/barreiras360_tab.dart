import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/barreiras360_util.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/servicos/localizacao_servico.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/barreiras360_provedor.dart';
import 'package:afest/widgets/barreiras360_widgets.dart';

class Barreiras360Tab extends StatefulWidget {
  const Barreiras360Tab({super.key});

  @override
  State<Barreiras360Tab> createState() => _Barreiras360TabState();
}

class _Barreiras360TabState extends State<Barreiras360Tab> {
  final _busca = TextEditingController();
  final _localizacao = LocalizacaoServico();
  Timer? _debounce;
  String _termo = '';
  String? _categoriaSlug;
  bool _somenteAbertos = false;
  bool _somenteGratuitos = false;
  LatLng? _posicaoUsuario;
  bool _buscandoLocalizacao = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<Barreiras360Provedor>().carregar();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _aoDigitar(String valor) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _termo = valor.trim());
    });
  }

  Future<void> _buscarLocalizacao() async {
    setState(() => _buscandoLocalizacao = true);
    final referencia = await _localizacao.obterReferencia();
    if (!mounted) return;
    setState(() {
      _buscandoLocalizacao = false;
      _posicaoUsuario = referencia.doUsuario ? referencia.ponto : null;
    });
    if (!referencia.doUsuario) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Localização não autorizada. O módulo continua funcionando sem distâncias.',
          ),
        ),
      );
    }
  }

  Future<void> _abrirFiltros() async {
    final provedor = context.read<Barreiras360Provedor>();
    final categoriaInicial = _categoriaSlug;
    final abertosInicial = _somenteAbertos;
    final gratuitosInicial = _somenteGratuitos;
    final resultado = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        String? categoria = categoriaInicial;
        var abertos = abertosInicial;
        var gratuitos = gratuitosInicial;
        return StatefulBuilder(
          builder: (ctx, setSheet) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Filtros',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Categoria',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Todas'),
                        selected: categoria == null,
                        onSelected: (_) => setSheet(() => categoria = null),
                      ),
                      ...provedor.categorias.map(
                        (c) => ChoiceChip(
                          label: Text(c.nome),
                          selected: categoria == c.slug,
                          onSelected: (_) =>
                              setSheet(() => categoria = c.slug),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: abertos,
                    onChanged: (v) => setSheet(() => abertos = v),
                    title: const Text(
                      'Somente estabelecimentos abertos agora',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: const Text(
                      'Considera apenas locais com horário cadastrado.',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: gratuitos,
                    onChanged: (v) => setSheet(() => gratuitos = v),
                    title: const Text(
                      'Somente eventos gratuitos confirmados',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setSheet(() {
                            categoria = null;
                            abertos = false;
                            gratuitos = false;
                          }),
                          child: const Text('Limpar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, {
                            'categoria': categoria,
                            'abertos': abertos,
                            'gratuitos': gratuitos,
                          }),
                          child: const Text('Aplicar filtros'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (resultado == null || !mounted) return;
    setState(() {
      _categoriaSlug = resultado['categoria'] as String?;
      _somenteAbertos = resultado['abertos'] as bool? ?? false;
      _somenteGratuitos = resultado['gratuitos'] as bool? ?? false;
    });
  }

  double? _distancia(EstabelecimentoModel e) {
    final pos = _posicaoUsuario;
    if (pos == null || !e.temCoordenadas) return null;
    return _localizacao.distanciaKm(pos, LatLng(e.latitude!, e.longitude!));
  }

  List<EstabelecimentoModel> _filtrarEstabelecimentos(
    Barreiras360Provedor provedor,
  ) {
    final termo = Constantes.normalizarCidade(_termo);
    return provedor.estabelecimentos.where((e) {
      if (_categoriaSlug != null && e.categoriaSlug != _categoriaSlug) {
        return false;
      }
      if (_somenteAbertos &&
          provedor.statusDoEstab(e).status != StatusEstabelecimento.aberto) {
        return false;
      }
      if (termo.isEmpty) return true;
      final texto = Constantes.normalizarCidade([
        e.nome,
        e.descricao ?? '',
        e.categoriaNome ?? '',
        e.bairro ?? '',
        e.endereco ?? '',
      ].join(' '));
      return texto.contains(termo);
    }).toList();
  }

  List<EventoModel> _filtrarEventos(Barreiras360Provedor provedor) {
    final termo = Constantes.normalizarCidade(_termo);
    final agora = agoraBahia();
    return provedor.eventos.where((e) {
      if (_somenteGratuitos && !e.gratuitoConfirmado) return false;
      final fim = e.dataFim;
      if (fim != null && fim.isBefore(agora)) return false;
      if (termo.isEmpty) return true;
      final texto = Constantes.normalizarCidade([
        e.titulo,
        e.descricao ?? '',
        e.local ?? '',
        e.estabelecimentoNome ?? '',
        e.atracoes ?? '',
      ].join(' '));
      return texto.contains(termo);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final provedor = context.watch<Barreiras360Provedor>();
    final auth = context.watch<AuthProvedor>();
    final agora = agoraBahia();
    final estabs = _filtrarEstabelecimentos(provedor);
    final eventos = _filtrarEventos(provedor);

    final acontecendo = eventos.where((e) {
      final inicio = e.dataInicio;
      final fim = e.dataFim;
      if (inicio == null || fim == null) return false;
      return !inicio.isAfter(agora) && !fim.isBefore(agora);
    }).toList();

    final hoje = DateTime(agora.year, agora.month, agora.day);
    final diaSemana = agora.weekday;
    final sexta = diaSemana >= DateTime.friday && diaSemana <= DateTime.sunday
        ? hoje.subtract(Duration(days: diaSemana - DateTime.friday))
        : hoje.add(Duration(days: DateTime.friday - diaSemana));
    final domingoFim = sexta.add(const Duration(days: 2, hours: 23, minutes: 59));
    final fimDeSemana = eventos.where((e) {
      final inicio = e.dataInicio;
      return inicio != null &&
          !inicio.isBefore(sexta) &&
          !inicio.isAfter(domingoFim);
    }).toList();

    final proximos = eventos.where((e) {
      final inicio = e.dataInicio;
      return inicio != null && inicio.isAfter(agora);
    }).toList()..sort((a, b) => (a.dataInicio ?? DateTime(2100)).compareTo(b.dataInicio ?? DateTime(2100)));

    final bares = estabs
        .where((e) => {'bar-pub', 'choperia'}.contains(e.categoriaSlug))
        .toList();
    final restaurantes = estabs
        .where((e) => {
              'restaurante',
              'hamburgueria',
              'lanchonete-cafe',
              'pizzaria',
              'entretenimento',
            }.contains(e.categoriaSlug))
        .toList();
    final casasShows = estabs
        .where((e) => {
              'casa-de-shows',
              'boate-balada',
              'espaco-eventos',
            }.contains(e.categoriaSlug))
        .toList();
    final musicaAoVivo = estabs
        .where((e) => {'musica-ao-vivo', 'casa-de-shows'}.contains(e.categoriaSlug))
        .toList();
    final maisFrequentados = [...estabs]
      ..sort((a, b) => b.favoritosCount.compareTo(a.favoritosCount));
    final frequentados = maisFrequentados
        .where((e) => e.favoritosCount > 0)
        .toList();
    final gratuitos = eventos.where((e) => e.gratuitoConfirmado).toList();
    final abertosAgora = estabs
        .where(
          (e) =>
              provedor.statusDoEstab(e).status == StatusEstabelecimento.aberto,
        )
        .toList();
    final recomendados = _recomendados(provedor, estabs, auth.logado);

    return Container(
      decoration: BoxDecoration(
        gradient: escuro
            ? AfestGradientes.fundoEscuro
            : AfestGradientes.fundoClaro,
      ),
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => provedor.carregar(forcar: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Cabecalho360(
                        escuro: escuro,
                        busca: _busca,
                        onDigitar: _aoDigitar,
                        onLimpar: () {
                          _busca.clear();
                          setState(() => _termo = '');
                        },
                        onMapa: () => context.push('/barreiras360/mapa'),
                        onFiltros: _abrirFiltros,
                        filtrosAtivos:
                            (_categoriaSlug != null ? 1 : 0) +
                            (_somenteAbertos ? 1 : 0) +
                            (_somenteGratuitos ? 1 : 0),
                        onLocalizacao: _buscandoLocalizacao
                            ? null
                            : _buscarLocalizacao,
                        buscandoLocalizacao: _buscandoLocalizacao,
                        temLocalizacao: _posicaoUsuario != null,
                        onMeuEstabelecimento: () {
                          if (!auth.logado) {
                            mostrarConviteLogin(
                              context,
                              redirect: '/meu-estabelecimento',
                              titulo: 'Cadastre seu estabelecimento',
                              mensagem:
                                  'Entre ou crie sua conta para enviar seu estabelecimento para análise.',
                            );
                          } else {
                            context.push('/meu-estabelecimento');
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      if (_termo.isNotEmpty ||
                          _categoriaSlug != null ||
                          _somenteAbertos ||
                          _somenteGratuitos)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (_categoriaSlug != null)
                                InputChip(
                                  label: Text(
                                    provedor
                                            .categoriaPorSlug(_categoriaSlug)
                                            ?.nome ??
                                        'Categoria',
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  onDeleted: () =>
                                      setState(() => _categoriaSlug = null),
                                ),
                              if (_somenteAbertos)
                                InputChip(
                                  label: const Text(
                                    'Abertos agora',
                                    style: TextStyle(fontSize: 10),
                                  ),
                                  onDeleted: () =>
                                      setState(() => _somenteAbertos = false),
                                ),
                              if (_somenteGratuitos)
                                InputChip(
                                  label: const Text(
                                    'Eventos gratuitos',
                                    style: TextStyle(fontSize: 10),
                                  ),
                                  onDeleted: () =>
                                      setState(() => _somenteGratuitos = false),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (provedor.carregando && provedor.estabelecimentos.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 120),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (provedor.erro != null &&
                  provedor.estabelecimentos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 40, 32, 120),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          size: 58,
                          color: AfestCores.danger,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Não foi possível carregar o Barreiras 360°',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          provedor.erro!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () =>
                              provedor.carregar(forcar: true),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 236,
                    child: _SecaoEventosHorizontal(
                      titulo: 'Acontecendo agora',
                      eventos: acontecendo,
                      vazio: 'Nenhum evento acontecendo neste momento.',
                      onTapEvento: (e) =>
                          context.push('/barreiras360/evento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 236,
                    child: _SecaoEventosHorizontal(
                      titulo: 'Festas deste fim de semana',
                      eventos: fimDeSemana,
                      vazio: 'Nenhuma festa verificada cadastrada para este fim de semana.',
                      onTapEvento: (e) =>
                          context.push('/barreiras360/evento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 236,
                    child: _SecaoEventosHorizontal(
                      titulo: 'Próximos eventos',
                      eventos: proximos,
                      vazio: 'Nenhum próximo evento verificado no momento.',
                      onTapEvento: (e) =>
                          context.push('/barreiras360/evento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: _SecaoEstabelecimentosHorizontal(
                      titulo: 'Bares e pubs',
                      itens: bares,
                      provedor: provedor,
                      distancia: _distancia,
                      vazio: 'Nenhum bar ou pub cadastrado com os filtros atuais.',
                      onTap: (e) =>
                          context.push('/barreiras360/estabelecimento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: _SecaoEstabelecimentosHorizontal(
                      titulo: 'Restaurantes e experiências',
                      itens: restaurantes,
                      provedor: provedor,
                      distancia: _distancia,
                      vazio: 'Nenhum restaurante ou experiência com os filtros atuais.',
                      onTap: (e) =>
                          context.push('/barreiras360/estabelecimento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: _SecaoEstabelecimentosHorizontal(
                      titulo: 'Casas de shows',
                      itens: casasShows,
                      provedor: provedor,
                      distancia: _distancia,
                      vazio: 'Nenhuma casa de shows cadastrada com os filtros atuais.',
                      onTap: (e) =>
                          context.push('/barreiras360/estabelecimento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: _SecaoEstabelecimentosHorizontal(
                      titulo: 'Música ao vivo',
                      itens: musicaAoVivo,
                      provedor: provedor,
                      distancia: _distancia,
                      vazio: 'Nenhum local de música ao vivo cadastrado com os filtros atuais.',
                      onTap: (e) =>
                          context.push('/barreiras360/estabelecimento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: _SecaoEstabelecimentosHorizontal(
                      titulo: 'Lugares mais frequentados',
                      itens: frequentados,
                      provedor: provedor,
                      distancia: _distancia,
                      vazio: 'Ainda não há favoritos registrados pela comunidade.',
                      onTap: (e) =>
                          context.push('/barreiras360/estabelecimento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 236,
                    child: _SecaoEventosHorizontal(
                      titulo: 'Eventos gratuitos',
                      eventos: gratuitos,
                      vazio: 'Nenhum evento gratuito confirmado no momento.',
                      onTapEvento: (e) =>
                          context.push('/barreiras360/evento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: _SecaoEstabelecimentosHorizontal(
                      titulo: 'Estabelecimentos abertos agora',
                      itens: abertosAgora,
                      provedor: provedor,
                      distancia: _distancia,
                      vazio: 'Nenhum estabelecimento com horário cadastrado está aberto agora.',
                      onTap: (e) =>
                          context.push('/barreiras360/estabelecimento/${e.id}'),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: _SecaoEstabelecimentosHorizontal(
                      titulo: 'Recomendações para você',
                      itens: recomendados,
                      provedor: provedor,
                      distancia: _distancia,
                      vazio:
                          'Favorite lugares ou aguarde destaques da curadoria para receber recomendações.',
                      onTap: (e) =>
                          context.push('/barreiras360/estabelecimento/${e.id}'),
                    ),
                  ),
                ),
                if (provedor.temMaisEstabelecimentos)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Center(
                        child: OutlinedButton.icon(
                          onPressed: provedor.carregandoMais
                              ? null
                              : provedor.carregarMaisEstabelecimentos,
                          icon: provedor.carregandoMais
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more_rounded),
                          label: const Text('Carregar mais estabelecimentos'),
                        ),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<EstabelecimentoModel> _recomendados(
    Barreiras360Provedor provedor,
    List<EstabelecimentoModel> estabs,
    bool logado,
  ) {
    if (logado) {
      final favoritos = provedor.favoritos;
      if (favoritos.isNotEmpty) {
        final catsFavoritas = estabs
            .where((e) => favoritos.contains(e.id))
            .map((e) => e.categoriaSlug)
            .whereType<String>()
            .toSet();
        final recs = estabs
            .where(
              (e) =>
                  !favoritos.contains(e.id) &&
                  catsFavoritas.contains(e.categoriaSlug),
            )
            .take(10)
            .toList();
        if (recs.isNotEmpty) return recs;
      }
    }
    final destaques = estabs.where((e) => e.destaque).take(10).toList();
    if (destaques.isNotEmpty) return destaques;
    return [];
  }
}

class _Cabecalho360 extends StatelessWidget {
  final bool escuro;
  final TextEditingController busca;
  final ValueChanged<String> onDigitar;
  final VoidCallback onLimpar;
  final VoidCallback onMapa;
  final VoidCallback onFiltros;
  final int filtrosAtivos;
  final VoidCallback? onLocalizacao;
  final bool buscandoLocalizacao;
  final bool temLocalizacao;
  final VoidCallback onMeuEstabelecimento;

  const _Cabecalho360({
    required this.escuro,
    required this.busca,
    required this.onDigitar,
    required this.onLimpar,
    required this.onMapa,
    required this.onFiltros,
    required this.filtrosAtivos,
    required this.onLocalizacao,
    required this.buscandoLocalizacao,
    required this.temLocalizacao,
    required this.onMeuEstabelecimento,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: escuro
              ? const [Color(0xFF2A1650), Color(0xFF1A1230)]
              : const [Color(0xFF7C3AED), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AfestCores.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Barreiras - BA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: onLocalizacao,
                tooltip: 'Usar minha localização',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                icon: buscandoLocalizacao
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        temLocalizacao
                            ? Icons.my_location_rounded
                            : Icons.location_searching_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
              ),
              IconButton(
                onPressed: onFiltros,
                tooltip: 'Filtros',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                icon: Badge(
                  isLabelVisible: filtrosAtivos > 0,
                  label: Text('$filtrosAtivos'),
                  child: const Icon(
                    Icons.tune_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
              ),
              IconButton(
                onPressed: onMapa,
                tooltip: 'Mapa do Barreiras 360°',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                icon: const Icon(
                  Icons.map_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Barreiras 360°',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Bares, restaurantes, festas, experiências e rotas na sua cidade.',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: busca,
              onChanged: onDigitar,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar lugar, festa ou experiência...',
                hintStyle: TextStyle(
                  color: AfestCores.mutedLight.withValues(alpha: 0.9),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AfestCores.primary,
                ),
                suffixIcon: busca.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: onLimpar,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onMeuEstabelecimento,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.storefront_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                        SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'Cadastrar meu estabelecimento',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onLocalizacao,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    temLocalizacao ? 'Perto de mim' : 'Ativar distâncias',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SecaoEventosHorizontal extends StatelessWidget {
  final String titulo;
  final List<EventoModel> eventos;
  final String vazio;
  final ValueChanged<EventoModel> onTapEvento;

  const _SecaoEventosHorizontal({
    required this.titulo,
    required this.eventos,
    required this.vazio,
    required this.onTapEvento,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: escuro ? Colors.white : AfestCores.textLight,
                  ),
                ),
              ),
              if (eventos.isNotEmpty)
                Text(
                  '${eventos.length}',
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
        Expanded(
          child: eventos.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: escuro
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: escuro
                            ? AfestCores.borderDark
                            : AfestCores.borderLight,
                      ),
                    ),
                    child: Text(
                      vazio,
                      style: TextStyle(
                        fontSize: 11,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: eventos.length,
                  itemBuilder: (context, index) {
                    final e = eventos[index];
                    return CartaoEvento360(
                      evento: e,
                      onTap: () => onTapEvento(e),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SecaoEstabelecimentosHorizontal extends StatelessWidget {
  final String titulo;
  final List<EstabelecimentoModel> itens;
  final Barreiras360Provedor provedor;
  final double? Function(EstabelecimentoModel) distancia;
  final String vazio;
  final ValueChanged<EstabelecimentoModel> onTap;

  const _SecaoEstabelecimentosHorizontal({
    required this.titulo,
    required this.itens,
    required this.provedor,
    required this.distancia,
    required this.vazio,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: escuro ? Colors.white : AfestCores.textLight,
                  ),
                ),
              ),
              if (itens.isNotEmpty)
                Text(
                  '${itens.length}',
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
        Expanded(
          child: itens.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: escuro
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: escuro
                            ? AfestCores.borderDark
                            : AfestCores.borderLight,
                      ),
                    ),
                    child: Text(
                      vazio,
                      style: TextStyle(
                        fontSize: 11,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: itens.length,
                  itemBuilder: (context, index) {
                    final e = itens[index];
                    return CartaoEstabelecimento360(
                      estabelecimento: e,
                      status: provedor.statusDoEstab(e),
                      distanciaKm: distancia(e),
                      onTap: () => onTap(e),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

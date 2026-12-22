import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/categorias_estilo.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/provedores/tema_provedor.dart';
import 'package:afest/widgets/avatar_usuario.dart';
import 'package:afest/widgets/cartao_evento.dart';
import 'package:afest/widgets/cartao_evento_compacto.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onVerTodos;
  final VoidCallback onAbrirPerfil;

  const HomeTab({
    super.key,
    required this.onVerTodos,
    required this.onAbrirPerfil,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final TextEditingController _busca = TextEditingController();
  final PageController _paginas = PageController(viewportFraction: 0.9);
  String _termo = '';
  String? _categoriaId;
  int _filtroPreco = 0;
  int _paginaAtual = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ConteudoProvedor>().carregar();
    });
  }

  @override
  void dispose() {
    _busca.dispose();
    _paginas.dispose();
    super.dispose();
  }

  List<EventoModel> _filtrar(ConteudoProvedor provedor) {
    final termo = _termo.trim().toLowerCase();
    final lista = provedor.eventosCidade.where((evento) {
      final categoriaOk =
          _categoriaId == null || evento.categoriaId == _categoriaId;
      if (!categoriaOk) return false;
      if (_filtroPreco == 1 && evento.preco > 0) return false;
      if (_filtroPreco == 2 && evento.preco <= 0) return false;
      if (termo.isEmpty) return true;
      final conteudo = [
        evento.titulo,
        evento.descricao ?? '',
        evento.local ?? '',
        evento.cidade ?? '',
        evento.categoriaNome ?? '',
        evento.organizadorNome ?? '',
      ].join(' ').toLowerCase();
      return conteudo.contains(termo);
    }).toList();

    lista.sort((a, b) {
      final dataA = a.dataInicio ?? DateTime(2100);
      final dataB = b.dataInicio ?? DateTime(2100);
      return dataA.compareTo(dataB);
    });
    return lista;
  }

  Future<void> _escolherCidade() async {
    final provedor = context.read<ConteudoProvedor>();
    final cidades = provedor.cidades;
    if (cidades.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nenhuma cidade disponível no momento.'),
        ),
      );
      return;
    }
    final escolhida = await showModalBottomSheet<CidadeModel>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Qual cidade você quer explorar?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: cidades
                      .map(
                        (cidade) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.location_on_outlined),
                          title: Text(cidade.nome),
                          subtitle: Text(cidade.uf),
                          trailing: provedor.cidadeAtual?.id == cidade.id
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: AfestCores.primary,
                                )
                              : null,
                          onTap: () => Navigator.pop(ctx, cidade),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'As cidades disponíveis são cadastradas e publicadas pela administração.',
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AfestCores.mutedDark
                      : AfestCores.mutedLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (escolhida == null || !mounted) return;
    await provedor.definirCidade(escolhida);
    if (mounted) setState(() {});
  }

  Future<void> _favoritar(EventoModel evento) async {
    if (evento.id == null) return;
    if (context.read<AuthProvedor>().usuarioAtual == null) {
      await mostrarConviteLogin(
        context,
        redirect: '/',
        titulo: 'Entre para favoritar',
        mensagem:
            'Crie sua conta ou entre para salvar seus eventos favoritos.',
      );
      return;
    }
    try {
      final favoritou = await context.read<ConteudoProvedor>().alternarFavorito(
        evento.id!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            favoritou
                ? 'Evento salvo nos favoritos.'
                : 'Evento removido dos favoritos.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não foi possível favoritar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final provedor = context.watch<ConteudoProvedor>();
    final auth = context.watch<AuthProvedor>();
    final agora = agoraBrasilia();
    final base = _filtrar(provedor);
    final eventos = base.where((evento) {
      final inicio = evento.dataInicio;
      return inicio != null && inicio.isAfter(agora);
    }).toList();
    final acontecendo = base.where((evento) {
      final inicio = evento.dataInicio;
      if (inicio == null || inicio.isAfter(agora)) return false;
      final fim = evento.dataFim ?? inicio.add(const Duration(hours: 5));
      return !fim.isBefore(agora);
    }).toList();
    final intervalo = _intervaloFimDeSemana(agora);
    final fimSemana = base.where((evento) {
      final inicio = evento.dataInicio;
      return inicio != null &&
          !inicio.isBefore(intervalo.$1) &&
          !inicio.isAfter(intervalo.$2);
    }).toList();
    final gratuitos = eventos.where((e) => e.preco <= 0).take(10).toList();
    final populares = eventos
        .where((e) {
          final categoria = (e.categoriaNome ?? '').toLowerCase();
          return categoria.contains('show') ||
              categoria.contains('festa') ||
              categoria.contains('balada');
        })
        .take(10)
        .toList();
    final ultimos =
        eventos.where((e) {
          return e.ingressosDisponiveis > 0 && e.ingressosDisponiveis <= 50;
        }).toList()..sort(
          (a, b) => a.ingressosDisponiveis.compareTo(b.ingressosDisponiveis),
        );
    final destaques = eventos
        .where((e) => (e.bannerUrl ?? '').isNotEmpty)
        .take(6)
        .toList();
    if (destaques.isEmpty) {
      destaques.addAll(eventos.take(3));
    }
    if (destaques.isEmpty) {
      destaques.addAll(acontecendo.take(3));
    }
    final primeiroNome = (auth.usuarioAtual?.nome ?? 'festeiro')
        .split(' ')
        .first;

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
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _escolherCidade,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: escuro
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.white.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: escuro
                                        ? AfestCores.borderDark
                                        : const Color(0xFFE9D5FF),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 16,
                                      color: AfestCores.primary,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        provedor.cidade,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: escuro
                                              ? Colors.white
                                              : AfestCores.textLight,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 17,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: () =>
                                context.read<TemaProvedor>().alternarTema(),
                            tooltip: escuro
                                ? 'Ativar modo claro'
                                : 'Ativar modo escuro',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              escuro
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              size: 20,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                          const SizedBox(width: 4),
                          ShaderMask(
                            shaderCallback: (rect) =>
                                AfestGradientes.primario.createShader(rect),
                            child: const Text(
                              'Afest',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => context.push('/mapa'),
                            tooltip: 'Mapa de eventos',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              Icons.map_outlined,
                              size: 20,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                          IconButton(
                            onPressed: () => context.push('/notificacoes'),
                            tooltip: 'Notificações',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              Icons.notifications_none_rounded,
                              size: 21,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: widget.onAbrirPerfil,
                            child: AvatarUsuario(
                              nome: auth.usuarioAtual?.nome ?? 'Afest',
                              url: auth.usuarioAtual?.avatarUrl,
                              raio: 18,
                              borda: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Olá, $primeiroNome!',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Descubra festas, shows e experiências perto de você.',
                        style: TextStyle(
                          fontSize: 13,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        decoration: BoxDecoration(
                          color: escuro
                              ? Colors.white.withValues(alpha: 0.07)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: escuro
                                ? AfestCores.borderDark
                                : AfestCores.borderLight,
                          ),
                        ),
                        child: TextField(
                          controller: _busca,
                          onChanged: (v) => setState(() => _termo = v),
                          decoration: InputDecoration(
                            hintText: 'Buscar eventos, artistas ou lugares...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _termo.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _busca.clear();
                                      setState(() => _termo = '');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _ChipCategoria(
                              nome: 'Todos',
                              icone: Icons.apps_rounded,
                              cores: const [
                                AfestCores.primary,
                                AfestCores.secondary,
                              ],
                              selecionado: _categoriaId == null,
                              onTap: () => setState(() => _categoriaId = null),
                            ),
                            ...provedor.categorias.map((categoria) {
                              final estilo = estiloCategoria(categoria.nome);
                              return _ChipCategoria(
                                nome: categoria.nome,
                                icone: estilo.icone,
                                cores: estilo.cores,
                                selecionado: _categoriaId == categoria.id,
                                onTap: () => setState(
                                  () => _categoriaId =
                                      _categoriaId == categoria.id
                                      ? null
                                      : categoria.id,
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _ChipCategoria(
                              nome: 'Todos os preços',
                              icone: Icons.tune_rounded,
                              cores: const [
                                AfestCores.primary,
                                AfestCores.secondary,
                              ],
                              selecionado: _filtroPreco == 0,
                              onTap: () => setState(() => _filtroPreco = 0),
                            ),
                            _ChipCategoria(
                              nome: 'Grátis',
                              icone: Icons.sell_outlined,
                              cores: const [
                                AfestCores.success,
                                AfestCores.accent,
                              ],
                              selecionado: _filtroPreco == 1,
                              onTap: () => setState(() => _filtroPreco = 1),
                            ),
                            _ChipCategoria(
                              nome: 'Pagos',
                              icone: Icons.payments_outlined,
                              cores: const [
                                AfestCores.amber,
                                AfestCores.secondary,
                              ],
                              selecionado: _filtroPreco == 2,
                              onTap: () => setState(() => _filtroPreco = 2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (provedor.carregando && provedor.eventos.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 120),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (provedor.erro != null && provedor.eventos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EstadoErro(
                    mensagem: provedor.erro!,
                    onTentar: () => provedor.carregar(forcar: true),
                  ),
                )
              else if (eventos.isEmpty && acontecendo.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EstadoVazio(
                    cidade: provedor.cidade,
                    onLimpar: () {
                      _busca.clear();
                      setState(() {
                        _termo = '';
                        _categoriaId = null;
                        _filtroPreco = 0;
                      });
                    },
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Em destaque',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: escuro ? Colors.white : AfestCores.textLight,
                          ),
                        ),
                        TextButton(
                          onPressed: widget.onVerTodos,
                          child: const Text('Ver todos'),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 262,
                    child: PageView.builder(
                      controller: _paginas,
                      itemCount: destaques.length,
                      onPageChanged: (i) => setState(() => _paginaAtual = i),
                      itemBuilder: (context, index) {
                        final evento = destaques[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: CartaoDestaque(
                            evento: evento,
                            favorito: provedor.ehFavorito(evento.id),
                            onFavoritar: () => _favoritar(evento),
                            onTap: () => context.push('/evento/${evento.id}'),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        destaques.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _paginaAtual == index ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            gradient: _paginaAtual == index
                                ? AfestGradientes.primario
                                : null,
                            color: _paginaAtual == index
                                ? null
                                : (escuro
                                      ? AfestCores.borderDark
                                      : AfestCores.borderLight),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (acontecendo.isNotEmpty)
                  _secaoHorizontal(
                    titulo: 'Acontecendo em ${provedor.cidade}',
                    lista: acontecendo,
                    provedor: provedor,
                    escuro: escuro,
                  ),
                if (fimSemana.isNotEmpty)
                  _secaoHorizontal(
                    titulo: 'Deste final de semana',
                    lista: fimSemana,
                    provedor: provedor,
                    escuro: escuro,
                  ),
                if (gratuitos.isNotEmpty)
                  _secaoHorizontal(
                    titulo: 'Eventos gratuitos',
                    lista: gratuitos,
                    provedor: provedor,
                    escuro: escuro,
                  ),
                if (populares.isNotEmpty)
                  _secaoHorizontal(
                    titulo: 'Shows e festas populares',
                    lista: populares,
                    provedor: provedor,
                    escuro: escuro,
                  ),
                if (ultimos.isNotEmpty)
                  _secaoHorizontal(
                    titulo: 'Últimos ingressos',
                    lista: ultimos,
                    provedor: provedor,
                    escuro: escuro,
                  ),
                if (eventos.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Próximos eventos',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                          Text(
                            '${eventos.length} eventos',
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
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    sliver: SliverList.builder(
                      itemCount: eventos.length,
                      itemBuilder: (context, index) {
                        final evento = eventos[index];
                        return CartaoEvento(
                          evento: evento,
                          favorito: provedor.ehFavorito(evento.id),
                          onFavoritar: () => _favoritar(evento),
                          onTap: () => context.push('/evento/${evento.id}'),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  (DateTime, DateTime) _intervaloFimDeSemana(DateTime agora) {
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final diaSemana = agora.weekday;
    final sexta = diaSemana >= DateTime.friday && diaSemana <= DateTime.sunday
        ? hoje.subtract(Duration(days: diaSemana - DateTime.friday))
        : hoje.add(Duration(days: DateTime.friday - diaSemana));
    return (sexta, sexta.add(const Duration(days: 2, hours: 23, minutes: 59)));
  }

  Widget _secaoHorizontal({
    required String titulo,
    required List<EventoModel> lista,
    required ConteudoProvedor provedor,
    required bool escuro,
  }) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: escuro ? Colors.white : AfestCores.textLight,
                    ),
                  ),
                ),
                Text(
                  '${lista.length}',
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
          SizedBox(
            height: 250,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: lista.length,
              itemBuilder: (context, index) {
                final evento = lista[index];
                return CartaoEventoCompacto(
                  evento: evento,
                  favorito: provedor.ehFavorito(evento.id),
                  onFavoritar: () => _favoritar(evento),
                  onTap: () => context.push('/evento/${evento.id}'),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _ChipCategoria extends StatelessWidget {
  final String nome;
  final IconData icone;
  final List<Color> cores;
  final bool selecionado;
  final VoidCallback onTap;

  const _ChipCategoria({
    required this.nome,
    required this.icone,
    required this.cores,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          gradient: selecionado ? LinearGradient(colors: cores) : null,
          color: selecionado
              ? null
              : (escuro ? Colors.white.withValues(alpha: 0.06) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selecionado
                ? Colors.transparent
                : (escuro ? AfestCores.borderDark : AfestCores.borderLight),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icone,
              size: 14,
              color: selecionado
                  ? Colors.white
                  : (escuro ? AfestCores.mutedDark : AfestCores.mutedLight),
            ),
            const SizedBox(width: 5),
            Text(
              nome,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selecionado
                    ? Colors.white
                    : (escuro ? Colors.white : AfestCores.textLight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstadoVazio extends StatelessWidget {
  final String cidade;
  final VoidCallback onLimpar;

  const _EstadoVazio({required this.cidade, required this.onLimpar});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.event_busy_rounded,
            size: 64,
            color: AfestCores.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Ainda não há eventos em $cidade',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tente outra busca, categoria, filtro ou escolha outra cidade no topo.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onLimpar,
            child: const Text('Limpar filtros'),
          ),
        ],
      ),
    );
  }
}

class _EstadoErro extends StatelessWidget {
  final String mensagem;
  final VoidCallback onTentar;

  const _EstadoErro({required this.mensagem, required this.onTentar});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 64,
            color: AfestCores.danger,
          ),
          const SizedBox(height: 16),
          const Text(
            'Não foi possível conectar',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(mensagem, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: onTentar,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}

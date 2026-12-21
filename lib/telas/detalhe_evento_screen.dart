import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/categorias_estilo.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/tipo_ingresso_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/widgets/imagem_evento.dart';

class DetalheEventoScreen extends StatefulWidget {
  final String eventoId;

  const DetalheEventoScreen({super.key, required this.eventoId});

  @override
  State<DetalheEventoScreen> createState() => _DetalheEventoScreenState();
}

class _DetalheEventoScreenState extends State<DetalheEventoScreen> {
  final EventoRepositorio _eventoRepo = EventoRepositorio();
  final TipoIngressoRepositorio _tipoRepo = TipoIngressoRepositorio();

  EventoModel? _evento;
  List<TipoIngressoModel> _tipos = [];
  final Map<String, int> _quantidades = {};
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
      if (evento == null) throw StateError('Evento não encontrado.');
      if (!Constantes.cidadePermitida(evento.cidade)) {
        throw StateError(
          'Este evento está fora das cidades atendidas: Barreiras e Luís Eduardo Magalhães.',
        );
      }
      final tipos = await _tipoRepo.listarPorEvento(widget.eventoId);
      if (!mounted) return;
      setState(() {
        _evento = evento;
        _tipos = tipos.where((t) => t.ativo).toList();
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o evento. $e';
        _carregando = false;
      });
    }
  }

  double get _total {
    var total = 0.0;
    for (final tipo in _tipos) {
      final qtd = _quantidades[tipo.id] ?? 0;
      total += tipo.preco * qtd;
    }
    return total;
  }

  int get _totalItens =>
      _quantidades.values.fold<int>(0, (soma, valor) => soma + valor);

  bool get _eventoFuturo {
    final data = _evento?.dataInicio;
    return data != null && data.isAfter(DateTime.now());
  }

  void _alterarQuantidade(TipoIngressoModel tipo, int delta) {
    if (tipo.id == null) return;
    final atual = _quantidades[tipo.id!] ?? 0;
    final limite = tipo.quantidadeRestante <= 0
        ? 0
        : (tipo.quantidadeRestante > 10 ? 10 : tipo.quantidadeRestante);
    final novo = (atual + delta).clamp(0, limite);
    setState(() => _quantidades[tipo.id!] = novo);
  }

  Future<void> _favoritar() async {
    final id = _evento?.id;
    if (id == null) return;
    if (context.read<AuthProvedor>().usuarioAtual == null) {
      await mostrarConviteLogin(
        context,
        redirect: '/evento/$id',
        titulo: 'Entre para favoritar',
        mensagem:
            'Crie sua conta ou entre para salvar seus eventos favoritos.',
      );
      return;
    }
    try {
      final favoritou = await context.read<ConteudoProvedor>().alternarFavorito(
        id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            favoritou ? 'Salvo nos favoritos.' : 'Removido dos favoritos.',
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

  Future<void> _comprar() async {
    final evento = _evento;
    if (evento == null) return;
    if (!_eventoFuturo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este evento já aconteceu.')),
      );
      return;
    }
    if (_totalItens == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha ao menos um ingresso.')),
      );
      return;
    }
    if (context.read<AuthProvedor>().usuarioAtual == null) {
      await mostrarConviteLogin(
        context,
        redirect: '/evento/${evento.id}',
        titulo: 'Entre para comprar',
        mensagem:
            'Crie sua conta ou entre para finalizar a compra dos seus ingressos.',
      );
      return;
    }
    final itens = <String, int>{};
    _quantidades.forEach((id, qtd) {
      if (qtd > 0) itens[id] = qtd;
    });
    context.push(
      '/checkout/${evento.id}',
      extra: {'itens': itens, 'evento': evento},
    );
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final evento = _evento;

    if (_carregando) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: escuro
                ? AfestGradientes.fundoEscuro
                : AfestGradientes.fundoClaro,
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (evento == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Evento')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.event_busy_rounded,
                  size: 64,
                  color: AfestCores.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  _erro ?? 'Evento não encontrado.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _carregar,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final estilo = estiloCategoria(evento.categoriaNome);
    final favorito = context.watch<ConteudoProvedor>().ehFavorito(evento.id);
    final local = [
      evento.local,
      evento.cidade,
      evento.estado,
    ].whereType<String>().where((v) => v.trim().isNotEmpty).join(' • ');

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 300,
              backgroundColor: escuro ? AfestCores.bgDark : AfestCores.bgLight,
              leading: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              actions: [
                IconButton(
                  onPressed: () {
                    Share.share(
                      '${evento.titulo}\n${formatarDataHora(evento.dataInicioIso)}\n$local\n\nAfest',
                    );
                  },
                  icon: const Icon(Icons.share_rounded),
                ),
                IconButton(
                  onPressed: _favoritar,
                  icon: Icon(
                    favorito
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: favorito ? AfestCores.secondary : null,
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'evento_imagem_${evento.id}',
                      child: ImagemEvento(url: evento.bannerUrl),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Color(0xCC000000)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      bottom: 20,
                      right: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: estilo.cores),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  estilo.icone,
                                  color: Colors.white,
                                  size: 13,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  (evento.categoriaNome ?? 'Evento')
                                      .toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            evento.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LinhaInfo(
                      icone: Icons.calendar_month_rounded,
                      texto: formatarDataHora(evento.dataInicioIso),
                      destaque: true,
                    ),
                    const SizedBox(height: 8),
                    _LinhaInfo(icone: Icons.location_on_rounded, texto: local),
                    const SizedBox(height: 8),
                    _LinhaInfo(
                      icone: Icons.person_outline_rounded,
                      texto:
                          'Organizado por ${evento.organizadorNome ?? 'Afest'}',
                      onTap: () =>
                          context.push('/organizador/${evento.organizadorId}'),
                    ),
                    const SizedBox(height: 8),
                    _LinhaInfo(
                      icone: Icons.people_outline_rounded,
                      texto:
                          '${evento.ingressosDisponiveis} ingressos disponíveis',
                    ),
                    const SizedBox(height: 8),
                    _LinhaInfo(
                      icone: Icons.family_restroom_rounded,
                      texto: 'Classificação: ${evento.classificacaoEtaria}',
                    ),
                    if ((evento.acessibilidade ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _LinhaInfo(
                        icone: Icons.accessible_rounded,
                        texto: evento.acessibilidade!,
                      ),
                    ],
                    const SizedBox(height: 18),
                    if ((evento.descricao ?? '').isNotEmpty) ...[
                      Text(
                        'Sobre o evento',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        evento.descricao!,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],
                    if ((evento.regrasEvento ?? '').isNotEmpty) ...[
                      _TextoDetalhe(
                        titulo: 'Regras do evento',
                        texto: evento.regrasEvento!,
                        escuro: escuro,
                      ),
                      const SizedBox(height: 18),
                    ],
                    if ((evento.politicaCancelamento ?? '').isNotEmpty) ...[
                      _TextoDetalhe(
                        titulo: 'Política de cancelamento',
                        texto: evento.politicaCancelamento!,
                        escuro: escuro,
                      ),
                      const SizedBox(height: 18),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Escolha seu ingresso',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: escuro ? Colors.white : AfestCores.textLight,
                          ),
                        ),
                        Text(
                          '${_tipos.length} lotes',
                          style: TextStyle(
                            fontSize: 11,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_tipos.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: escuro ? AfestCores.cardDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: escuro
                                ? AfestCores.borderDark
                                : AfestCores.borderLight,
                          ),
                        ),
                        child: const Text(
                          'Os ingressos para este evento ainda não estão disponíveis.',
                        ),
                      )
                    else
                      ..._tipos.map(
                        (tipo) => _CartaoLote(
                          tipo: tipo,
                          quantidade: _quantidades[tipo.id] ?? 0,
                          onAdicionar: () => _alterarQuantidade(tipo, 1),
                          onRemover: () => _alterarQuantidade(tipo, -1),
                        ),
                      ),
                    const SizedBox(height: 120),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          border: Border(
            top: BorderSide(
              color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 11,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                    Text(
                      _total <= 0 ? 'Grátis' : formatarPreco(_total),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AfestCores.primary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 190,
                child: ElevatedButton.icon(
                  onPressed: _eventoFuturo && _tipos.isNotEmpty
                      ? _comprar
                      : null,
                  icon: const Icon(Icons.shopping_bag_rounded, size: 18),
                  label: Text(
                    _eventoFuturo
                        ? (_totalItens == 0
                              ? 'Selecionar'
                              : 'Comprar ($_totalItens)')
                        : 'Encerrado',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinhaInfo extends StatelessWidget {
  final IconData icone;
  final String texto;
  final bool destaque;
  final VoidCallback? onTap;

  const _LinhaInfo({
    required this.icone,
    required this.texto,
    this.destaque = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final conteudo = Row(
      children: [
        Icon(
          icone,
          size: 16,
          color: destaque ? AfestCores.primary : AfestCores.secondary,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 12,
              fontWeight: destaque ? FontWeight.w600 : FontWeight.normal,
              color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
            ),
          ),
        ),
        if (onTap != null)
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
          ),
      ],
    );
    if (onTap == null) return conteudo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: conteudo,
      ),
    );
  }
}

class _TextoDetalhe extends StatelessWidget {
  final String titulo;
  final String texto;
  final bool escuro;

  const _TextoDetalhe({
    required this.titulo,
    required this.texto,
    required this.escuro,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: escuro ? Colors.white : AfestCores.textLight,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          texto,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
          ),
        ),
      ],
    );
  }
}

class _CartaoLote extends StatelessWidget {
  final TipoIngressoModel tipo;
  final int quantidade;
  final VoidCallback onAdicionar;
  final VoidCallback onRemover;

  const _CartaoLote({
    required this.tipo,
    required this.quantidade,
    required this.onAdicionar,
    required this.onRemover,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final disponivel = tipo.disponivelParaVenda;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: quantidade > 0
              ? AfestCores.primary
              : (escuro ? AfestCores.borderDark : AfestCores.borderLight),
          width: quantidade > 0 ? 1.4 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tipo.nome,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if ((tipo.descricao ?? '').isNotEmpty)
                      Text(
                        tipo.descricao!,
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
              Text(
                tipo.preco <= 0 ? 'Grátis' : formatarPreco(tipo.preco),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AfestCores.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  disponivel
                      ? '${tipo.quantidadeRestante} disponíveis'
                      : tipo.motivoIndisponivel,
                  style: TextStyle(
                    fontSize: 11,
                    color: disponivel ? AfestCores.success : AfestCores.danger,
                  ),
                ),
              ),
              _Passo(
                icone: Icons.remove_rounded,
                onTap: disponivel && quantidade > 0 ? onRemover : null,
              ),
              SizedBox(
                width: 30,
                child: Text(
                  '$quantidade',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _Passo(
                icone: Icons.add_rounded,
                onTap: disponivel ? onAdicionar : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Passo extends StatelessWidget {
  final IconData icone;
  final VoidCallback? onTap;

  const _Passo({required this.icone, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: onTap == null
              ? Colors.grey.withValues(alpha: 0.12)
              : AfestCores.primary.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icone,
          size: 18,
          color: onTap == null ? Colors.grey : AfestCores.primary,
        ),
      ),
    );
  }
}

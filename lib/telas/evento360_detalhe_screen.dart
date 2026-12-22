import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/tipo_ingresso_model.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/presenca_repositorio.dart';
import 'package:afest/dados/repositorios/tipo_ingresso_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/avatar_usuario.dart';
import 'package:afest/widgets/barreiras360_widgets.dart';
import 'package:afest/widgets/imagem_evento.dart';

class Evento360DetalheScreen extends StatefulWidget {
  final String eventoId;

  const Evento360DetalheScreen({super.key, required this.eventoId});

  @override
  State<Evento360DetalheScreen> createState() => _Evento360DetalheScreenState();
}

class _Evento360DetalheScreenState extends State<Evento360DetalheScreen> {
  final _eventoRepo = EventoRepositorio();
  final _tipoRepo = TipoIngressoRepositorio();
  final _presencaRepo = PresencaRepositorio();

  EventoModel? _evento;
  List<TipoIngressoModel> _lotes = [];
  List<PresencaModel> _participantes = [];
  int _confirmados = 0;
  int _interessados = 0;
  String? _minhaPresenca;
  bool _temIngresso = false;
  String? _ultimoUsuarioId;
  bool _carregando = true;
  bool _atualizandoPresenca = false;
  bool _alterandoPrivacidade = false;
  String? _erro;
  Timer? _polling;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _polling?.cancel();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final evento = await _eventoRepo.buscar360PorId(widget.eventoId);
      if (evento == null) {
        throw StateError('Evento não encontrado ou não verificado.');
      }
      final lotes = await _tipoRepo.listarPorEvento(evento.id!);
      await _atualizarPresencas();
      await _carregarEstadoUsuario();
      if (!mounted) return;
      setState(() {
        _evento = evento;
        _lotes = lotes.where((l) => l.ativo).toList()
          ..sort((a, b) => a.ordem.compareTo(b.ordem));
        _carregando = false;
      });
      _polling?.cancel();
      _polling = Timer.periodic(const Duration(seconds: 10), (_) {
        if (mounted && !_carregando) {
          _atualizarPresencas();
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = Erros.mensagem(
          e,
          fallback: 'Não foi possível carregar o evento.',
        );
        _carregando = false;
      });
    }
  }

  Future<void> _atualizarPresencas() async {
    try {
      final contagem = await _presencaRepo.contar(widget.eventoId);
      final participantes = await _presencaRepo.participantesPublicos(
        widget.eventoId,
      );
      if (!mounted) return;
      setState(() {
        _confirmados = contagem['confirmados'] ?? 0;
        _interessados = contagem['interessados'] ?? 0;
        _participantes = participantes;
      });
    } catch (_) {}
  }

  Future<void> _carregarEstadoUsuario() async {
    final auth = context.read<AuthProvedor>();
    final uid = auth.usuarioAtual?.id;
    _ultimoUsuarioId = uid;
    if (uid == null) {
      if (mounted) {
        setState(() {
          _minhaPresenca = null;
          _temIngresso = false;
        });
      }
      return;
    }
    try {
      final presenca = await _presencaRepo.minhaPresenca(
        widget.eventoId,
        uid,
      );
      final tem = await _presencaRepo.temIngresso(widget.eventoId, uid);
      if (!mounted) return;
      setState(() {
        _minhaPresenca = presenca?.status;
        _temIngresso = tem;
      });
    } catch (_) {}
  }

  Future<void> _definirPresenca(String status) async {
    final auth = context.read<AuthProvedor>();
    if (!auth.logado || auth.usuarioAtual?.id == null) {
      await mostrarConviteLogin(
        context,
        redirect: '/barreiras360/evento/${widget.eventoId}',
        titulo: 'Entre para confirmar presença',
        mensagem:
            'Crie sua conta ou entre para confirmar presença, demonstrar interesse e acompanhar seus eventos.',
      );
      return;
    }
    if (_atualizandoPresenca) return;
    setState(() => _atualizandoPresenca = true);
    try {
      await _presencaRepo.definirPresenca(
        widget.eventoId,
        auth.usuarioAtual!.id!,
        status,
      );
      if (!mounted) return;
      setState(() => _minhaPresenca = status);
      await _atualizarPresencas();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'confirmado'
                ? 'Presença confirmada.'
                : 'Interesse registrado.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Erros.mensagem(e, fallback: 'Não foi possível atualizar sua presença.'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _atualizandoPresenca = false);
    }
  }

  Future<void> _cancelarPresenca() async {
    final auth = context.read<AuthProvedor>();
    final uid = auth.usuarioAtual?.id;
    if (uid == null || _atualizandoPresenca) return;
    setState(() => _atualizandoPresenca = true);
    try {
      await _presencaRepo.cancelarPresenca(widget.eventoId, uid);
      if (!mounted) return;
      setState(() => _minhaPresenca = null);
      await _atualizarPresencas();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Confirmação cancelada.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível cancelar: $e')),
      );
    } finally {
      if (mounted) setState(() => _atualizandoPresenca = false);
    }
  }

  Future<void> _alternarPrivacidade(bool valor) async {
    final auth = context.read<AuthProvedor>();
    final usuario = auth.usuarioAtual;
    if (usuario == null || _alterandoPrivacidade) return;
    setState(() => _alterandoPrivacidade = true);
    final erro = await auth.atualizarPerfil(
      usuario.copyWith(mostrarPresencaPublica: valor),
    );
    if (!mounted) return;
    setState(() => _alterandoPrivacidade = false);
    if (erro != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(erro)),
      );
      return;
    }
    await _atualizarPresencas();
  }

  Future<void> _abrirUrl(String? url) async {
    final texto = (url ?? '').trim();
    if (texto.isEmpty) return;
    final uri = Uri.tryParse(texto);
    if (uri == null) return;
    final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link.')),
      );
    }
  }

  String? _urlRota(EventoModel evento) {
    final lat = evento.latitude360;
    final lng = evento.longitude360;
    if (lat != null && lng != null) {
      return 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
    }
    final endereco = [
      evento.local,
      evento.cidade,
      evento.estado,
    ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');
    if (endereco.isEmpty) return null;
    return 'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(endereco)}';
  }

  Future<void> _compartilhar(EventoModel evento) async {
    final link =
        'https://startupcortex-hallen.github.io/afest/#/barreiras360/evento/${evento.id}';
    await Share.share(
      '${evento.titulo}\n${evento.dataTexto360}\n${evento.local360 ?? ''}\n\nNo Afest Barreiras 360°: $link',
    );
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    final uidAtual = auth.usuarioAtual?.id;
    if (uidAtual != _ultimoUsuarioId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _carregarEstadoUsuario();
      });
    }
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
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.event_busy_rounded,
                  size: 60,
                  color: AfestCores.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  _erro ?? 'Evento não encontrado.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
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

    final lotesDisponiveis = _lotes.where((l) => l.disponivelParaVenda).toList();
    final podeComprar = lotesDisponiveis.isNotEmpty;
    final local = evento.local360 ?? 'Local não informado';
    final endereco = evento.local ?? '';
    final rotaUrl = _urlRota(evento);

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
              expandedHeight: 280,
              backgroundColor: escuro ? AfestCores.bgDark : AfestCores.bgLight,
              leading: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              actions: [
                IconButton(
                  onPressed: () => _compartilhar(evento),
                  tooltip: 'Compartilhar',
                  icon: const Icon(Icons.share_rounded),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    ImagemEvento(url: evento.bannerUrl),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Color(0xDD000000)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Badge360(
                            icone: Icons.verified_rounded,
                            texto: 'EVENTO VERIFICADO',
                            cor: AfestCores.accent,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            evento.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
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
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoLinha(
                      icone: Icons.calendar_month_rounded,
                      texto: evento.dataTexto360,
                      destaque: true,
                    ),
                    const SizedBox(height: 8),
                    _InfoLinha(
                      icone: Icons.location_on_rounded,
                      texto: endereco.isEmpty ? local : '$local • $endereco',
                    ),
                    const SizedBox(height: 8),
                    if (evento.estabelecimentoId != null)
                      GestureDetector(
                        onTap: () => context.push(
                          '/barreiras360/estabelecimento/${evento.estabelecimentoId}',
                        ),
                        child: _InfoLinha(
                          icone: Icons.storefront_rounded,
                          texto:
                              'Ver página de ${evento.estabelecimentoNome ?? 'estabelecimento'}',
                          cor: AfestCores.primary,
                        ),
                      ),
                    if ((evento.organizadorNome ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _InfoLinha(
                          icone: Icons.person_outline_rounded,
                          texto: 'Organizado por ${evento.organizadorNome}',
                        ),
                      ),
                    if ((evento.atracoes ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _InfoLinha(
                        icone: Icons.mic_external_on_rounded,
                        texto: 'Atrações: ${evento.atracoes}',
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Badge360(
                          icone: Icons.sell_outlined,
                          texto: evento.precoTexto360,
                          cor: evento.gratuitoConfirmado
                              ? AfestCores.success
                              : AfestCores.primary,
                        ),
                        Badge360(
                          icone: Icons.family_restroom_rounded,
                          texto: evento.classificacaoEtaria,
                          cor: AfestCores.amber,
                        ),
                        if (evento.temCoordenadas360)
                          const Badge360(
                            icone: Icons.map_rounded,
                            texto: 'Com localização no mapa',
                            cor: AfestCores.accent,
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (podeComprar)
                          ElevatedButton.icon(
                            onPressed: () =>
                                context.push('/evento/${evento.id}'),
                            icon: const Icon(
                              Icons.confirmation_number_rounded,
                              size: 18,
                            ),
                            label: const Text('Comprar ingresso'),
                          ),
                        if (_temIngresso)
                          const Badge360(
                            icone: Icons.check_circle_rounded,
                            texto: 'Ingresso comprado',
                            cor: AfestCores.success,
                          ),
                        OutlinedButton.icon(
                          onPressed: rotaUrl == null
                              ? null
                              : () => _abrirUrl(rotaUrl),
                          icon: const Icon(Icons.directions_rounded, size: 18),
                          label: const Text('Traçar rota'),
                        ),
                        if (evento.temCoordenadas360)
                          OutlinedButton.icon(
                            onPressed: () => context.push(
                              '/barreiras360/mapa?evento=${evento.id}',
                            ),
                            icon: const Icon(Icons.map_outlined, size: 18),
                            label: const Text('Ver no mapa'),
                          ),
                        OutlinedButton.icon(
                          onPressed: () => _compartilhar(evento),
                          icon: const Icon(Icons.share_rounded, size: 17),
                          label: const Text('Compartilhar'),
                        ),
                      ],
                    ),
                    if ((evento.descricao ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Sobre o evento',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color:
                              escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        evento.descricao!.trim(),
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      'Ingressos e lotes',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_lotes.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: escuro
                              ? AfestCores.cardDark
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: escuro
                                ? AfestCores.borderDark
                                : AfestCores.borderLight,
                          ),
                        ),
                        child: Text(
                          'Nenhum lote cadastrado para venda. Informação de ingresso: ${evento.precoTexto360}.',
                          style: TextStyle(
                            fontSize: 12,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                      )
                    else
                      ..._lotes.map(
                        (lote) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: escuro
                                ? AfestCores.cardDark
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: escuro
                                  ? AfestCores.borderDark
                                  : AfestCores.borderLight,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lote.nome,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if ((lote.descricao ?? '').isNotEmpty)
                                      Text(
                                        lote.descricao!,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    Text(
                                      lote.disponivelParaVenda
                                          ? '${lote.quantidadeRestante} disponível(is)'
                                          : lote.motivoIndisponivel,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: lote.disponivelParaVenda
                                            ? AfestCores.success
                                            : AfestCores.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                lote.preco <= 0
                                    ? 'Gratuito'
                                    : formatarPreco(lote.preco),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AfestCores.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (!podeComprar && _lotes.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Nenhum lote disponível para compra neste momento.',
                          style: TextStyle(
                            fontSize: 11,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                      ),
                    if (evento.temCoordenadas360) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Mapa',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color:
                              escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _MapaEvento360(
                        evento: evento,
                        onTap: () => context.push(
                          '/barreiras360/mapa?evento=${evento.id}',
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _CartaoPresenca(
                      eventoId: evento.id!,
                      logado: auth.logado,
                      minhaPresenca: _minhaPresenca,
                      confirmados: _confirmados,
                      interessados: _interessados,
                      temIngresso: _temIngresso,
                      participantes: _participantes,
                      atualizando: _atualizandoPresenca,
                      alterandoPrivacidade: _alterandoPrivacidade,
                      mostrarPresencaPublica:
                          auth.usuarioAtual?.mostrarPresencaPublica ?? false,
                      onInteresse: () => _definirPresenca('interesse'),
                      onConfirmar: () => _definirPresenca('confirmado'),
                      onCancelar: _cancelarPresenca,
                      onPrivacidade: _alternarPrivacidade,
                    ),
                    if ((evento.fonteNome ?? '').isNotEmpty ||
                        (evento.fonteUrl ?? '').isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Fonte e verificação',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color:
                              escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: escuro ? AfestCores.cardDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: escuro
                                ? AfestCores.borderDark
                                : AfestCores.borderLight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              evento.fonteNome ?? 'Fonte pública',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (evento.fonteUrl != null)
                              TextButton(
                                onPressed: () => _abrirUrl(evento.fonteUrl),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 30),
                                ),
                                child: const Text(
                                  'Abrir fonte pública',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                            if (evento.verificadoEm != null)
                              Text(
                                'Verificado em ${formatarDataHora(evento.verificadoEm)}',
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLinha extends StatelessWidget {
  final IconData icone;
  final String texto;
  final bool destaque;
  final Color? cor;

  const _InfoLinha({
    required this.icone,
    required this.texto,
    this.destaque = false,
    this.cor,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final c = cor ?? (destaque ? AfestCores.primary : AfestCores.secondary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 17, color: c),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(
              fontSize: destaque ? 13 : 12,
              fontWeight: destaque ? FontWeight.w700 : FontWeight.w500,
              color: cor ??
                  (escuro ? AfestCores.mutedDark : AfestCores.mutedLight),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapaEvento360 extends StatelessWidget {
  final EventoModel evento;
  final VoidCallback onTap;

  const _MapaEvento360({required this.evento, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final lat = evento.latitude360;
    final lng = evento.longitude360;
    if (lat == null || lng == null) return const SizedBox.shrink();
    final ponto = LatLng(lat, lng);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 160,
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: ponto,
                  initialZoom: 15,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'br.com.afest.app',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: ponto,
                        width: 42,
                        height: 42,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: AfestGradientes.primario,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.celebration_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Abrir no mapa 360°',
                    style: TextStyle(color: Colors.white, fontSize: 10),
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

class _CartaoPresenca extends StatelessWidget {
  final String eventoId;
  final bool logado;
  final String? minhaPresenca;
  final int confirmados;
  final int interessados;
  final bool temIngresso;
  final List<PresencaModel> participantes;
  final bool atualizando;
  final bool alterandoPrivacidade;
  final bool mostrarPresencaPublica;
  final VoidCallback onInteresse;
  final VoidCallback onConfirmar;
  final VoidCallback onCancelar;
  final ValueChanged<bool> onPrivacidade;

  const _CartaoPresenca({
    required this.eventoId,
    required this.logado,
    required this.minhaPresenca,
    required this.confirmados,
    required this.interessados,
    required this.temIngresso,
    required this.participantes,
    required this.atualizando,
    required this.alterandoPrivacidade,
    required this.mostrarPresencaPublica,
    required this.onInteresse,
    required this.onConfirmar,
    required this.onCancelar,
    required this.onPrivacidade,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.groups_rounded,
                color: AfestCores.primary,
                size: 20,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Presença e interesse',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: escuro ? Colors.white : AfestCores.textLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Badge360(
                icone: Icons.check_circle_outline_rounded,
                texto: '$confirmados confirmado(s)',
                cor: AfestCores.success,
              ),
              const SizedBox(width: 8),
              Badge360(
                icone: Icons.favorite_border_rounded,
                texto: '$interessados interessado(s)',
                cor: AfestCores.secondary,
              ),
              if (temIngresso) ...[
                const SizedBox(width: 8),
                const Badge360(
                  icone: Icons.confirmation_number_rounded,
                  texto: 'Ingresso comprado',
                  cor: AfestCores.accent,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (!logado)
            Text(
              'Entre para confirmar presença, demonstrar interesse ou comprar ingressos.',
              style: TextStyle(
                fontSize: 11,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: atualizando ? null : onInteresse,
                  icon: Icon(
                    minhaPresenca == 'interesse'
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 17,
                  ),
                  label: Text(
                    minhaPresenca == 'interesse'
                        ? 'Tenho interesse ✓'
                        : 'Tenho interesse',
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: atualizando ? null : onConfirmar,
                  icon: Icon(
                    minhaPresenca == 'confirmado'
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 17,
                  ),
                  label: Text(
                    minhaPresenca == 'confirmado'
                        ? 'Presença confirmada ✓'
                        : 'Confirmar presença',
                  ),
                ),
                if (minhaPresenca != null)
                  TextButton(
                    onPressed: atualizando ? null : onCancelar,
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(
                        fontSize: 11,
                        color: AfestCores.danger,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: mostrarPresencaPublica,
              onChanged: alterandoPrivacidade ? null : onPrivacidade,
              title: const Text(
                'Aparecer na lista pública de participantes',
                style: TextStyle(fontSize: 11),
              ),
              subtitle: const Text(
                'Desativado por padrão. Só quem confirmou presença e ativou esta opção aparece publicamente.',
                style: TextStyle(fontSize: 9),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Participantes públicos',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: escuro ? Colors.white : AfestCores.textLight,
            ),
          ),
          const SizedBox(height: 6),
          if (participantes.isEmpty)
            Text(
              'Nenhum participante optou por aparecer publicamente ainda.',
              style: TextStyle(
                fontSize: 10,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: participantes.map((p) {
                return Chip(
                  avatar: AvatarUsuario(
                    nome: p.nome ?? 'Festeiro',
                    url: p.avatarUrl,
                    raio: 12,
                  ),
                  label: Text(
                    p.nome ?? 'Festeiro',
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

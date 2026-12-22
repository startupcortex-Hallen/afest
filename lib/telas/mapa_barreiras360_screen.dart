import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/servicos/localizacao_servico.dart';
import 'package:afest/provedores/barreiras360_provedor.dart';
import 'package:afest/widgets/barreiras360_widgets.dart';

class MapaBarreiras360Screen extends StatefulWidget {
  final String? focoEstabelecimentoId;
  final String? focoEventoId;

  const MapaBarreiras360Screen({
    super.key,
    this.focoEstabelecimentoId,
    this.focoEventoId,
  });

  @override
  State<MapaBarreiras360Screen> createState() => _MapaBarreiras360ScreenState();
}

class _MapaBarreiras360ScreenState extends State<MapaBarreiras360Screen> {
  final MapController _mapa = MapController();
  final LocalizacaoServico _localizacao = LocalizacaoServico();
  LatLng? _posicaoUsuario;
  bool _buscandoLocalizacao = false;
  EstabelecimentoModel? _estabSelecionado;
  EventoModel? _eventoSelecionado;
  bool _focoAplicado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<Barreiras360Provedor>().carregar().then((_) {
        if (mounted) _aplicarFoco();
      });
    });
  }

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  void _aplicarFoco() {
    if (_focoAplicado) return;
    final provedor = context.read<Barreiras360Provedor>();
    if (widget.focoEstabelecimentoId != null) {
      for (final e in provedor.estabelecimentos) {
        if (e.id == widget.focoEstabelecimentoId) {
          _selecionarEstab(e);
          if (e.temCoordenadas) {
            _mapa.move(LatLng(e.latitude!, e.longitude!), 15.5);
          }
          _focoAplicado = true;
          return;
        }
      }
    }
    if (widget.focoEventoId != null) {
      for (final ev in provedor.eventos) {
        if (ev.id == widget.focoEventoId) {
          _selecionarEvento(ev);
          if (ev.temCoordenadas360) {
            _mapa.move(LatLng(ev.latitude360!, ev.longitude360!), 15.2);
          }
          _focoAplicado = true;
          return;
        }
      }
    }
    _focoAplicado = true;
  }

  void _selecionarEstab(EstabelecimentoModel e) {
    setState(() {
      _estabSelecionado = e;
      _eventoSelecionado = null;
    });
    if (e.temCoordenadas) {
      try {
        _mapa.move(LatLng(e.latitude!, e.longitude!), 15.5);
      } catch (_) {}
    }
  }

  void _selecionarEvento(EventoModel ev) {
    setState(() {
      _eventoSelecionado = ev;
      _estabSelecionado = null;
    });
    if (ev.temCoordenadas360) {
      try {
        _mapa.move(LatLng(ev.latitude360!, ev.longitude360!), 15.2);
      } catch (_) {}
    }
  }

  Future<void> _centralizarEmMim() async {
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
            'Localização não autorizada. O mapa continua funcionando em Barreiras.',
          ),
        ),
      );
      _mapa.move(LocalizacaoServico.barreiras, 13.2);
      return;
    }
    _mapa.move(referencia.ponto, 14.5);
  }

  Future<void> _abrirRota(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
    final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o mapa externo.')),
      );
    }
  }

  double? _distancia(LatLng? destino) {
    final pos = _posicaoUsuario;
    if (pos == null || destino == null) return null;
    return _localizacao.distanciaKm(pos, destino);
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final provedor = context.watch<Barreiras360Provedor>();
    final estabs = provedor.estabelecimentos
        .where((e) => e.temCoordenadas)
        .toList();
    final eventos = provedor.eventos
        .where((e) => e.temCoordenadas360)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa — Barreiras 360°'),
        actions: [
          IconButton(
            onPressed: () => provedor.carregar(forcar: true),
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapa,
              options: MapOptions(
                initialCenter: LocalizacaoServico.barreiras,
                initialZoom: 13.2,
                minZoom: 10,
                maxZoom: 18,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'br.com.afest.app',
                ),
                MarkerLayer(
                  markers: [
                    ...estabs.map((e) {
                      final selecionado = _estabSelecionado?.id == e.id;
                      return Marker(
                        point: LatLng(e.latitude!, e.longitude!),
                        width: selecionado ? 50 : 42,
                        height: selecionado ? 50 : 42,
                        child: GestureDetector(
                          onTap: () => _selecionarEstab(e),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: selecionado
                                  ? AfestGradientes.primario
                                  : null,
                              color: selecionado
                                  ? null
                                  : (escuro
                                        ? AfestCores.surfaceDark
                                        : Colors.white),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selecionado
                                    ? Colors.white
                                    : AfestCores.primary,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(
                              iconeCategoriaEstabelecimento(e.categoriaSlug),
                              color: selecionado
                                  ? Colors.white
                                  : AfestCores.primary,
                              size: selecionado ? 22 : 18,
                            ),
                          ),
                        ),
                      );
                    }),
                    ...eventos.map((ev) {
                      final selecionado = _eventoSelecionado?.id == ev.id;
                      return Marker(
                        point: LatLng(ev.latitude360!, ev.longitude360!),
                        width: selecionado ? 52 : 44,
                        height: selecionado ? 52 : 44,
                        child: GestureDetector(
                          onTap: () => _selecionarEvento(ev),
                          child: Container(
                            decoration: BoxDecoration(
                              color: selecionado
                                  ? AfestCores.secondary
                                  : AfestCores.amber,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.32),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.celebration_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      );
                    }),
                    if (_posicaoUsuario != null)
                      Marker(
                        point: _posicaoUsuario!,
                        width: 26,
                        height: 26,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AfestCores.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: AfestCores.accent.withValues(alpha: 0.5),
                                blurRadius: 10,
                              ),
                            ],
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
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: escuro
                    ? AfestCores.cardDark.withValues(alpha: 0.94)
                    : Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.pin_drop_rounded,
                    color: AfestCores.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${estabs.length} estabelecimento(s) e ${eventos.length} evento(s) com localização real',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_estabSelecionado != null || _eventoSelecionado != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 16,
              child: _CartaoMapaSelecao(
                estabelecimento: _estabSelecionado,
                evento: _eventoSelecionado,
                distanciaKm: _estabSelecionado != null
                    ? _distancia(
                        _estabSelecionado!.temCoordenadas
                            ? LatLng(
                                _estabSelecionado!.latitude!,
                                _estabSelecionado!.longitude!,
                              )
                            : null,
                      )
                    : _distancia(
                        _eventoSelecionado!.temCoordenadas360
                            ? LatLng(
                                _eventoSelecionado!.latitude360!,
                                _eventoSelecionado!.longitude360!,
                              )
                            : null,
                      ),
                onFechar: () => setState(() {
                  _estabSelecionado = null;
                  _eventoSelecionado = null;
                }),
                onDetalhes: () {
                  if (_estabSelecionado != null) {
                    context.push(
                      '/barreiras360/estabelecimento/${_estabSelecionado!.id}',
                    );
                  } else if (_eventoSelecionado != null) {
                    context.push(
                      '/barreiras360/evento/${_eventoSelecionado!.id}',
                    );
                  }
                },
                onRota: () {
                  if (_estabSelecionado != null &&
                      _estabSelecionado!.temCoordenadas) {
                    _abrirRota(
                      _estabSelecionado!.latitude!,
                      _estabSelecionado!.longitude!,
                    );
                  } else if (_eventoSelecionado != null &&
                      _eventoSelecionado!.temCoordenadas360) {
                    _abrirRota(
                      _eventoSelecionado!.latitude360!,
                      _eventoSelecionado!.longitude360!,
                    );
                  }
                },
              ),
            ),
          Positioned(
            right: 14,
            bottom: _estabSelecionado != null || _eventoSelecionado != null
                ? 200
                : 24,
            child: FloatingActionButton.small(
              heroTag: 'barreiras360_minha_localizacao',
              onPressed: _buscandoLocalizacao ? null : _centralizarEmMim,
              tooltip: 'Centralizar na minha localização',
              child: _buscandoLocalizacao
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartaoMapaSelecao extends StatelessWidget {
  final EstabelecimentoModel? estabelecimento;
  final EventoModel? evento;
  final double? distanciaKm;
  final VoidCallback onFechar;
  final VoidCallback onDetalhes;
  final VoidCallback onRota;

  const _CartaoMapaSelecao({
    required this.estabelecimento,
    required this.evento,
    required this.distanciaKm,
    required this.onFechar,
    required this.onDetalhes,
    required this.onRota,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final e = estabelecimento;
    final ev = evento;
    final nome = e?.nome ?? ev?.titulo ?? '';
    final categoria = e != null
        ? (e.categoriaNome ?? 'Estabelecimento')
        : 'Evento';
    final endereco = e != null
        ? (e.enderecoCompleto.isEmpty ? 'Endereço não informado' : e.enderecoCompleto)
        : [
            ev?.local,
            ev?.cidade,
            ev?.estado,
          ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');
    final temCoordenadas = e != null
        ? e.temCoordenadas
        : (ev?.temCoordenadas360 ?? false);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: escuro ? 0.35 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: onFechar,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Badge360(
                icone: e != null
                    ? iconeCategoriaEstabelecimento(e.categoriaSlug)
                    : Icons.celebration_rounded,
                texto: categoria,
              ),
              if (e != null)
                Badge360(
                  texto: e.verificado ? 'Verificado' : 'Fonte parcial',
                  cor: e.verificado ? AfestCores.accent : AfestCores.amber,
                )
              else
                const Badge360(
                  texto: 'Evento verificado',
                  cor: AfestCores.accent,
                ),
              if (distanciaKm != null)
                Badge360(
                  icone: Icons.near_me_rounded,
                  texto: formatarDistancia(distanciaKm!),
                  cor: AfestCores.success,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: AfestCores.secondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  endereco.isEmpty ? 'Endereço não informado' : endereco,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: escuro
                        ? AfestCores.mutedDark
                        : AfestCores.mutedLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDetalhes,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Ver detalhes'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: temCoordenadas ? onRota : null,
                  icon: const Icon(Icons.directions_rounded, size: 16),
                  label: const Text('Traçar rota'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

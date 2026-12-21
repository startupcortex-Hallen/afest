import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/categorias_estilo.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/servicos/localizacao_servico.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/widgets/imagem_evento.dart';

class MapaEventosScreen extends StatefulWidget {
  const MapaEventosScreen({super.key});

  @override
  State<MapaEventosScreen> createState() => _MapaEventosScreenState();
}

class _MapaEventosScreenState extends State<MapaEventosScreen> {
  final MapController _mapa = MapController();
  final LocalizacaoServico _localizacao = LocalizacaoServico();
  LatLng? _posicaoUsuario;
  bool _buscandoLocalizacao = false;
  bool _carregou = false;

  static const LatLng _centroLuisEduardo = LatLng(-12.0966, -45.7971);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ConteudoProvedor>().carregar().then((_) {
        if (mounted) setState(() => _carregou = true);
      });
    });
  }

  @override
  void dispose() {
    _mapa.dispose();
    super.dispose();
  }

  LatLng get _centro {
    final provedor = context.read<ConteudoProvedor>();
    return provedor.cidade == 'Luís Eduardo Magalhães'
        ? _centroLuisEduardo
        : LocalizacaoServico.barreiras;
  }

  Future<void> _centralizarEmMim() async {
    setState(() => _buscandoLocalizacao = true);
    final referencia = await _localizacao.obterReferencia();
    if (!mounted) return;
    setState(() => _buscandoLocalizacao = false);
    if (!referencia.doUsuario) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Localização não autorizada. O mapa continua funcionando em Barreiras.',
          ),
        ),
      );
      _mapa.move(_centro, 13.2);
      return;
    }
    setState(() => _posicaoUsuario = referencia.ponto);
    _mapa.move(referencia.ponto, 14.5);
  }

  Future<void> _abrirNavegacao(EventoModel evento) async {
    final lat = evento.latitude;
    final lng = evento.longitude;
    if (lat == null || lng == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o mapa externo.')),
      );
    }
  }

  Future<void> _mostrarEvento(EventoModel evento) async {
    final estilo = estiloCategoria(evento.categoriaNome);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final escuro = Theme.of(ctx).brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ImagemEvento(
                  url: evento.bannerUrl,
                  width: double.infinity,
                  height: 160,
                  borderRadius: BorderRadius.circular(18),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: estilo.cores),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    evento.categoriaNome ?? 'Evento',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  evento.titulo,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatarDataHora(evento.dataInicioIso),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AfestCores.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [evento.local, evento.cidade]
                      .whereType<String>()
                      .where((v) => v.trim().isNotEmpty)
                      .join(' • '),
                  style: TextStyle(
                    fontSize: 12,
                    color: escuro
                        ? AfestCores.mutedDark
                        : AfestCores.mutedLight,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  evento.preco <= 0
                      ? 'Entrada gratuita'
                      : 'A partir de ${formatarPreco(evento.preco)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AfestCores.secondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          context.push('/evento/${evento.id}');
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 17),
                        label: const Text('Ver detalhes'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => _abrirNavegacao(evento),
                      icon: const Icon(Icons.directions_rounded, size: 17),
                      label: const Text('Como chegar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provedor = context.watch<ConteudoProvedor>();
    final eventos = provedor.eventosCidade
        .where((evento) => evento.temCoordenadas)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('Mapa — ${provedor.cidade}')),
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapa,
              options: MapOptions(
                initialCenter: _centro,
                initialZoom: 13.2,
                minZoom: 9,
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
                    ...eventos.map((evento) {
                      final estilo = estiloCategoria(evento.categoriaNome);
                      return Marker(
                        point: LatLng(evento.latitude!, evento.longitude!),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _mostrarEvento(evento),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: estilo.cores),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              estilo.icone,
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
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AfestCores.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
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
                    Icons.location_on_rounded,
                    color: AfestCores.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${provedor.cidade} • ${eventos.length} evento(s) no mapa',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!_carregou && provedor.carregando)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ),
          ),
          if (eventos.isEmpty && _carregou)
            Positioned(
              left: 18,
              right: 18,
              bottom: 30,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Text(
                  'Nenhum evento desta cidade possui coordenadas cadastradas. '
                  'O organizador pode informar latitude e longitude ao editar o evento.',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ),
          Positioned(
            right: 16,
            bottom: 28,
            child: FloatingActionButton.small(
              heroTag: 'mapa_localizacao',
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

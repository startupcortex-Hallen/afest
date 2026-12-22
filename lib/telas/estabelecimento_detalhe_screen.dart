import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:afest/core/barreiras360_util.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/estabelecimento_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/repositorios/estabelecimento_repositorio.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/barreiras360_provedor.dart';
import 'package:afest/widgets/barreiras360_widgets.dart';

class EstabelecimentoDetalheScreen extends StatefulWidget {
  final String estabelecimentoId;

  const EstabelecimentoDetalheScreen({super.key, required this.estabelecimentoId});

  @override
  State<EstabelecimentoDetalheScreen> createState() =>
      _EstabelecimentoDetalheScreenState();
}

class _EstabelecimentoDetalheScreenState
    extends State<EstabelecimentoDetalheScreen> {
  final _repo = EstabelecimentoRepositorio();
  final _eventoRepo = EventoRepositorio();

  EstabelecimentoModel? _estabelecimento;
  List<EstabelecimentoFotoModel> _fotos = [];
  List<EstabelecimentoHorarioModel> _horarios = [];
  List<EstabelecimentoHorarioEspecialModel> _especiais = [];
  List<EstabelecimentoLinkModel> _links = [];
  List<EstabelecimentoFonteModel> _fontes = [];
  List<EventoModel> _eventos = [];
  bool _carregando = true;
  String? _erro;
  bool _favorito = false;
  int _fotoAtual = 0;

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
      final estab = await _repo.buscarPublicoPorId(widget.estabelecimentoId);
      if (estab == null) {
        throw StateError('Estabelecimento não encontrado ou não aprovado.');
      }
      final resultados = await Future.wait([
        _repo.listarFotosPublicas(estab.id),
        _repo.listarHorariosPublicos(estabelecimentoId: estab.id),
        _repo.listarHorariosEspeciaisPublicos(estabelecimentoId: estab.id),
        _repo.listarLinksPublicos(estab.id),
        _repo.listarFontesPublicas(estab.id),
        _eventoRepo.listar360Publicos(estabelecimentoId: estab.id),
      ]);
      if (!mounted) return;
      final provedor = context.read<Barreiras360Provedor>();
      setState(() {
        _estabelecimento = estab;
        _fotos = resultados[0] as List<EstabelecimentoFotoModel>;
        _horarios = resultados[1] as List<EstabelecimentoHorarioModel>;
        _especiais =
            resultados[2] as List<EstabelecimentoHorarioEspecialModel>;
        _links = resultados[3] as List<EstabelecimentoLinkModel>;
        _fontes = resultados[4] as List<EstabelecimentoFonteModel>;
        _eventos = resultados[5] as List<EventoModel>;
        _favorito = provedor.ehFavoritoEstab(estab.id);
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = Erros.mensagem(
          e,
          fallback: 'Não foi possível carregar o estabelecimento.',
        );
        _carregando = false;
      });
    }
  }

  Future<void> _abrirUrl(String? url) async {
    final endereco = (url ?? '').trim();
    if (endereco.isEmpty) return;
    final uri = Uri.tryParse(endereco);
    if (uri == null) return;
    final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link.')),
      );
    }
  }

  Future<void> _alternarFavorito() async {
    final estab = _estabelecimento;
    if (estab == null) return;
    if (!context.read<AuthProvedor>().logado) {
      await mostrarConviteLogin(
        context,
        redirect: '/barreiras360/estabelecimento/${estab.id}',
        titulo: 'Quero conhecer',
        mensagem:
            'Entre ou crie sua conta para salvar este lugar e receber recomendações.',
      );
      return;
    }
    try {
      final favorito = await context
          .read<Barreiras360Provedor>()
          .alternarFavoritoEstab(estab.id);
      if (!mounted) return;
      setState(() => _favorito = favorito);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            favorito
                ? 'Salvo em "Quero conhecer".'
                : 'Removido de "Quero conhecer".',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar: $e')),
      );
    }
  }

  String? _urlRota(EstabelecimentoModel e) {
    if (e.temCoordenadas) {
      return 'https://www.google.com/maps/dir/?api=1&destination=${e.latitude},${e.longitude}';
    }
    final endereco = e.enderecoCompleto.trim();
    if (endereco.isEmpty) return null;
    return 'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(endereco)}';
  }

  Future<void> _compartilhar(EstabelecimentoModel e) async {
    final link =
        'https://startupcortex-hallen.github.io/afest/#/barreiras360/estabelecimento/${e.id}';
    await Share.share(
      '${e.nome}\n${e.enderecoCompleto}\n\nNo Afest Barreiras 360°: $link',
    );
  }

  String _urlLink(EstabelecimentoLinkModel link) {
    final url = (link.url ?? '').trim();
    if (url.isNotEmpty) return url;
    if (link.tipo == 'instagram') {
      final handle = link.valor.replaceAll('@', '');
      return 'https://instagram.com/$handle';
    }
    if (link.tipo == 'facebook') {
      return 'https://facebook.com/${link.valor}';
    }
    if (link.tipo == 'site') {
      return link.valor.startsWith('http') ? link.valor : 'https://${link.valor}';
    }
    return '';
  }

  String _whatsAppUrl(String? valor) {
    final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.isEmpty) return '';
    final numero = digitos.startsWith('55') ? digitos : '55$digitos';
    return 'https://wa.me/$numero';
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final e = _estabelecimento;

    return Scaffold(
      appBar: AppBar(
        title: Text(e?.nome ?? 'Estabelecimento'),
        actions: [
          if (e != null)
            IconButton(
              onPressed: () => _compartilhar(e),
              tooltip: 'Compartilhar',
              icon: const Icon(Icons.share_rounded),
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : e == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.store_mall_directory_outlined,
                        size: 58,
                        color: AfestCores.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _erro ?? 'Estabelecimento não encontrado.',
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
              )
            : RefreshIndicator(
                onRefresh: _carregar,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 36),
                  children: [
                    _Galeria(
                      fotos: _fotos,
                      estabelecimento: e,
                      fotoAtual: _fotoAtual,
                      onPageChanged: (i) => setState(() => _fotoAtual = i),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  e.nome,
                                  style: TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: escuro
                                        ? Colors.white
                                        : AfestCores.textLight,
                                  ),
                                ),
                              ),
                              if (e.verificado)
                                const Badge360(
                                  icone: Icons.verified_rounded,
                                  texto: 'Verificado',
                                  cor: AfestCores.accent,
                                ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Badge360(
                                icone: iconeCategoriaEstabelecimento(
                                  e.categoriaSlug,
                                ),
                                texto: e.categoriaNome ?? 'Estabelecimento',
                              ),
                              _StatusBadge360(
                                status: calcularStatusEstabelecimento(
                                  semanais: _horarios,
                                  especiais: _especiais,
                                ),
                              ),
                              if (rotuloFaixaPreco(e.faixaPreco) != null)
                                Badge360(
                                  icone: Icons.payments_outlined,
                                  texto: rotuloFaixaPreco(e.faixaPreco)!,
                                  cor: AfestCores.amber,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _LinhaDetalhe(
                            icone: Icons.location_on_outlined,
                            texto: e.enderecoCompleto.isEmpty
                                ? 'Endereço não informado'
                                : e.enderecoCompleto,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _alternarFavorito,
                                icon: Icon(
                                  _favorito
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _favorito
                                      ? 'Quero conhecer ✓'
                                      : 'Quero conhecer',
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _urlRota(e) == null
                                    ? null
                                    : () => _abrirUrl(_urlRota(e)),
                                icon: const Icon(
                                  Icons.directions_rounded,
                                  size: 18,
                                ),
                                label: const Text('Traçar rota'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _compartilhar(e),
                                icon: const Icon(Icons.share_rounded, size: 17),
                                label: const Text('Compartilhar'),
                              ),
                            ],
                          ),
                          if ((e.descricao ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 18),
                            Text(
                              e.descricao!.trim(),
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.45,
                                color: escuro
                                    ? AfestCores.mutedDark
                                    : AfestCores.mutedLight,
                              ),
                            ),
                          ],
                          if (_links.isNotEmpty ||
                              (e.telefone ?? '').isNotEmpty ||
                              (e.whatsapp ?? '').isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'Contato e redes',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: escuro
                                    ? Colors.white
                                    : AfestCores.textLight,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if ((e.telefone ?? '').trim().isNotEmpty)
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.phone_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      e.telefone!,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () => _abrirUrl(
                                      'tel:${e.telefone!.replaceAll(RegExp(r'[^\d+]'), '')}',
                                    ),
                                  ),
                                if (_whatsAppUrl(e.whatsapp).isNotEmpty)
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.chat_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'WhatsApp',
                                      style: TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () =>
                                        _abrirUrl(_whatsAppUrl(e.whatsapp)),
                                  ),
                                ..._links.map((l) {
                                  final url = _urlLink(l);
                                  if (url.isEmpty) return const SizedBox.shrink();
                                  return ActionChip(
                                    avatar: Icon(
                                      l.tipo == 'instagram'
                                          ? Icons.camera_alt_outlined
                                          : l.tipo == 'facebook'
                                          ? Icons.facebook_rounded
                                          : Icons.language_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      l.tipo == 'instagram'
                                          ? l.valor
                                          : l.tipo == 'facebook'
                                          ? 'Facebook'
                                          : l.tipo == 'site'
                                          ? 'Site'
                                          : l.valor,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () => _abrirUrl(url),
                                  );
                                }),
                              ],
                            ),
                          ],
                          const SizedBox(height: 18),
                          Text(
                            'Localização',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _MapaPrevia(
                            estabelecimento: e,
                            onTap: e.temCoordenadas
                                ? () => context.push(
                                    '/barreiras360/mapa?estabelecimento=${e.id}',
                                  )
                                : null,
                          ),
                          if (!e.temCoordenadas)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Coordenadas não informadas pela fonte pública; a rota externa usa o endereço cadastrado.',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: escuro
                                      ? AfestCores.mutedDark
                                      : AfestCores.mutedLight,
                                ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          Text(
                            'Horários de funcionamento',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _QuadroHorarios(
                            horarios: _horarios,
                            especiais: _especiais,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Programação e eventos',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_eventos.isEmpty)
                            Text(
                              'Nenhum evento verificado cadastrado neste estabelecimento no momento.',
                              style: TextStyle(
                                fontSize: 12,
                                color: escuro
                                    ? AfestCores.mutedDark
                                    : AfestCores.mutedLight,
                              ),
                            )
                          else
                            SizedBox(
                              height: 236,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _eventos.length,
                                itemBuilder: (context, index) {
                                  final ev = _eventos[index];
                                  return CartaoEvento360(
                                    evento: ev,
                                    largura: 245,
                                    onTap: () => context.push(
                                      '/barreiras360/evento/${ev.id}',
                                    ),
                                  );
                                },
                              ),
                            ),
                          if (_fontes.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            Text(
                              'Fontes e verificação',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: escuro
                                    ? Colors.white
                                    : AfestCores.textLight,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ..._fontes.map(
                              (f) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: escuro
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : Colors.white.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: escuro
                                        ? AfestCores.borderDark
                                        : AfestCores.borderLight,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            f.fonteNome,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Badge360(
                                          texto: f.statusVerificacao,
                                          cor: f.statusVerificacao == 'verificado'
                                              ? AfestCores.success
                                              : AfestCores.amber,
                                        ),
                                      ],
                                    ),
                                    if (f.verificadoEm != null)
                                      Text(
                                        'Verificado em ${f.verificadoEm!.split('T').first}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: escuro
                                              ? AfestCores.mutedDark
                                              : AfestCores.mutedLight,
                                        ),
                                      ),
                                    if ((f.observacao ?? '').isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        f.observacao!,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                    if ((f.fonteUrl ?? '').isNotEmpty)
                                      TextButton(
                                        onPressed: () => _abrirUrl(f.fonteUrl),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 28),
                                        ),
                                        child: const Text(
                                          'Abrir fonte',
                                          style: TextStyle(fontSize: 10),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Galeria extends StatelessWidget {
  final List<EstabelecimentoFotoModel> fotos;
  final EstabelecimentoModel estabelecimento;
  final int fotoAtual;
  final ValueChanged<int> onPageChanged;

  const _Galeria({
    required this.fotos,
    required this.estabelecimento,
    required this.fotoAtual,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (fotos.isEmpty) {
      return Stack(
        children: [
          ImagemEstabelecimento360(
            url: estabelecimento.fotoPrincipal,
            categoriaSlug: estabelecimento.categoriaSlug,
            width: double.infinity,
            height: 210,
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.45),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          const Positioned(
            left: 16,
            bottom: 12,
            child: Text(
              'Sem foto pública cadastrada',
              style: TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ),
        ],
      );
    }
    return SizedBox(
      height: 230,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: fotos.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              final foto = fotos[index];
              return CachedNetworkImage(
                imageUrl: foto.url,
                fit: BoxFit.cover,
                width: double.infinity,
                placeholder: (_, _) => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                errorWidget: (_, _, _) => ImagemEstabelecimento360(
                  url: null,
                  categoriaSlug: estabelecimento.categoriaSlug,
                  height: 230,
                  width: double.infinity,
                ),
              );
            },
          ),
          if (fotos.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  fotos.length,
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: fotoAtual == i ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: fotoAtual == i ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusBadge360 extends StatelessWidget {
  final ResultadoStatusEstabelecimento status;

  const _StatusBadge360({required this.status});

  @override
  Widget build(BuildContext context) {
    return Badge360(
      icone: status.status == StatusEstabelecimento.aberto
          ? Icons.check_circle_outline_rounded
          : status.status == StatusEstabelecimento.fechado
          ? Icons.cancel_outlined
          : Icons.schedule_rounded,
      texto: status.rotulo,
      cor: corStatusEstabelecimento(status.status),
    );
  }
}

class _LinhaDetalhe extends StatelessWidget {
  final IconData icone;
  final String texto;

  const _LinhaDetalhe({required this.icone, required this.texto});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 17, color: AfestCores.primary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
            ),
          ),
        ),
      ],
    );
  }
}

class _MapaPrevia extends StatelessWidget {
  final EstabelecimentoModel estabelecimento;
  final VoidCallback? onTap;

  const _MapaPrevia({required this.estabelecimento, this.onTap});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    if (!estabelecimento.temCoordenadas) {
      return Container(
        height: 110,
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.location_off_outlined,
              color: AfestCores.mutedLight,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Localização no mapa não informada pela fonte pública.',
                style: TextStyle(fontSize: 11),
              ),
            ),
          ],
        ),
      );
    }
    final ponto = LatLng(
      estabelecimento.latitude!,
      estabelecimento.longitude!,
    );
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 165,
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
                          child: Icon(
                            iconeCategoriaEstabelecimento(
                              estabelecimento.categoriaSlug,
                            ),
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

class _QuadroHorarios extends StatelessWidget {
  final List<EstabelecimentoHorarioModel> horarios;
  final List<EstabelecimentoHorarioEspecialModel> especiais;

  const _QuadroHorarios({required this.horarios, required this.especiais});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: Column(
        children: [
          for (var dia = 1; dia <= 7; dia++)
            Builder(
              builder: (context) {
                EstabelecimentoHorarioModel? h;
                for (final item in horarios) {
                  if (item.diaSemana == dia) {
                    h = item;
                    break;
                  }
                }
                final texto = h == null
                    ? 'Não informado'
                    : h.fechado
                    ? 'Fechado'
                    : '${h.abre ?? '--'} às ${h.fecha ?? '--'}${_viraDia(h.abre, h.fecha) ? ' (dia seguinte)' : ''}';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 74,
                        child: Text(
                          rotuloDiaSemana(dia),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          texto,
                          style: TextStyle(
                            fontSize: 11,
                            color: h == null
                                ? (escuro
                                      ? AfestCores.mutedDark
                                      : AfestCores.mutedLight)
                                : (escuro
                                      ? Colors.white
                                      : AfestCores.textLight),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          if (especiais.isNotEmpty) ...[
            const Divider(height: 18),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Horários especiais',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 4),
            ...especiais.map(
              (e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 74,
                      child: Text(
                        e.data.length >= 10 ? e.data.substring(0, 10) : e.data,
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        e.fechado
                            ? 'Fechado${(e.observacao ?? '').isNotEmpty ? ' • ${e.observacao}' : ''}'
                            : '${e.abre ?? '--'} às ${e.fecha ?? '--'}${(e.observacao ?? '').isNotEmpty ? ' • ${e.observacao}' : ''}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (horarios.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'A fonte pública consultada não informou os horários deste estabelecimento.',
                  style: TextStyle(
                    fontSize: 10,
                    color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _viraDia(String? abre, String? fecha) {
    if (abre == null || fecha == null) return false;
    return fecha.compareTo(abre) <= 0;
  }
}

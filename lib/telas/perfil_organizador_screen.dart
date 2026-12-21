import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/organizador_model.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/organizador_repositorio.dart';
import 'package:afest/widgets/avatar_usuario.dart';
import 'package:afest/widgets/cartao_evento.dart';

class PerfilOrganizadorScreen extends StatefulWidget {
  final String perfilId;

  const PerfilOrganizadorScreen({super.key, required this.perfilId});

  @override
  State<PerfilOrganizadorScreen> createState() =>
      _PerfilOrganizadorScreenState();
}

class _PerfilOrganizadorScreenState extends State<PerfilOrganizadorScreen> {
  final _repo = OrganizadorRepositorio();
  final _eventoRepo = EventoRepositorio();
  OrganizadorModel? _organizador;
  List<EventoModel> _eventos = [];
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
      final organizador = await _repo.buscarPublico(widget.perfilId);
      if (organizador == null) {
        throw StateError('Organizador não encontrado ou ainda não aprovado.');
      }
      final eventos = await _eventoRepo.listarPorOrganizador(widget.perfilId);
      if (!mounted) return;
      setState(() {
        _organizador = organizador;
        _eventos = eventos
            .where((evento) => evento.status == 'publicado')
            .where((evento) => Constantes.cidadePermitida(evento.cidade))
            .toList();
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.toString().replaceFirst('Bad state: ', '');
        _carregando = false;
      });
    }
  }

  Future<void> _abrirUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link.')),
      );
    }
  }

  String? _urlWhatsApp(String? valor) {
    final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.isEmpty) return null;
    final numero = digitos.startsWith('55') ? digitos : '55$digitos';
    return 'https://wa.me/$numero';
  }

  String? _urlInstagram(String? valor) {
    final handle = (valor ?? '').replaceAll('@', '').trim();
    if (handle.isEmpty) return null;
    if (handle.startsWith('http')) return handle;
    return 'https://instagram.com/$handle';
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final org = _organizador;

    return Scaffold(
      appBar: AppBar(title: const Text('Organizador')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : org == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    _erro ?? 'Organizador indisponível.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _carregar,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: AfestGradientes.primario,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          AvatarUsuario(
                            nome: org.nomeExibicao,
                            url: org.logoUrl ?? org.avatarUrl,
                            raio: 44,
                            borda: true,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            org.nomeExibicao,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if ((org.descricao ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              org.descricao!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            '${org.eventosPublicados} evento(s) publicado(s)',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_urlWhatsApp(org.whatsapp) != null)
                          _AcaoContato(
                            icone: Icons.chat_rounded,
                            label: 'WhatsApp',
                            onTap: () => _abrirUrl(_urlWhatsApp(org.whatsapp)!),
                          ),
                        if (_urlInstagram(org.instagram) != null)
                          _AcaoContato(
                            icone: Icons.camera_alt_outlined,
                            label: 'Instagram',
                            onTap: () =>
                                _abrirUrl(_urlInstagram(org.instagram)!),
                          ),
                        if ((org.site ?? '').isNotEmpty)
                          _AcaoContato(
                            icone: Icons.language_rounded,
                            label: 'Site',
                            onTap: () => _abrirUrl(org.site!),
                          ),
                        if ((org.emailContato ?? '').isNotEmpty)
                          _AcaoContato(
                            icone: Icons.email_outlined,
                            label: 'E-mail',
                            onTap: () =>
                                _abrirUrl('mailto:${org.emailContato}'),
                          ),
                        if ((org.telefoneContato ?? '').isNotEmpty)
                          _AcaoContato(
                            icone: Icons.phone_outlined,
                            label: 'Telefone',
                            onTap: () =>
                                _abrirUrl('tel:${org.telefoneContato}'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Eventos publicados',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_eventos.isEmpty)
                      Text(
                        'Nenhum evento publicado no momento.',
                        style: TextStyle(
                          fontSize: 12,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      )
                    else
                      ..._eventos.map(
                        (evento) => CartaoEvento(
                          evento: evento,
                          onTap: () => context.push('/evento/${evento.id}'),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _AcaoContato extends StatelessWidget {
  final IconData icone;
  final String label;
  final VoidCallback onTap;

  const _AcaoContato({
    required this.icone,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 16, color: AfestCores.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

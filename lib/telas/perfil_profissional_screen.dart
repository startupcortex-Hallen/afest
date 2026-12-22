import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/profissional_model.dart';
import 'package:afest/dados/modelos/servico_model.dart';
import 'package:afest/dados/repositorios/profissional_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/avatar_usuario.dart';

class PerfilProfissionalScreen extends StatefulWidget {
  final String profissionalId;

  const PerfilProfissionalScreen({super.key, required this.profissionalId});

  @override
  State<PerfilProfissionalScreen> createState() =>
      _PerfilProfissionalScreenState();
}

class _PerfilProfissionalScreenState extends State<PerfilProfissionalScreen> {
  final _repo = ProfissionalRepositorio();
  ProfissionalModel? _profissional;
  List<ServicoModel> _servicos = [];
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
      final profissional = await _repo.buscarPublicoPorId(
        widget.profissionalId,
      );
      if (profissional == null) {
        throw StateError(
          'Profissional não encontrado ou perfil aguardando aprovação.',
        );
      }
      final servicos = await _repo.listarServicosPublicos(
        profissional.profileId,
      );
      if (!mounted) return;
      setState(() {
        _profissional = profissional;
        _servicos = servicos;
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

  String _rotuloPrecoTipo(String? tipo) {
    switch (tipo) {
      case 'por_hora':
        return 'por hora';
      case 'por_pessoa':
        return 'por pessoa';
      case 'por_evento':
        return 'por evento';
      default:
        return 'sob consulta';
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    final profissional = _profissional;
    final ehDono =
        profissional != null &&
        auth.usuarioAtual?.id == profissional.profileId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profissional'),
        actions: [
          if (ehDono)
            IconButton(
              onPressed: () => context.push('/meu-perfil-profissional'),
              tooltip: 'Editar meu perfil profissional',
              icon: const Icon(Icons.edit_rounded),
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
            : profissional == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    _erro ?? 'Profissional indisponível.',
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
                            nome: profissional.nomeExibicao,
                            url: profissional.avatarUrl,
                            raio: 42,
                            borda: true,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            profissional.nomeExibicao,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              _Selo(
                                icone: Icons.work_outline_rounded,
                                texto:
                                    profissional.categoriaNome ?? 'Profissional',
                              ),
                              _Selo(
                                icone: profissional.disponivel
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.pause_circle_outline_rounded,
                                texto: profissional.disponivel
                                    ? 'Disponível'
                                    : 'Indisponível',
                              ),
                              if ((profissional.cidadeNome ?? '')
                                  .trim()
                                  .isNotEmpty)
                                _Selo(
                                  icone: Icons.location_on_outlined,
                                  texto: [
                                    profissional.cidadeNome,
                                    profissional.cidadeUf,
                                  ].whereType<String>().join(', '),
                                ),
                            ],
                          ),
                          if ((profissional.descricao ?? '').isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              profissional.descricao!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_urlWhatsApp(profissional.whatsapp) != null)
                          _AcaoContato(
                            icone: Icons.chat_rounded,
                            label: 'WhatsApp',
                            onTap: () =>
                                _abrirUrl(_urlWhatsApp(profissional.whatsapp)!),
                          ),
                        if (_urlWhatsApp(profissional.telefone) != null)
                          _AcaoContato(
                            icone: Icons.phone_outlined,
                            label: 'Telefone',
                            onTap: () => _abrirUrl(
                              'tel:${profissional.telefone!.replaceAll(RegExp(r'[^\d+]'), '')}',
                            ),
                          ),
                        if (_urlInstagram(profissional.instagram) != null)
                          _AcaoContato(
                            icone: Icons.camera_alt_outlined,
                            label: 'Instagram',
                            onTap: () => _abrirUrl(
                              _urlInstagram(profissional.instagram)!,
                            ),
                          ),
                        if ((profissional.site ?? '').trim().isNotEmpty)
                          _AcaoContato(
                            icone: Icons.language_rounded,
                            label: 'Site',
                            onTap: () => _abrirUrl(profissional.site!.trim()),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Serviços',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_servicos.isEmpty)
                      Text(
                        'Nenhum serviço publicado no momento.',
                        style: TextStyle(
                          fontSize: 12,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      )
                    else
                      ..._servicos.map((servico) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: escuro ? AfestCores.cardDark : Colors.white,
                            borderRadius: BorderRadius.circular(18),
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
                                      servico.nome,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${formatarPreco(servico.preco)} ${_rotuloPrecoTipo(servico.precoTipo)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AfestCores.primary,
                                    ),
                                  ),
                                ],
                              ),
                              if ((servico.descricao ?? '')
                                  .trim()
                                  .isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  servico.descricao!.trim(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.35,
                                    color: escuro
                                        ? AfestCores.mutedDark
                                        : AfestCores.mutedLight,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Selo extends StatelessWidget {
  final IconData icone;
  final String texto;

  const _Selo({required this.icone, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            texto,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/profissional_model.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/provedores/servicos_provedor.dart';
import 'package:afest/widgets/avatar_usuario.dart';

class ServicosTab extends StatefulWidget {
  const ServicosTab({super.key});

  @override
  State<ServicosTab> createState() => _ServicosTabState();
}

class _ServicosTabState extends State<ServicosTab> {
  final TextEditingController _busca = TextEditingController();
  String _termo = '';
  String? _categoriaId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ServicosProvedor>().carregar();
    });
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Future<void> _abrirMeuPerfil() async {
    final auth = context.read<AuthProvedor>();
    if (!auth.logado) {
      await mostrarConviteLogin(
        context,
        redirect: '/meu-perfil-profissional',
        titulo: 'Divulgue seus serviços',
        mensagem:
            'Entre ou crie sua conta para cadastrar sua profissão e aparecer na aba Serviços.',
      );
      return;
    }
    if (mounted) context.push('/meu-perfil-profissional');
  }

  List<ProfissionalModel> _filtrar(
    ServicosProvedor provedor,
    ConteudoProvedor conteudo,
  ) {
    final termo = _termo.trim().isEmpty
        ? ''
        : Constantes.normalizarCidade(_termo);
    final cidadeAtual = conteudo.cidadeAtual;
    return provedor.profissionais.where((p) {
      if (_categoriaId != null && p.categoriaId != _categoriaId) return false;
      final cidadeProf = (p.cidadeNome ?? '').trim();
      if (cidadeAtual != null && cidadeProf.isNotEmpty) {
        if (Constantes.normalizarCidade(cidadeProf) !=
            Constantes.normalizarCidade(cidadeAtual.nome)) {
          return false;
        }
      }
      if (termo.isEmpty) return true;
      final conteudoTexto = [
        p.nomeExibicao,
        p.nome ?? '',
        p.descricao ?? '',
        p.categoriaNome ?? '',
        p.cidadeNome ?? '',
      ].join(' ');
      return Constantes.normalizarCidade(conteudoTexto).contains(termo);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final provedor = context.watch<ServicosProvedor>();
    final conteudo = context.watch<ConteudoProvedor>();
    final auth = context.watch<AuthProvedor>();
    final lista = _filtrar(provedor, conteudo);
    final cidade = conteudo.cidadeAtual?.nome ?? 'sua cidade';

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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Serviços',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: escuro
                                        ? Colors.white
                                        : AfestCores.textLight,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Profissionais para deixar sua festa completa.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: escuro
                                        ? AfestCores.mutedDark
                                        : AfestCores.mutedLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _abrirMeuPerfil,
                            icon: Icon(
                              auth.logado
                                  ? Icons.badge_outlined
                                  : Icons.person_add_alt_1_rounded,
                              size: 18,
                            ),
                            label: Text(
                              auth.logado ? 'Meu perfil' : 'Sou profissional',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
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
                            hintText: 'Buscar profissional ou profissão...',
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
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _ChipProfissao(
                              nome: 'Todos',
                              icone: Icons.apps_rounded,
                              selecionado: _categoriaId == null,
                              onTap: () => setState(() => _categoriaId = null),
                            ),
                            ...provedor.categorias.map(
                              (categoria) => _ChipProfissao(
                                nome: categoria.nome,
                                icone: _iconeProfissao(categoria.nome),
                                selecionado: _categoriaId == categoria.id,
                                onTap: () => setState(
                                  () => _categoriaId =
                                      _categoriaId == categoria.id
                                      ? null
                                      : categoria.id,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Profissionais em $cidade',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (provedor.carregando && provedor.profissionais.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 120),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (provedor.erro != null && provedor.profissionais.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EstadoErro(
                    mensagem: provedor.erro!,
                    onTentar: () => provedor.carregar(forcar: true),
                  ),
                )
              else if (lista.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 30, 32, 120),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.handyman_outlined,
                          size: 60,
                          color: AfestCores.primary,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Nenhum profissional encontrado',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          provedor.profissionais.isEmpty
                              ? 'Ainda não há profissionais aprovados. Se você presta serviços para festas, cadastre seu perfil.'
                              : 'Ajuste a busca, a profissão ou a cidade selecionada.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton(
                          onPressed: () {
                            _busca.clear();
                            setState(() {
                              _termo = '';
                              _categoriaId = null;
                            });
                          },
                          child: const Text('Limpar filtros'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                  sliver: SliverList.builder(
                    itemCount: lista.length,
                    itemBuilder: (context, index) {
                      final profissional = lista[index];
                      return _CartaoProfissional(
                        profissional: profissional,
                        onTap: () =>
                            context.push('/profissional/${profissional.id}'),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _iconeProfissao(String? nome) {
  final normalizado = Constantes.normalizarCidade(nome ?? '');
  if (normalizado.contains('bar')) return Icons.local_bar_rounded;
  if (normalizado.contains('gar')) return Icons.room_service_rounded;
  if (normalizado.contains('coz') || normalizado.contains('churr')) {
    return Icons.restaurant_rounded;
  }
  if (normalizado.contains('segur')) return Icons.security_rounded;
  if (normalizado.contains('fot')) return Icons.photo_camera_rounded;
  if (normalizado == 'dj' || normalizado.contains('music')) {
    return Icons.music_note_rounded;
  }
  if (normalizado.contains('decor')) return Icons.palette_rounded;
  if (normalizado.contains('recep')) return Icons.support_agent_rounded;
  if (normalizado.contains('organiz')) return Icons.event_available_rounded;
  return Icons.handyman_rounded;
}

class _ChipProfissao extends StatelessWidget {
  final String nome;
  final IconData icone;
  final bool selecionado;
  final VoidCallback onTap;

  const _ChipProfissao({
    required this.nome,
    required this.icone,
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
          gradient: selecionado ? AfestGradientes.primario : null,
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

class _CartaoProfissional extends StatelessWidget {
  final ProfissionalModel profissional;
  final VoidCallback onTap;

  const _CartaoProfissional({required this.profissional, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final cidade = [
      profissional.cidadeNome,
      profissional.cidadeUf,
    ].whereType<String>().where((v) => v.trim().isNotEmpty).join(', ');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AvatarUsuario(
              nome: profissional.nomeExibicao,
              url: profissional.avatarUrl,
              raio: 26,
              borda: true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          profissional.nomeExibicao,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (profissional.disponivel
                                  ? AfestCores.success
                                  : AfestCores.mutedLight)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          profissional.disponivel
                              ? 'Disponível'
                              : 'Indisponível',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: profissional.disponivel
                                ? AfestCores.success
                                : (escuro
                                      ? AfestCores.mutedDark
                                      : AfestCores.mutedLight),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AfestCores.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _iconeProfissao(profissional.categoriaNome),
                              size: 12,
                              color: AfestCores.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              profissional.categoriaNome ?? 'Profissional',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AfestCores.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (cidade.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 12,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              cidade,
                              style: TextStyle(
                                fontSize: 10,
                                color: escuro
                                    ? AfestCores.mutedDark
                                    : AfestCores.mutedLight,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  if ((profissional.descricao ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Text(
                      profissional.descricao!.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
            ),
          ],
        ),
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
            size: 60,
            color: AfestCores.danger,
          ),
          const SizedBox(height: 14),
          const Text(
            'Não foi possível carregar os serviços',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(mensagem, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: onTentar,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}

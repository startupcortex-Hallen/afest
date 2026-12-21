import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/categorias_estilo.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/categoria_model.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/widgets/cartao_evento.dart';

class ExplorarTab extends StatefulWidget {
  const ExplorarTab({super.key});

  @override
  State<ExplorarTab> createState() => _ExplorarTabState();
}

class _ExplorarTabState extends State<ExplorarTab> {
  String? _categoriaId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ConteudoProvedor>().carregar();
    });
  }

  Future<void> _favoritar(EventoModel evento) async {
    if (evento.id == null) return;
    if (context.read<AuthProvedor>().usuarioAtual == null) {
      await mostrarConviteLogin(
        context,
        redirect: '/explorar',
        titulo: 'Entre para favoritar',
        mensagem:
            'Crie sua conta ou entre para salvar seus eventos favoritos.',
      );
      return;
    }
    try {
      await context.read<ConteudoProvedor>().alternarFavorito(evento.id!);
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
    final categorias = provedor.categorias;
    final eventos = provedor.filtrarPorCategoria(_categoriaId);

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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Explorar',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Encontre a sua próxima experiência.',
                        style: TextStyle(
                          fontSize: 13,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (provedor.carregando && categorias.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: categorias.length + 1,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 2.2,
                              ),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return _CartaoCategoria(
                                nome: 'Todos os eventos',
                                categoria: null,
                                total: provedor.eventosFuturos.length,
                                selecionada: _categoriaId == null,
                                onTap: () =>
                                    setState(() => _categoriaId = null),
                              );
                            }
                            final categoria = categorias[index - 1];
                            return _CartaoCategoria(
                              nome: categoria.nome,
                              categoria: categoria,
                              total: provedor
                                  .filtrarPorCategoria(categoria.id)
                                  .length,
                              selecionada: _categoriaId == categoria.id,
                              onTap: () => setState(
                                () =>
                                    _categoriaId = _categoriaId == categoria.id
                                    ? null
                                    : categoria.id,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Text(
                    _categoriaId == null
                        ? 'Todos os eventos'
                        : 'Eventos de ${categorias.firstWhere((c) => c.id == _categoriaId, orElse: () => CategoriaModel(nome: 'categoria')).nome}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: escuro ? Colors.white : AfestCores.textLight,
                    ),
                  ),
                ),
              ),
              if (eventos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 120),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.event_busy_rounded,
                          size: 60,
                          color: AfestCores.primary,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          provedor.carregando
                              ? 'Carregando eventos...'
                              : 'Nenhum evento nesta categoria.',
                          style: const TextStyle(fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                )
              else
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
          ),
        ),
      ),
    );
  }
}

class _CartaoCategoria extends StatelessWidget {
  final String nome;
  final CategoriaModel? categoria;
  final int total;
  final bool selecionada;
  final VoidCallback onTap;

  const _CartaoCategoria({
    required this.nome,
    required this.categoria,
    required this.total,
    required this.selecionada,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final estilo = estiloCategoria(categoria?.nome ?? nome);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: selecionada
                ? estilo.cores
                : estilo.cores.map((c) => c.withValues(alpha: 0.22)).toList(),
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selecionada
                ? Colors.white.withValues(alpha: 0.5)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(estilo.icone, color: Colors.white, size: 24),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$total eventos',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

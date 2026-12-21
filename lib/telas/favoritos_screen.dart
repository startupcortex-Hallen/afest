import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/provedores/conteudo_provedor.dart';
import 'package:afest/widgets/cartao_evento.dart';

class FavoritosScreen extends StatefulWidget {
  const FavoritosScreen({super.key});

  @override
  State<FavoritosScreen> createState() => _FavoritosScreenState();
}

class _FavoritosScreenState extends State<FavoritosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ConteudoProvedor>().carregar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final provedor = context.watch<ConteudoProvedor>();
    final favoritos = provedor.eventos
        .where((e) => provedor.favoritos.contains(e.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Favoritos')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: favoritos.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.favorite_border_rounded,
                        size: 70,
                        color: AfestCores.secondary,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Nenhum favorito ainda',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Toque no coração de um evento para salvá-lo aqui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.explore_rounded),
                        label: const Text('Explorar eventos'),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: () => provedor.carregar(forcar: true),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                  itemCount: favoritos.length,
                  itemBuilder: (context, index) {
                    final evento = favoritos[index];
                    return CartaoEvento(
                      evento: evento,
                      favorito: true,
                      onFavoritar: () => provedor.alternarFavorito(evento.id!),
                      onTap: () => context.push('/evento/${evento.id}'),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

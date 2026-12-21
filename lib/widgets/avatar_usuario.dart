import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';

class AvatarUsuario extends StatelessWidget {
  final String nome;
  final String? url;
  final double raio;
  final bool borda;

  const AvatarUsuario({
    super.key,
    required this.nome,
    this.url,
    this.raio = 22,
    this.borda = false,
  });

  @override
  Widget build(BuildContext context) {
    final endereco = (url ?? '').trim();
    final iniciais = iniciaisDe(nome.isEmpty ? 'Afest' : nome);
    final avatar = Container(
      width: raio * 2,
      height: raio * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AfestGradientes.primario,
      ),
      child: endereco.isEmpty
          ? Center(
              child: Text(
                iniciais,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: raio * 0.75,
                ),
              ),
            )
          : ClipOval(
              child: CachedNetworkImage(
                imageUrl: endereco,
                fit: BoxFit.cover,
                width: raio * 2,
                height: raio * 2,
                errorWidget: (_, _, _) => Center(
                  child: Text(
                    iniciais,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: raio * 0.75,
                    ),
                  ),
                ),
              ),
            ),
    );
    if (!borda) return avatar;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AfestGradientes.primario,
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).scaffoldBackgroundColor,
        ),
        child: avatar,
      ),
    );
  }
}

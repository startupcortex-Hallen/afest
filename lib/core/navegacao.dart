import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/widgets/botao_gradiente.dart';

void voltarAfest(BuildContext context, {String fallback = '/'}) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  context.go(fallback);
}

String _rotaAuth(String rota, String? redirect) {
  if (redirect == null || redirect.isEmpty) return rota;
  return Uri(path: rota, queryParameters: {'redirect': redirect}).toString();
}

String rotaLogin({String? redirect}) => _rotaAuth('/login', redirect);

String rotaCadastro({String? redirect}) => _rotaAuth('/cadastro', redirect);

Future<void> mostrarConviteLogin(
  BuildContext context, {
  String? redirect,
  String titulo = 'Entre para continuar',
  String mensagem =
      'Crie sua conta ou entre para comprar ingressos, favoritar eventos e acompanhar seus pedidos.',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final escuro = Theme.of(ctx).brightness == Brightness.dark;
      return Container(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        decoration: BoxDecoration(
          color: escuro ? AfestCores.cardDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: escuro
                      ? AfestCores.borderDark
                      : AfestCores.borderLight,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              const Icon(
                Icons.lock_open_rounded,
                size: 40,
                color: AfestCores.primary,
              ),
              const SizedBox(height: 10),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                mensagem,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: escuro
                      ? AfestCores.mutedDark
                      : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 20),
              BotaoGradiente(
                texto: 'Entrar',
                icone: Icons.login_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push(rotaLogin(redirect: redirect));
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push(rotaCadastro(redirect: redirect));
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Criar uma conta'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Agora não'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

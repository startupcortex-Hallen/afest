import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/notificacao_model.dart';
import 'package:afest/dados/repositorios/notificacao_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';

class NotificacoesScreen extends StatefulWidget {
  const NotificacoesScreen({super.key});

  @override
  State<NotificacoesScreen> createState() => _NotificacoesScreenState();
}

class _NotificacoesScreenState extends State<NotificacoesScreen> {
  final _repo = NotificacaoRepositorio();
  final List<NotificacaoModel> _notificacoes = [];
  String? _usuarioId;
  bool _carregando = true;
  String? _erro;
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _iniciar(String usuarioId) async {
    if (_usuarioId == usuarioId) return;
    _usuarioId = usuarioId;
    await _carregar();
    await _subscription?.cancel();
    final stream = _repo.streamDoUsuario(usuarioId);
    if (stream == null) return;
    _subscription = stream.listen(
      (rows) {
        if (!mounted) return;
        setState(() {
          _notificacoes
            ..clear()
            ..addAll(NotificacaoModel.fromMapList(rows));
          _carregando = false;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _erro = 'Tempo real indisponível: $error';
        });
      },
    );
  }

  Future<void> _carregar() async {
    final id = _usuarioId;
    if (id == null) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final lista = await _repo.listarPorUsuario(id);
      if (!mounted) return;
      setState(() {
        _notificacoes
          ..clear()
          ..addAll(lista);
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar as notificações. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _marcarLida(NotificacaoModel notificacao) async {
    if (notificacao.id == null || notificacao.lidaBool) return;
    final index = _notificacoes.indexOf(notificacao);
    if (index >= 0) {
      setState(() => _notificacoes[index] = notificacao.marcadaComoLida());
    }
    try {
      await _repo.marcarLida(notificacao.id!);
    } catch (_) {
      if (!mounted) return;
      setState(() => _notificacoes[index] = notificacao);
    }
  }

  Future<void> _marcarTodas() async {
    final id = _usuarioId;
    if (id == null) return;
    await _repo.marcarTodasLidas(id);
    if (!mounted) return;
    setState(() {
      for (var i = 0; i < _notificacoes.length; i++) {
        _notificacoes[i] = _notificacoes[i].marcadaComoLida();
      }
    });
  }

  IconData _icone(String tipo) {
    switch (tipo) {
      case 'evento':
        return Icons.event_rounded;
      case 'ingresso':
        return Icons.confirmation_number_rounded;
      case 'pagamento':
        return Icons.payments_rounded;
      case 'organizador':
        return Icons.storefront_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    final id = auth.usuarioAtual?.id;
    if (id != null && id != _usuarioId) {
      Future.microtask(() => _iniciar(id));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          if (_notificacoes.isNotEmpty)
            TextButton(
              onPressed: _marcarTodas,
              child: const Text('Marcar lidas'),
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
            : _erro != null && _notificacoes.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 54,
                        color: AfestCores.danger,
                      ),
                      const SizedBox(height: 12),
                      Text(_erro!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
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
                child: _notificacoes.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(30, 80, 30, 30),
                        children: [
                          const Icon(
                            Icons.notifications_none_rounded,
                            size: 70,
                            color: AfestCores.primary,
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Tudo em dia por aqui',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Compras, ingressos, eventos e avisos da moderação aparecem nesta tela.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                        itemCount: _notificacoes.length,
                        itemBuilder: (context, index) {
                          final item = _notificacoes[index];
                          final naoLida = !item.lidaBool;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: escuro
                                  ? AfestCores.cardDark
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: naoLida
                                    ? AfestCores.primary.withValues(alpha: 0.5)
                                    : (escuro
                                          ? AfestCores.borderDark
                                          : AfestCores.borderLight),
                              ),
                            ),
                            child: ListTile(
                              onTap: () => _marcarLida(item),
                              leading: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AfestCores.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _icone(item.tipo),
                                  color: AfestCores.primary,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                item.titulo,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: naoLida
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if ((item.mensagem ?? '').isNotEmpty)
                                    Text(
                                      item.mensagem!,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tempoRelativo(item.criadoEm),
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: escuro
                                          ? AfestCores.mutedDark
                                          : AfestCores.mutedLight,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: naoLida
                                  ? Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: AfestCores.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

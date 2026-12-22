import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/organizador_model.dart';
import 'package:afest/dados/repositorios/organizador_repositorio.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';

class OrganizadoresAdminScreen extends StatefulWidget {
  const OrganizadoresAdminScreen({super.key});

  @override
  State<OrganizadoresAdminScreen> createState() =>
      _OrganizadoresAdminScreenState();
}

class _OrganizadoresAdminScreenState extends State<OrganizadoresAdminScreen> {
  final _repo = OrganizadorRepositorio();
  final _usuarioRepo = UsuarioRepositorio();
  List<OrganizadorModel> _lista = [];
  bool _carregando = true;
  String? _erro;
  String? _processando;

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
      final lista = await _repo.listarAdmin();
      if (!mounted) return;
      setState(() {
        _lista = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar os organizadores. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _moderar(OrganizadorModel org, String status) async {
    setState(() => _processando = org.id);
    try {
      final rotulo = status == 'aprovado'
          ? 'aprovado'
          : status == 'suspenso'
          ? 'suspenso'
          : status == 'rejeitado'
          ? 'recusado'
          : 'atualizado';
      await _usuarioRepo.moderarOrganizador(
        org.id,
        status,
        motivo: status == 'rejeitado'
            ? 'Cadastro recusado pela administração do Afest.'
            : null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${org.nomeExibicao} $rotulo.')),
      );
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não foi possível moderar: $e')));
    } finally {
      if (mounted) setState(() => _processando = null);
    }
  }

  Color _corStatus(String status) {
    switch (status) {
      case 'aprovado':
        return AfestCores.success;
      case 'rejeitado':
      case 'recusado':
        return AfestCores.danger;
      case 'suspenso':
        return AfestCores.amber;
      default:
        return AfestCores.amber;
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Organizadores')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }

    final pendentes = _lista
        .where((o) => o.statusAprovacao == 'pendente')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organizadores'),
        actions: [
          IconButton(
            onPressed: _carregar,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: RefreshIndicator(
          onRefresh: _carregar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
            children: [
              Text(
                'Organizadores e donos de eventos',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: escuro ? Colors.white : AfestCores.textLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$pendentes solicitação(ões) aguardando aprovação. '
                'A aprovação libera a criação de eventos, mas a moderação de cada evento continua ativa. '
                'Perfis suspensos ficam impedidos de publicar.',
                style: TextStyle(
                  fontSize: 11,
                  color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 16),
              if (_carregando)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_erro != null)
                Text(_erro!, style: const TextStyle(color: AfestCores.danger))
              else if (_lista.isEmpty)
                const Text('Nenhum organizador cadastrado ainda.')
              else
                ..._lista.map((org) {
                  final cor = _corStatus(org.statusAprovacao);
                  final ocupado = _processando == org.id;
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
                                org.nomeExibicao,
                                style: const TextStyle(
                                  fontSize: 14,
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
                                color: cor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                org.statusAprovacao.toUpperCase(),
                                style: TextStyle(
                                  color: cor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          org.emailContato ?? org.nome,
                          style: TextStyle(
                            fontSize: 10,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                        if ((org.descricao ?? '').isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            org.descricao!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (org.statusAprovacao == 'aprovado')
                              TextButton(
                                onPressed: () =>
                                    context.push('/organizador/${org.id}'),
                                child: const Text('Ver página pública'),
                              ),
                            if (org.statusAprovacao == 'pendente') ...[
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _moderar(org, 'aprovado'),
                                child: const Text(
                                  'Aprovar',
                                  style: TextStyle(color: AfestCores.success),
                                ),
                              ),
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _moderar(org, 'rejeitado'),
                                child: const Text(
                                  'Recusar',
                                  style: TextStyle(color: AfestCores.danger),
                                ),
                              ),
                            ],
                            if (org.statusAprovacao == 'aprovado')
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _moderar(org, 'suspenso'),
                                child: const Text(
                                  'Suspender',
                                  style: TextStyle(color: AfestCores.amber),
                                ),
                              ),
                            if (org.statusAprovacao == 'suspenso') ...[
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _moderar(org, 'aprovado'),
                                child: const Text(
                                  'Reativar',
                                  style: TextStyle(color: AfestCores.success),
                                ),
                              ),
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _moderar(org, 'rejeitado'),
                                child: const Text(
                                  'Recusar',
                                  style: TextStyle(color: AfestCores.danger),
                                ),
                              ),
                            ],
                            if (org.statusAprovacao == 'rejeitado')
                              TextButton(
                                onPressed: ocupado
                                    ? null
                                    : () => _moderar(org, 'aprovado'),
                                child: const Text(
                                  'Aprovar',
                                  style: TextStyle(color: AfestCores.success),
                                ),
                              ),
                          ],
                        ),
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

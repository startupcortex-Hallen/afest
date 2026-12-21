import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/evento_model.dart';
import 'package:afest/dados/modelos/moderador_cidade_model.dart';
import 'package:afest/dados/repositorios/evento_repositorio.dart';
import 'package:afest/dados/repositorios/moderador_cidade_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';

class ModeracaoCidadeScreen extends StatefulWidget {
  const ModeracaoCidadeScreen({super.key});

  @override
  State<ModeracaoCidadeScreen> createState() => _ModeracaoCidadeScreenState();
}

class _ModeracaoCidadeScreenState extends State<ModeracaoCidadeScreen> {
  final _moderadorRepo = ModeradorCidadeRepositorio();
  final _eventoRepo = EventoRepositorio();

  List<ModeradorCidadeModel> _cidades = [];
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
      final cidades = await _moderadorRepo.listarMinhas();
      final eventos = <EventoModel>[];
      final vistos = <String>{};
      for (final cidade in cidades) {
        final daCidade = await _eventoRepo.listarPorCidade(cidade.cidade);
        for (final evento in daCidade) {
          final id = evento.id ?? '';
          if (id.isNotEmpty && vistos.add(id)) eventos.add(evento);
        }
      }
      eventos.sort((a, b) {
        final dataA = a.dataInicio ?? DateTime(2100);
        final dataB = b.dataInicio ?? DateTime(2100);
        return dataA.compareTo(dataB);
      });
      if (!mounted) return;
      setState(() {
        _cidades = cidades;
        _eventos = eventos;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      final tecnico = e.toString();
      setState(() {
        _erro =
            tecnico.contains('PGRST205') || tecnico.contains('does not exist')
            ? 'A migration de moderação ainda não foi aplicada no Supabase.'
            : 'Não foi possível carregar a moderação. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _moderar(EventoModel evento, bool aprovar) async {
    if (evento.id == null) return;
    try {
      final resultado = await _moderadorRepo.moderar(
        evento.id!,
        aprovar: aprovar,
        motivo: aprovar ? null : 'Recusado pela moderação da cidade',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Evento ${resultado['status'] ?? (aprovar ? 'publicado' : 'recusado')}.',
          ),
        ),
      );
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não foi possível moderar: $e')));
    }
  }

  Color _corStatus(String status) {
    switch (status) {
      case 'publicado':
        return AfestCores.success;
      case 'pendente':
        return AfestCores.amber;
      case 'rascunho':
        return AfestCores.accent;
      case 'recusado':
      case 'cancelado':
        return AfestCores.danger;
      default:
        return AfestCores.mutedDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isModerador && !auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Moderação de cidade')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text('Acesso restrito a moderadores de cidade.'),
          ),
        ),
      );
    }

    final cidadesTexto = _cidades.map((c) => c.cidade).toSet().join(' • ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Moderação de cidade'),
        actions: [
          IconButton(
            onPressed: () => context.push('/scanner'),
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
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
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
            children: [
              Text(
                cidadesTexto.isEmpty
                    ? 'Moderação local'
                    : 'Moderando: $cidadesTexto',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: escuro ? Colors.white : AfestCores.textLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Você pode aprovar ou recusar eventos da sua cidade e validar ingressos no portão.',
                style: TextStyle(
                  fontSize: 11,
                  color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 16),
              if (_erro != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AfestCores.danger.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _erro!,
                    style: const TextStyle(
                      color: AfestCores.danger,
                      fontSize: 11,
                    ),
                  ),
                ),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_cidades.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: escuro ? AfestCores.cardDark : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: escuro
                          ? AfestCores.borderDark
                          : AfestCores.borderLight,
                    ),
                  ),
                  child: const Text(
                    'Nenhuma cidade foi atribuída a você. Peça ao administrador para vincular seu e-mail a Barreiras ou Luís Eduardo Magalhães.',
                    style: TextStyle(fontSize: 12),
                  ),
                )
              else if (_eventos.isEmpty)
                Text(
                  'Nenhum evento cadastrado nas suas cidades.',
                  style: TextStyle(
                    fontSize: 12,
                    color: escuro
                        ? AfestCores.mutedDark
                        : AfestCores.mutedLight,
                  ),
                )
              else
                ..._eventos.map((evento) {
                  final status = evento.status;
                  final podeModerar =
                      status == 'rascunho' || status == 'pendente';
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
                                evento.titulo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                                color: _corStatus(
                                  status,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  color: _corStatus(status),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatarDataHora(evento.dataInicioIso)} • ${evento.cidade ?? ''}',
                          style: TextStyle(
                            fontSize: 11,
                            color: escuro
                                ? AfestCores.mutedDark
                                : AfestCores.mutedLight,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () =>
                                  context.push('/evento/${evento.id}'),
                              child: const Text('Abrir'),
                            ),
                            if (podeModerar) ...[
                              TextButton(
                                onPressed: () => _moderar(evento, true),
                                child: const Text(
                                  'Aprovar',
                                  style: TextStyle(color: AfestCores.success),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _moderar(evento, false),
                                child: const Text(
                                  'Recusar',
                                  style: TextStyle(color: AfestCores.danger),
                                ),
                              ),
                            ],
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/auditoria_log_model.dart';
import 'package:afest/dados/modelos/usuario_model.dart';
import 'package:afest/dados/repositorios/auditoria_repositorio.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/admin_ui.dart';

class AdminAuditoriaScreen extends StatefulWidget {
  const AdminAuditoriaScreen({super.key});

  @override
  State<AdminAuditoriaScreen> createState() => _AdminAuditoriaScreenState();
}

class _AdminAuditoriaScreenState extends State<AdminAuditoriaScreen> {
  final _auditoriaRepo = AuditoriaRepositorio();
  final _usuarioRepo = UsuarioRepositorio();
  List<AuditoriaLogModel> _logs = [];
  Map<String, UsuarioModel> _usuarios = {};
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
      final resultados = await Future.wait([
        _auditoriaRepo.listarUltimos(limite: 150),
        _usuarioRepo.listarTodos(),
      ]);
      if (!mounted) return;
      final usuarios = resultados[1] as List<UsuarioModel>;
      setState(() {
        _logs = resultados[0] as List<AuditoriaLogModel>;
        _usuarios = {
          for (final u in usuarios)
            if (u.id != null) u.id!: u,
        };
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar a auditoria. $e';
        _carregando = false;
      });
    }
  }

  String _tituloAcao(String acao) {
    final mapa = {
      'tipo_usuario_alterado': 'Tipo de conta alterado',
      'usuario_status_alterado': 'Status de conta alterado',
      'funcao_usuario_definida': 'Função atribuída',
      'funcao_usuario_removida': 'Função removida',
      'profissional_moderado': 'Profissional moderado',
      'profissional_atualizado': 'Profissional atualizado',
      'profissional_excluido': 'Profissional excluído',
      'servico_moderado': 'Serviço moderado',
      'servico_excluido': 'Serviço excluído',
      'categoria_profissional_criada': 'Categoria criada',
      'categoria_profissional_atualizada': 'Categoria atualizada',
      'categoria_profissional_excluida': 'Categoria excluída',
      'cidade_criada': 'Cidade criada',
      'cidade_atualizada': 'Cidade atualizada',
      'cidade_excluida': 'Cidade excluída',
      'lojista_salvo': 'Lojista salvo',
      'lojista_moderado': 'Lojista moderado',
      'organizador_moderado': 'Organizador moderado',
      'evento_moderado': 'Evento moderado',
      'evento_moderado_cidade': 'Evento moderado (cidade)',
      'evento_cancelado': 'Evento cancelado',
      'evento_publicado': 'Evento publicado',
      'admin_bootstrap': 'Admin inicial',
    };
    return mapa[acao] ?? acao;
  }

  String _detalhes(Map<String, dynamic>? info) {
    if (info == null || info.isEmpty) return '';
    final partes = <String>[];
    info.forEach((chave, valor) {
      if (valor == null) return;
      final texto = valor is Map || valor is List ? valor.toString() : '$valor';
      if (texto.trim().isEmpty) return;
      partes.add('$chave: $texto');
    });
    return partes.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Auditoria')),
        body: const Center(child: Text('Acesso restrito ao administrador.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Auditoria administrativa'),
        actions: [
          IconButton(
            onPressed: _carregar,
            tooltip: 'Atualizar',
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
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
            children: [
              Text(
                'Registro das ações administrativas com administrador, ação e data.',
                style: TextStyle(
                  fontSize: 11,
                  color: escuro
                      ? AfestCores.mutedDark
                      : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 12),
              if (_erro != null) AdminErroBox(mensagem: _erro!, onTentar: _carregar),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_logs.isEmpty)
                const AdminVazio(
                  icone: Icons.receipt_long_outlined,
                  titulo: 'Nenhuma ação registrada',
                  subtitulo: 'As ações administrativas aparecem aqui automaticamente.',
                )
              else
                ..._logs.map((log) {
                  final usuario = log.usuarioId != null
                      ? _usuarios[log.usuarioId]
                      : null;
                  final responsavel = usuario != null
                      ? '${usuario.nome} (${usuario.email})'
                      : (log.usuarioId ?? 'Sistema');
                  final detalhes = _detalhes(log.informacoes);
                  return AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _tituloAcao(log.acao),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              formatarDataHora(log.criadoEm),
                              style: TextStyle(
                                fontSize: 10,
                                color: escuro
                                    ? AfestCores.mutedDark
                                    : AfestCores.mutedLight,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Administrador: $responsavel',
                          style: const TextStyle(fontSize: 11),
                        ),
                        if ((log.tabela ?? '').isNotEmpty)
                          Text(
                            'Tabela: ${log.tabela}${(log.registroId ?? '').isNotEmpty ? ' • Registro: ${log.registroId}' : ''}',
                            style: TextStyle(
                              fontSize: 10,
                              color: escuro
                                  ? AfestCores.mutedDark
                                  : AfestCores.mutedLight,
                            ),
                          ),
                        if (detalhes.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            detalhes,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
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

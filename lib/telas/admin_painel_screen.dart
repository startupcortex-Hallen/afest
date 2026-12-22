import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/lojista_repositorio.dart';
import 'package:afest/dados/repositorios/organizador_repositorio.dart';
import 'package:afest/dados/repositorios/profissional_repositorio.dart';
import 'package:afest/dados/repositorios/servico_repositorio.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';

class AdminPainelScreen extends StatefulWidget {
  const AdminPainelScreen({super.key});

  @override
  State<AdminPainelScreen> createState() => _AdminPainelScreenState();
}

class _AdminPainelScreenState extends State<AdminPainelScreen> {
  final _usuarioRepo = UsuarioRepositorio();
  final _profissionalRepo = ProfissionalRepositorio();
  final _servicoRepo = ServicoRepositorio();
  final _cidadeRepo = CidadeRepositorio();
  final _lojistaRepo = LojistaRepositorio();
  final _organizadorRepo = OrganizadorRepositorio();

  bool _carregando = true;
  String? _erro;
  int _usuarios = 0;
  int _profissionaisPendentes = 0;
  int _servicosPendentes = 0;
  int _cidadesAtivas = 0;
  int _lojistasPendentes = 0;
  int _organizadoresPendentes = 0;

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
        _usuarioRepo.listarTodos(),
        _profissionalRepo.listarAdmin(),
        _servicoRepo.listarAdmin(),
        _cidadeRepo.listarTodas(),
        _lojistaRepo.listarAdmin(),
        _organizadorRepo.listarAdmin(),
      ]);
      if (!mounted) return;
      final usuarios = resultados[0] as List;
      final profissionais = resultados[1] as List;
      final servicos = resultados[2] as List;
      final cidades = resultados[3] as List;
      final lojistas = resultados[4] as List;
      final organizadores = resultados[5] as List;
      setState(() {
        _usuarios = usuarios.length;
        _profissionaisPendentes = profissionais
            .where((p) => p.statusAprovacao == 'pendente')
            .length;
        _servicosPendentes = servicos
            .where((s) => (s.statusAprovacao ?? 'pendente') == 'pendente')
            .length;
        _cidadesAtivas = cidades.where((c) => c.ativo == 1).length;
        _lojistasPendentes = lojistas
            .where((l) => l.statusAprovacao == 'pendente')
            .length;
        _organizadoresPendentes = organizadores
            .where((o) => o.statusAprovacao == 'pendente')
            .length;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o resumo administrativo. $e';
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Painel administrativo')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text('Acesso restrito ao administrador.'),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel administrativo'),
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
                'Visão geral',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: escuro ? Colors.white : AfestCores.textLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Controle centralizado de contas, serviços, categorias, cidades e auditoria.',
                style: TextStyle(
                  fontSize: 11,
                  color: escuro
                      ? AfestCores.mutedDark
                      : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 14),
              if (_erro != null) _AvisoErro(mensagem: _erro!),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _Metrica(
                      rotulo: 'Usuários',
                      valor: '$_usuarios',
                      icone: Icons.people_alt_rounded,
                    ),
                    _Metrica(
                      rotulo: 'Profissionais pendentes',
                      valor: '$_profissionaisPendentes',
                      icone: Icons.handyman_rounded,
                    ),
                    _Metrica(
                      rotulo: 'Serviços pendentes',
                      valor: '$_servicosPendentes',
                      icone: Icons.room_service_rounded,
                    ),
                    _Metrica(
                      rotulo: 'Cidades ativas',
                      valor: '$_cidadesAtivas',
                      icone: Icons.location_city_rounded,
                    ),
                    _Metrica(
                      rotulo: 'Lojistas pendentes',
                      valor: '$_lojistasPendentes',
                      icone: Icons.storefront_rounded,
                    ),
                    _Metrica(
                      rotulo: 'Organizadores pendentes',
                      valor: '$_organizadoresPendentes',
                      icone: Icons.event_available_rounded,
                    ),
                  ],
                ),
              const SizedBox(height: 20),
              Text(
                'Gerenciamento',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: escuro ? Colors.white : AfestCores.textLight,
                ),
              ),
              const SizedBox(height: 8),
              _LinkAdmin(
                icone: Icons.people_alt_outlined,
                titulo: 'Usuários e contas',
                subtitulo: 'Consultar perfis, atribuir funções, suspender, banir e reativar',
                onTap: () => context.push('/admin-usuarios'),
              ),
              _LinkAdmin(
                icone: Icons.handyman_outlined,
                titulo: 'Profissionais e serviços',
                subtitulo: 'Aprovar, suspender, editar e excluir perfis e serviços',
                onTap: () => context.push('/admin-profissionais'),
              ),
              _LinkAdmin(
                icone: Icons.category_outlined,
                titulo: 'Categorias profissionais',
                subtitulo: 'Criar, editar e excluir profissões do catálogo',
                onTap: () => context.push('/admin-categorias-profissionais'),
              ),
              _LinkAdmin(
                icone: Icons.location_city_outlined,
                titulo: 'Cidades',
                subtitulo: 'Cadastrar, publicar, editar e excluir cidades',
                onTap: () => context.push('/admin-cidades'),
              ),
              _LinkAdmin(
                icone: Icons.explore_rounded,
                titulo: 'Barreiras 360°',
                subtitulo: 'Estabelecimentos, horários, eventos verificados e presenças',
                onTap: () => context.push('/admin-barreiras360'),
              ),
              _LinkAdmin(
                icone: Icons.storefront_outlined,
                titulo: 'Lojistas',
                subtitulo: 'Atribuir lojistas, editar cadastros e moderar situação',
                onTap: () => context.push('/admin-lojistas'),
              ),
              _LinkAdmin(
                icone: Icons.event_outlined,
                titulo: 'Organizadores',
                subtitulo: 'Aprovar, recusar, suspender e reativar produtores',
                onTap: () => context.push('/organizadores'),
              ),
              _LinkAdmin(
                icone: Icons.verified_user_outlined,
                titulo: 'Moderadores de cidade',
                subtitulo: 'Vincular contas às cidades publicadas',
                onTap: () => context.push('/moderadores'),
              ),
              _LinkAdmin(
                icone: Icons.receipt_long_outlined,
                titulo: 'Auditoria',
                subtitulo: 'Histórico de ações administrativas com administrador e data',
                onTap: () => context.push('/admin-auditoria'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  final String rotulo;
  final String valor;
  final IconData icone;

  const _Metrica({
    required this.rotulo,
    required this.valor,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: AfestCores.primary),
          const SizedBox(height: 8),
          Text(
            valor,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            rotulo,
            style: TextStyle(
              fontSize: 10,
              color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkAdmin extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;

  const _LinkAdmin({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: escuro ? AfestCores.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: escuro ? AfestCores.borderDark : AfestCores.borderLight,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AfestCores.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icone, color: AfestCores.primary, size: 20),
        ),
        title: Text(
          titulo,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitulo, style: const TextStyle(fontSize: 10)),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      ),
    );
  }
}

class _AvisoErro extends StatelessWidget {
  final String mensagem;

  const _AvisoErro({required this.mensagem});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AfestCores.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        mensagem,
        style: const TextStyle(color: AfestCores.danger, fontSize: 11),
      ),
    );
  }
}

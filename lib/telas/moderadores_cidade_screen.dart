import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/cidade_model.dart';
import 'package:afest/dados/modelos/moderador_cidade_model.dart';
import 'package:afest/dados/repositorios/cidade_repositorio.dart';
import 'package:afest/dados/repositorios/moderador_cidade_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class ModeradoresCidadeScreen extends StatefulWidget {
  const ModeradoresCidadeScreen({super.key});

  @override
  State<ModeradoresCidadeScreen> createState() =>
      _ModeradoresCidadeScreenState();
}

class _ModeradoresCidadeScreenState extends State<ModeradoresCidadeScreen> {
  final _repo = ModeradorCidadeRepositorio();
  final _cidadeRepo = CidadeRepositorio();
  final _email = TextEditingController();
  String _cidade = '';
  List<CidadeModel> _cidades = [];
  List<ModeradorCidadeModel> _moderadores = [];
  bool _carregando = true;
  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
    _carregarCidades();
  }

  Future<void> _carregarCidades() async {
    try {
      final cidades = await _cidadeRepo.listarAtivas();
      if (!mounted) return;
      setState(() {
        _cidades = cidades;
        if (_cidade.isEmpty && cidades.isNotEmpty) {
          _cidade = cidades.first.nome;
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final lista = await _repo.listarTodas();
      if (!mounted) return;
      setState(() {
        _moderadores = lista;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      final tecnico = e.toString();
      setState(() {
        _erro =
            tecnico.contains('PGRST205') ||
                tecnico.contains('schema cache') ||
                tecnico.contains('does not exist')
            ? 'A migration de moderadores ainda não foi aplicada no Supabase. '
                  'Execute supabase/migrations/20261203000100_cidades_moderadores.sql no SQL Editor.'
            : 'Não foi possível carregar os moderadores. $e';
        _carregando = false;
      });
    }
  }

  Future<void> _adicionar() async {
    if (validarEmail(_email.text) != null) {
      setState(() => _erro = 'Informe um e-mail válido.');
      return;
    }
    if (_cidade.isEmpty) {
      setState(() => _erro = 'Selecione uma cidade.');
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await _repo.atribuir(email: _email.text, cidade: _cidade);
      if (!mounted) return;
      _email.clear();
      await _carregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Moderador vinculado a $_cidade. '
            'A pessoa verá o Painel de moderação ao atualizar o perfil.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = e.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _remover(ModeradorCidadeModel moderador) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover moderador?'),
        content: Text(
          '${moderador.nome ?? moderador.email ?? 'Usuário'} perderá o acesso à moderação de ${moderador.cidade}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Remover',
              style: TextStyle(color: AfestCores.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    try {
      await _repo.remover(moderador.id);
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível remover: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Moderadores de cidade')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text('Acesso restrito ao administrador.'),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Moderadores de cidade')),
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
                'Moderadores locais',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: escuro ? Colors.white : AfestCores.textLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'O moderador aprova, recusa eventos e valida ingressos da cidade atribuída. '
                'A autorização é aplicada pelo banco (RLS), não apenas pela tela.',
                style: TextStyle(
                  fontSize: 11,
                  color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 16),
              Container(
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
                  children: [
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'E-mail da conta do moderador',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey(_cidade),
                      initialValue: _cidade.isEmpty ? null : _cidade,
                      decoration: const InputDecoration(
                        labelText: 'Cidade',
                        prefixIcon: Icon(Icons.location_city_rounded),
                      ),
                      items: _cidades
                          .map(
                            (cidade) => DropdownMenuItem(
                              value: cidade.nome,
                              child: Text('${cidade.nome} (${cidade.uf})'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _cidade = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    BotaoGradiente(
                      texto: 'Vincular moderador',
                      icone: Icons.admin_panel_settings_rounded,
                      carregando: _enviando,
                      altura: 46,
                      onPressed: _adicionar,
                    ),
                  ],
                ),
              ),
              if (_erro != null) ...[
                const SizedBox(height: 14),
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
              ],
              const SizedBox(height: 20),
              Text(
                'Equipe de moderação',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: escuro ? Colors.white : AfestCores.textLight,
                ),
              ),
              const SizedBox(height: 8),
              if (_carregando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_moderadores.isEmpty)
                Text(
                  'Nenhum moderador cadastrado ainda.',
                  style: TextStyle(
                    fontSize: 12,
                    color: escuro
                        ? AfestCores.mutedDark
                        : AfestCores.mutedLight,
                  ),
                )
              else
                ..._moderadores.map(
                  (moderador) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: escuro ? AfestCores.cardDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: escuro
                            ? AfestCores.borderDark
                            : AfestCores.borderLight,
                      ),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.verified_user_outlined,
                        color: AfestCores.primary,
                      ),
                      title: Text(
                        moderador.nome ?? moderador.email ?? 'Usuário',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${moderador.email ?? ''} • ${moderador.cidade}',
                        style: const TextStyle(fontSize: 10),
                      ),
                      trailing: IconButton(
                        onPressed: () => _remover(moderador),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AfestCores.danger,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

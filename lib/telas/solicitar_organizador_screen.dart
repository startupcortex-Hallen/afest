import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/organizador_model.dart';
import 'package:afest/dados/repositorios/organizador_repositorio.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class SolicitarOrganizadorScreen extends StatefulWidget {
  const SolicitarOrganizadorScreen({super.key});

  @override
  State<SolicitarOrganizadorScreen> createState() =>
      _SolicitarOrganizadorScreenState();
}

class _SolicitarOrganizadorScreenState
    extends State<SolicitarOrganizadorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _empresa = TextEditingController();
  final _documento = TextEditingController();
  final _descricao = TextEditingController();
  final _whatsapp = TextEditingController();
  final _instagram = TextEditingController();
  final _repo = OrganizadorRepositorio();
  OrganizadorModel? _atual;
  bool _carregando = true;
  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _empresa.dispose();
    _documento.dispose();
    _descricao.dispose();
    _whatsapp.dispose();
    _instagram.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final uid = context.read<AuthProvedor>().usuarioAtual?.id;
    if (uid == null) return;
    try {
      final atual = await _repo.buscarMeu(uid);
      if (!mounted) return;
      setState(() {
        _atual = atual;
        if (atual != null) {
          _empresa.text = atual.nomeEmpresa ?? '';
          _descricao.text = atual.descricao ?? '';
          _whatsapp.text = atual.whatsapp ?? '';
          _instagram.text = atual.instagram ?? '';
        }
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível consultar seu cadastro. $e';
      });
    }
  }

  Future<void> _enviar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await _repo.solicitar(
        nomeEmpresa: _empresa.text,
        documento: _documento.text,
        descricao: _descricao.text,
        whatsapp: _whatsapp.text,
        instagram: _instagram.text,
      );
      if (!mounted) return;
      await context.read<AuthProvedor>().recarregarPerfil();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Solicitação enviada'),
          content: const Text(
            'Seu pedido de organizador está em análise. '
            'Você receberá uma notificação quando for aprovado.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendi'),
            ),
          ],
        ),
      );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = e.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Quero organizar eventos')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : _atual != null && _atual!.statusAprovacao == 'aprovado'
            ? _StatusCard(
                titulo: 'Você já é um organizador aprovado',
                texto:
                    'Acesse o Painel do organizador no seu perfil para criar e gerenciar eventos.',
                botao: 'Ir para o painel',
                onTap: () => context.push('/admin'),
              )
            : _atual != null && _atual!.statusAprovacao == 'pendente'
            ? _StatusCard(
                titulo: 'Cadastro em análise',
                texto:
                    'Sua solicitação foi enviada. Aguarde a aprovação do administrador para publicar eventos.',
                botao: 'Voltar ao perfil',
                onTap: () => context.pop(),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
                  children: [
                    Text(
                      'Apresente sua produtora',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'O administrador do Afest revisa os cadastros antes da publicação de eventos.',
                      style: TextStyle(
                        fontSize: 11,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _empresa,
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'Informe o nome da produtora'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Nome da produtora/empresa',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _documento,
                      decoration: const InputDecoration(
                        labelText: 'CPF/CNPJ (opcional)',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descricao,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Descrição da produtora',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _whatsapp,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'WhatsApp com DDD',
                        prefixIcon: Icon(Icons.chat_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _instagram,
                      decoration: const InputDecoration(
                        labelText: 'Instagram (@perfil)',
                        prefixIcon: Icon(Icons.camera_alt_outlined),
                      ),
                    ),
                    if (_erro != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _erro!,
                        style: const TextStyle(
                          color: AfestCores.danger,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    BotaoGradiente(
                      texto: 'Enviar para aprovação',
                      icone: Icons.send_rounded,
                      carregando: _enviando,
                      onPressed: _enviar,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Ao enviar, você concorda com os Termos de Uso e a Política de Privacidade do Afest 1.0.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String titulo;
  final String texto;
  final String botao;
  final VoidCallback onTap;

  const _StatusCard({
    required this.titulo,
    required this.texto,
    required this.botao,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              size: 64,
              color: AfestCores.primary,
            ),
            const SizedBox(height: 14),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onTap, child: Text(botao)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/dados/modelos/organizador_model.dart';
import 'package:afest/dados/repositorios/organizador_repositorio.dart';
import 'package:afest/dados/servicos/storage_servico.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/avatar_usuario.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class EditarOrganizadorScreen extends StatefulWidget {
  const EditarOrganizadorScreen({super.key});

  @override
  State<EditarOrganizadorScreen> createState() =>
      _EditarOrganizadorScreenState();
}

class _EditarOrganizadorScreenState extends State<EditarOrganizadorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _empresa = TextEditingController();
  final _descricao = TextEditingController();
  final _whatsapp = TextEditingController();
  final _instagram = TextEditingController();
  final _site = TextEditingController();
  final _repo = OrganizadorRepositorio();
  final _storage = StorageService();
  OrganizadorModel? _organizador;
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
    _descricao.dispose();
    _whatsapp.dispose();
    _instagram.dispose();
    _site.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final uid = context.read<AuthProvedor>().usuarioAtual?.id;
    if (uid == null) return;
    try {
      final org = await _repo.buscarMeu(uid);
      if (!mounted) return;
      if (org != null) {
        _empresa.text = org.nomeEmpresa ?? '';
        _descricao.text = org.descricao ?? '';
        _whatsapp.text = org.whatsapp ?? '';
        _instagram.text = org.instagram ?? '';
        _site.text = org.site ?? '';
      }
      setState(() {
        _organizador = org;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível carregar o perfil. $e';
      });
    }
  }

  Future<void> _escolherLogo() async {
    final picker = ImagePicker();
    final arquivo = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 900,
    );
    if (arquivo == null || !mounted) return;
    setState(() => _enviando = true);
    try {
      final url = await _storage.enviarAvatar(arquivo);
      if (!mounted) return;
      setState(() {
        _organizador = OrganizadorModel(
          id: _organizador!.id,
          nome: _organizador!.nome,
          nomeEmpresa: _organizador!.nomeEmpresa,
          descricao: _organizador!.descricao,
          logoUrl: url,
          instagram: _organizador!.instagram,
          whatsapp: _organizador!.whatsapp,
          site: _organizador!.site,
          emailContato: _organizador!.emailContato,
          telefoneContato: _organizador!.telefoneContato,
          statusAprovacao: _organizador!.statusAprovacao,
        );
        _enviando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível enviar o logotipo. $e';
      });
    }
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final uid = context.read<AuthProvedor>().usuarioAtual?.id;
    if (uid == null) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await _repo.atualizarPerfil(
        profileId: uid,
        nomeEmpresa: _empresa.text,
        descricao: _descricao.text,
        whatsapp: _whatsapp.text,
        instagram: _instagram.text,
        site: _site.text,
        logoUrl: _organizador?.logoUrl,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil da produtora atualizado.')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível salvar. $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final uid = context.watch<AuthProvedor>().usuarioAtual?.id;
    final org = _organizador;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil da produtora'),
        actions: [
          if (uid != null && org?.statusAprovacao == 'aprovado')
            IconButton(
              onPressed: () => context.push('/organizador/$uid'),
              tooltip: 'Ver página pública',
              icon: const Icon(Icons.public_rounded),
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
            : org == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Solicite seu cadastro de organizador para editar o perfil público.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => context.push('/solicitar-organizador'),
                        child: const Text('Quero organizar eventos'),
                      ),
                    ],
                  ),
                ),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          AvatarUsuario(
                            nome: org.nomeExibicao,
                            url: org.logoUrl ?? org.avatarUrl,
                            raio: 48,
                            borda: true,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: GestureDetector(
                              onTap: _enviando ? null : _escolherLogo,
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: const BoxDecoration(
                                  gradient: AfestGradientes.primario,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.upload_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Logotipo da produtora',
                        style: TextStyle(
                          fontSize: 10,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _empresa,
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'Informe o nome da produtora'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Nome da produtora',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descricao,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _whatsapp,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'WhatsApp',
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
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _site,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Site (https://...)',
                        prefixIcon: Icon(Icons.language_rounded),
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
                    const SizedBox(height: 22),
                    BotaoGradiente(
                      texto: 'Salvar perfil público',
                      icone: Icons.save_rounded,
                      carregando: _enviando,
                      onPressed: _salvar,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

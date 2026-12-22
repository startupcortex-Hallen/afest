import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/avatar_usuario.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class EditarPerfilScreen extends StatefulWidget {
  const EditarPerfilScreen({super.key});

  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();
  bool _carregado = false;
  bool _enviando = false;
  bool _mostrarPresenca = false;
  String? _erro;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_carregado) return;
    final usuario = context.read<AuthProvedor>().usuarioAtual;
    _nome.text = usuario?.nome ?? '';
    _telefone.text = usuario?.telefone ?? '';
    _mostrarPresenca = usuario?.mostrarPresencaPublica ?? false;
    _carregado = true;
  }

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  Future<void> _escolherFoto() async {
    final picker = ImagePicker();
    final arquivo = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1200,
    );
    if (arquivo == null || !mounted) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final erro = await context.read<AuthProvedor>().atualizarAvatar(arquivo);
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _erro = erro;
    });
    if (erro == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Foto atualizada.')));
    }
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvedor>();
    final usuario = auth.usuarioAtual;
    if (usuario == null) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final erro = await auth.atualizarPerfil(
      usuario.copyWith(
        nome: _nome.text.trim(),
        telefone: _telefone.text.trim(),
        mostrarPresencaPublica: _mostrarPresenca,
      ),
    );
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _erro = erro;
    });
    if (erro == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Perfil atualizado.')));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    final usuario = auth.usuarioAtual;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 40),
            children: [
              Center(
                child: Stack(
                  children: [
                    AvatarUsuario(
                      nome: usuario?.nome ?? 'Afest',
                      url: usuario?.avatarUrl,
                      raio: 52,
                      borda: true,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: GestureDetector(
                        onTap: _enviando ? null : _escolherFoto,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            gradient: AfestGradientes.primario,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Toque na câmera para trocar a foto',
                  style: TextStyle(
                    fontSize: 11,
                    color: escuro
                        ? AfestCores.mutedDark
                        : AfestCores.mutedLight,
                  ),
                ),
              ),
              const SizedBox(height: 26),
              TextFormField(
                controller: _nome,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Informe seu nome completo'
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Nome completo',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _telefone,
                keyboardType: TextInputType.phone,
                validator: validarTelefone,
                decoration: const InputDecoration(
                  labelText: 'Telefone com DDD',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: usuario?.email ?? '',
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'E-mail (não editável)',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tipo de conta: ${usuario?.cargo ?? 'usuario'}. A alteração de papel é feita apenas pela administração.',
                style: TextStyle(
                  fontSize: 10,
                  color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _mostrarPresenca,
                onChanged: (v) => setState(() => _mostrarPresenca = v),
                title: const Text(
                  'Aparecer na lista pública de participantes',
                  style: TextStyle(fontSize: 13),
                ),
                subtitle: const Text(
                  'Usado na confirmação de presença dos eventos do Barreiras 360°. Desativado por padrão.',
                  style: TextStyle(fontSize: 10),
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
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 26),
              BotaoGradiente(
                texto: 'Salvar alterações',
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

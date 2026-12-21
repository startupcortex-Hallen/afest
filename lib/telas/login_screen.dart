import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/preferencias.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _ocultar = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _email.text = AppPreferencias.ultimoEmail ?? '';
  }

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvedor>();
    final erro = await auth.login(_email.text, _senha.text);
    if (!mounted) return;
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    setState(() => _erro = null);
  }

  Future<void> _recuperarSenha() async {
    final controller = TextEditingController(text: _email.text.trim());
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Recuperar senha'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'E-mail da conta',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Enviar link'),
          ),
        ],
      ),
    );
    if (email == null || email.isEmpty || !mounted) return;
    final erro = await context.read<AuthProvedor>().recuperarSenha(email);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(erro ?? 'Link de recuperação enviado para $email.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvedor>();
    final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () =>
                                voltarAfest(context, fallback: '/'),
                            tooltip: 'Voltar',
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: auth.carregando
                                ? null
                                : () => context.go('/'),
                            child: const Text('Explorar sem conta'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            gradient: AfestGradientes.primario,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: AfestCores.primary.withValues(
                                  alpha: 0.45,
                                ),
                                blurRadius: 26,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.celebration_rounded,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      ShaderMask(
                        shaderCallback: (rect) =>
                            AfestGradientes.primario.createShader(rect),
                        child: Text(
                          Constantes.appName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sua festa, sua vibe. Ingressos na palma da mão.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      const SizedBox(height: 34),
                      Text(
                        'Bem-vindo de volta!',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: escuro ? Colors.white : AfestCores.textLight,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Entre para descobrir os próximos eventos.',
                        style: TextStyle(
                          fontSize: 13,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: validarEmail,
                        decoration: const InputDecoration(
                          hintText: 'E-mail',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _senha,
                        obscureText: _ocultar,
                        textInputAction: TextInputAction.done,
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Informe sua senha'
                            : null,
                        onFieldSubmitted: (_) => _entrar(),
                        decoration: InputDecoration(
                          hintText: 'Senha',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _ocultar = !_ocultar),
                            icon: Icon(
                              _ocultar
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: auth.carregando ? null : _recuperarSenha,
                          child: const Text('Esqueci minha senha'),
                        ),
                      ),
                      if (_erro != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AfestCores.danger.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AfestCores.danger,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _erro!,
                                  style: const TextStyle(
                                    color: AfestCores.danger,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      BotaoGradiente(
                        texto: 'Entrar',
                        icone: Icons.login_rounded,
                        carregando: auth.carregando,
                        onPressed: _entrar,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: auth.carregando
                            ? null
                            : () => context.push(
                                rotaCadastro(redirect: redirect),
                              ),
                        child: const Text('Criar uma conta'),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        'Ao continuar, você concorda com os Termos de Uso e a Política de Privacidade do Afest.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: () => context.push('/termos'),
                            child: const Text(
                              'Termos',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                          const Text('•'),
                          TextButton(
                            onPressed: () => context.push('/privacidade'),
                            child: const Text(
                              'Privacidade',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

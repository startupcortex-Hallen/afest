import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/navegacao.dart';
import 'package:afest/core/tema.dart';
import 'package:afest/provedores/auth_provedor.dart';
import 'package:afest/widgets/botao_gradiente.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _telefone = TextEditingController();
  final _empresa = TextEditingController();
  final _senha = TextEditingController();
  final _confirmar = TextEditingController();
  bool _ocultar = true;
  bool _queroOrganizar = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _telefone.dispose();
    _empresa.dispose();
    _senha.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvedor>();
    final erro = await auth.registrar(
      nome: _nome.text,
      email: _email.text,
      telefone: _telefone.text,
      senha: _senha.text,
      tipoUsuario: _queroOrganizar ? 'organizador' : 'usuario',
      nomeEmpresa: _queroOrganizar ? _empresa.text : null,
    );
    if (!mounted) return;
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    if (auth.emailPendenteConfirmacao) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirme seu e-mail'),
          content: Text(
            'Enviamos um link de confirmação para ${_email.text.trim()}. '
            'Depois de confirmar, volte e faça login.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendi'),
            ),
          ],
        ),
      );
      if (mounted) {
        final redirect = GoRouterState.of(
          context,
        ).uri.queryParameters['redirect'];
        context.go(rotaLogin(redirect: redirect));
      }
    }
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 32),
            child: Center(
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
                          const SizedBox(width: 4),
                          Text(
                            'Criar conta',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: escuro
                                  ? Colors.white
                                  : AfestCores.textLight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Entre na vibe. Descubra eventos, garanta seu ingresso e viva a experiência.',
                        style: TextStyle(
                          fontSize: 13,
                          color: escuro
                              ? AfestCores.mutedDark
                              : AfestCores.mutedLight,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _nome,
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v == null || v.trim().length < 3)
                            ? 'Informe seu nome completo'
                            : null,
                        decoration: const InputDecoration(
                          hintText: 'Nome completo',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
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
                        controller: _telefone,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        validator: validarTelefone,
                        decoration: const InputDecoration(
                          hintText: 'Telefone com DDD (opcional)',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _queroOrganizar,
                        onChanged: (v) => setState(() => _queroOrganizar = v),
                        title: const Text(
                          'Sou produtor(a) e quero organizar eventos',
                          style: TextStyle(fontSize: 12),
                        ),
                        subtitle: const Text(
                          'O cadastro passa pela aprovação do administrador.',
                          style: TextStyle(fontSize: 9),
                        ),
                      ),
                      if (_queroOrganizar) ...[
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _empresa,
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              _queroOrganizar &&
                                  (v == null || v.trim().length < 3)
                              ? 'Informe o nome da produtora'
                              : null,
                          decoration: const InputDecoration(
                            hintText: 'Nome da produtora/empresa',
                            prefixIcon: Icon(Icons.storefront_outlined),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _senha,
                        obscureText: _ocultar,
                        textInputAction: TextInputAction.next,
                        validator: validarSenhaForte,
                        decoration: InputDecoration(
                          hintText: 'Senha (mín. 8, com letra e número)',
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
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirmar,
                        obscureText: _ocultar,
                        textInputAction: TextInputAction.done,
                        validator: (v) =>
                            v != _senha.text ? 'As senhas não conferem' : null,
                        decoration: const InputDecoration(
                          hintText: 'Confirmar senha',
                          prefixIcon: Icon(Icons.verified_user_outlined),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_erro != null) ...[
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
                        const SizedBox(height: 12),
                      ],
                      BotaoGradiente(
                        texto: 'Criar minha conta',
                        icone: Icons.person_add_alt_1_rounded,
                        carregando: auth.carregando,
                        onPressed: _cadastrar,
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: auth.carregando
                            ? null
                            : () => context.go(rotaLogin(redirect: redirect)),
                        child: const Text('Já tenho conta. Entrar'),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Seus dados são usados apenas para emitir ingressos e melhorar sua experiência. '
                        'Nada de dados fictícios: o Afest fala direto com o Supabase.',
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

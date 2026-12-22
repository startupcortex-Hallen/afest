import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:afest/core/erros.dart';
import 'package:afest/core/preferencias.dart';
import 'package:afest/core/supabase_config.dart';
import 'package:afest/dados/modelos/usuario_model.dart';
import 'package:afest/dados/repositorios/usuario_repositorio.dart';
import 'package:afest/dados/servicos/conta_servico.dart';
import 'package:afest/dados/servicos/storage_servico.dart';
import 'package:afest/dados/supabase_client.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';

class AuthProvedor extends ChangeNotifier {
  final UsuarioRepositorio _repo = UsuarioRepositorio();
  final StorageService _storage = StorageService();
  final ContaServico _contaServico = ContaServico();

  static bool recuperacaoSenhaPendente = false;

  UsuarioModel? _usuarioAtual;
  bool _carregando = false;
  bool _inicializando = true;
  bool _logado = false;
  bool _emailPendenteConfirmacao = false;
  bool _ehModerador = false;
  String? _erro;
  StreamSubscription<AuthState>? _authSub;

  UsuarioModel? get usuarioAtual => _usuarioAtual;
  bool get carregando => _carregando;
  bool get inicializando => _inicializando;
  bool get logado => _logado;
  bool get emailPendenteConfirmacao => _emailPendenteConfirmacao;
  String? get erro => _erro;
  String? get usuarioId => _usuarioAtual?.id ?? SupabaseService().usuarioId;
  bool get isOrganizador => _usuarioAtual?.cargo == 'organizador';
  bool get isAdmin => _usuarioAtual?.cargo == 'admin';
  bool get isArtista => _usuarioAtual?.cargo == 'artista';
  bool get isPrestador => _usuarioAtual?.cargo == 'prestador';
  bool get isLojista => _usuarioAtual?.cargo == 'lojista';
  bool get isModerador => _ehModerador;
  bool get temPerfil => _usuarioAtual != null;

  Future<void> init() async {
    try {
      final sessao = SupabaseService().auth.currentSession;
      _logado = sessao != null;
      if (sessao != null) {
        await _carregarPerfil(sessao.user.id);
      }
    } catch (e) {
      AppLog.erro('auth_init', e);
      _erro = Erros.mensagem(
        e,
        fallback: 'Não foi possível recuperar sua sessão.',
      );
    } finally {
      _inicializando = false;
      notifyListeners();
    }

    _authSub?.cancel();
    _authSub = SupabaseService().auth.onAuthStateChange.listen((estado) async {
      switch (estado.event) {
        case AuthChangeEvent.signedIn:
        case AuthChangeEvent.tokenRefreshed:
        case AuthChangeEvent.userUpdated:
          final user = estado.session?.user;
          if (user != null) {
            _logado = true;
            if (_usuarioAtual?.id != user.id) {
              await _carregarPerfil(user.id);
            }
          }
          break;
        case AuthChangeEvent.signedOut:
          _logado = false;
          _usuarioAtual = null;
          _emailPendenteConfirmacao = false;
          _ehModerador = false;
          recuperacaoSenhaPendente = false;
          await AppPreferencias.limparSessaoLocal();
          notifyListeners();
          break;
        case AuthChangeEvent.passwordRecovery:
          recuperacaoSenhaPendente = true;
          _logado = estado.session != null;
          notifyListeners();
          break;
        default:
          break;
      }
    });
  }

  Future<String?> _carregarPerfil(String id) async {
    Object? ultimoErro;
    for (var tentativa = 0; tentativa < 3; tentativa++) {
      try {
        final perfil = await _repo.buscarPorId(id);
        if (perfil != null) {
          if (perfil.status != 'ativo') {
            _usuarioAtual = null;
            _logado = false;
            _ehModerador = false;
            await AppPreferencias.limparSessaoLocal();
            try {
              await SupabaseService().auth.signOut();
            } catch (_) {}
            notifyListeners();
            if (perfil.status == 'banido') {
              return 'Sua conta foi banida pela administração.';
            }
            if (perfil.status == 'suspenso') {
              return 'Sua conta está suspensa. Entre em contato com o suporte.';
            }
            return 'Sua conta não está ativa. Entre em contato com o suporte.';
          }
          _usuarioAtual = perfil;
          _logado = true;
          await AppPreferencias.salvarTipoUsuario(perfil.cargo);
          await _carregarModerador(id);
          notifyListeners();
          return null;
        }
      } catch (e) {
        ultimoErro = e;
      }
      if (tentativa < 2) {
        await Future<void>.delayed(
          Duration(milliseconds: 500 * (tentativa + 1)),
        );
      }
    }
    if (ultimoErro != null) {
      AppLog.erro('auth_perfil', ultimoErro);
    }
    return 'Perfil não encontrado. Entre em contato com o suporte.';
  }

  Future<void> _carregarModerador(String id) async {
    try {
      final linhas = await SupabaseService()
          .table('moderadores_cidade')
          .select('id')
          .eq('profile_id', id)
          .limit(1);
      _ehModerador = linhas.isNotEmpty;
    } catch (_) {
      // Migration de moderadores ainda não aplicada ou RLS sem acesso.
      _ehModerador = false;
    }
    await AppPreferencias.salvarEhModerador(_ehModerador);
  }

  Future<String?> login(String email, String senha) async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final response = await comTimeout(
        SupabaseService().auth.signInWithPassword(
          email: email.trim(),
          password: senha,
        ),
        timeout: SupabaseConfig.authTimeout,
        operacao: 'login',
      );
      final user = response.user;
      if (user == null) {
        throw const AppException('AUTH', 'Não foi possível entrar.');
      }
      final erroPerfil = await _carregarPerfil(user.id);
      if (erroPerfil != null) {
        await SupabaseService().auth.signOut();
        throw AppException('PERFIL_INEXISTENTE', erroPerfil);
      }
      _logado = true;
      await AppPreferencias.salvarUltimoEmail(email.trim());
      return null;
    } catch (e) {
      _erro = Erros.mensagem(e, fallback: 'Não foi possível entrar.');
      return _erro;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String?> registrar({
    required String nome,
    required String email,
    required String telefone,
    required String senha,
    required String tipoUsuario,
    String? nomeEmpresa,
  }) async {
    _carregando = true;
    _erro = null;
    _emailPendenteConfirmacao = false;
    notifyListeners();
    try {
      final response = await comTimeout(
        SupabaseService().auth.signUp(
          email: email.trim(),
          password: senha,
          data: {
            'nome': nome.trim(),
            'telefone': telefone.trim().isEmpty ? null : telefone.trim(),
            'tipo_usuario': tipoUsuario,
            if (nomeEmpresa != null && nomeEmpresa.trim().isNotEmpty)
              'nome_empresa': nomeEmpresa.trim(),
          },
        ),
        timeout: SupabaseConfig.authTimeout,
        operacao: 'cadastro',
      );

      final user = response.user;
      final sessao = response.session;
      if (user == null) {
        throw const AppException('CADASTRO', 'Não foi possível criar a conta.');
      }

      await AppPreferencias.salvarUltimoEmail(email.trim());

      if (sessao == null) {
        _emailPendenteConfirmacao = true;
        return null;
      }

      final erroPerfil = await _carregarPerfil(user.id);
      if (erroPerfil != null) {
        throw AppException('PERFIL_INEXISTENTE', erroPerfil);
      }
      _logado = true;
      return null;
    } catch (e) {
      _erro = Erros.mensagem(e, fallback: 'Não foi possível criar a conta.');
      return _erro;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String?> recuperarSenha(String email) async {
    _carregando = true;
    notifyListeners();
    try {
      final redirect = kIsWeb
          ? '${Uri.base.origin}${Uri.base.path}'
          : 'afest://redefinir-senha';
      await comTimeout(
        SupabaseService().auth.resetPasswordForEmail(
          email.trim(),
          redirectTo: redirect,
        ),
        timeout: SupabaseConfig.authTimeout,
        operacao: 'recuperar_senha',
      );
      return null;
    } catch (e) {
      return Erros.mensagem(
        e,
        fallback: 'Não foi possível enviar o e-mail de recuperação.',
      );
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String?> redefinirSenha(String novaSenha) async {
    if (SupabaseService().auth.currentSession == null) {
      return 'Link de recuperação inválido ou expirado. Solicite um novo e-mail.';
    }
    _carregando = true;
    notifyListeners();
    try {
      await comTimeout(
        SupabaseService().auth.updateUser(UserAttributes(password: novaSenha)),
        timeout: SupabaseConfig.authTimeout,
        operacao: 'redefinir_senha',
      );
      recuperacaoSenhaPendente = false;
      return null;
    } catch (e) {
      return Erros.mensagem(e, fallback: 'Não foi possível alterar a senha.');
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String?> reenviarConfirmacaoEmail(String email) async {
    try {
      await comTimeout(
        SupabaseService().auth.resend(
          type: OtpType.signup,
          email: email.trim(),
        ),
        timeout: SupabaseConfig.authTimeout,
        operacao: 'reenviar_confirmacao',
      );
      return null;
    } catch (e) {
      return Erros.mensagem(e, fallback: 'Não foi possível reenviar o e-mail.');
    }
  }

  Future<String?> enviarCodigoTelefone(String telefone) async {
    final numero = telefone.trim();
    if (numero.length < 10) return 'Informe um telefone com DDD.';
    _carregando = true;
    notifyListeners();
    try {
      if (SupabaseService().temSessao) {
        await comTimeout(
          SupabaseService().auth.updateUser(UserAttributes(phone: numero)),
          timeout: SupabaseConfig.authTimeout,
          operacao: 'enviar_otp_telefone',
        );
      } else {
        await comTimeout(
          SupabaseService().auth.signInWithOtp(phone: numero),
          timeout: SupabaseConfig.authTimeout,
          operacao: 'enviar_otp_sms',
        );
      }
      return null;
    } catch (e) {
      return Erros.mensagem(
        e,
        fallback:
            'Não foi possível enviar o SMS. Verifique se o provedor SMS está configurado.',
      );
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String?> verificarCodigoTelefone(
    String codigo,
    String telefone,
  ) async {
    _carregando = true;
    notifyListeners();
    try {
      final tipo = SupabaseService().temSessao
          ? OtpType.phoneChange
          : OtpType.sms;
      final response = await comTimeout(
        SupabaseService().auth.verifyOTP(
          type: tipo,
          token: codigo.trim(),
          phone: telefone.trim(),
        ),
        timeout: SupabaseConfig.authTimeout,
        operacao: 'verificar_otp',
      );
      final user = response.user;
      if (user != null) {
        _logado = true;
        await _carregarPerfil(user.id);
      }
      return null;
    } catch (e) {
      return Erros.mensagem(e, fallback: 'Código inválido ou expirado.');
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String?> confirmarSenhaAtual(String senha) async {
    final email = _usuarioAtual?.email;
    if (email == null || email.isEmpty) {
      return 'E-mail da conta indisponível.';
    }
    try {
      await comTimeout(
        SupabaseService().auth.signInWithPassword(
          email: email,
          password: senha,
        ),
        timeout: SupabaseConfig.authTimeout,
        operacao: 'confirmar_senha',
      );
      return null;
    } catch (e) {
      return Erros.mensagem(e, fallback: 'Senha atual incorreta.');
    }
  }

  Future<String?> atualizarPerfil(UsuarioModel usuario) async {
    _carregando = true;
    notifyListeners();
    try {
      await _repo.atualizar(usuario);
      final atualizado = await _repo.buscarPorId(usuario.id!);
      _usuarioAtual = atualizado ?? usuario;
      notifyListeners();
      return null;
    } catch (e) {
      return Erros.mensagem(e, fallback: 'Não foi possível salvar o perfil.');
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<String?> atualizarAvatar(
    XFile arquivo, {
    void Function(double)? onProgresso,
    CancelToken? cancelToken,
  }) async {
    final atual = _usuarioAtual;
    if (atual?.id == null) return 'Entre para alterar a foto.';
    _carregando = true;
    notifyListeners();
    try {
      final url = await _storage.enviarAvatar(
        arquivo,
        onProgresso: onProgresso,
        cancelToken: cancelToken,
      );
      final atualizado = atual!.copyWith(avatarUrl: url);
      await _repo.atualizar(atualizado);
      _usuarioAtual = atualizado;
      return null;
    } catch (e) {
      return Erros.mensagem(e, fallback: 'Não foi possível enviar a foto.');
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<void> recarregarPerfil() async {
    final id = usuarioId;
    if (id == null) return;
    await _carregarPerfil(id);
    notifyListeners();
  }

  Future<String?> excluirConta() async {
    _carregando = true;
    notifyListeners();
    try {
      await _contaServico.excluirMinhaConta();
      _usuarioAtual = null;
      _logado = false;
      recuperacaoSenhaPendente = false;
      await AppPreferencias.limparSessaoLocal();
      return null;
    } catch (e) {
      return Erros.mensagem(e, fallback: 'Não foi possível excluir a conta.');
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await SupabaseService().auth.signOut();
    } catch (e) {
      AppLog.erro('logout', e);
    }
    _usuarioAtual = null;
    _logado = false;
    _ehModerador = false;
    await AppPreferencias.limparSessaoLocal();
    notifyListeners();
  }

  bool hasRole(String role) => _usuarioAtual?.cargo == role;

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

import 'package:afest/core/erros_rede.dart';
import 'package:flutter/foundation.dart';

class AppException implements Exception {
  final String codigo;
  final String mensagem;
  final Object? causa;

  const AppException(this.codigo, this.mensagem, [this.causa]);

  @override
  String toString() => 'AppException($codigo): $mensagem';
}

class Erros {
  Erros._();

  static const Map<String, String> _mensagensNegocio = {
    'NAO_AUTENTICADO': 'Sua sessão expirou. Entre novamente.',
    'CONTA_INDISPONIVEL': 'Sua conta está indisponível.',
    'METODO_PAGAMENTO_INVALIDO': 'Forma de pagamento inválida.',
    'IDEMPOTENCIA_INVALIDA':
        'Não foi possível identificar a compra. Tente novamente.',
    'EVENTO_NAO_ENCONTRADO': 'Evento não encontrado.',
    'EVENTO_INDISPONIVEL': 'Este evento não está disponível para venda.',
    'EVENTO_JA_INICIADO': 'As vendas deste evento já foram encerradas.',
    'ITENS_INVALIDOS': 'Selecione ao menos um ingresso.',
    'ITENS_DUPLICADOS': 'Há ingressos repetidos no carrinho.',
    'MUITOS_ITENS': 'Muitos tipos de ingresso no mesmo pedido.',
    'QUANTIDADE_INVALIDA': 'Quantidade de ingressos inválida.',
    'TIPO_NAO_ENCONTRADO': 'Lote de ingresso não encontrado.',
    'TIPO_DE_OUTRO_EVENTO': 'Ingresso não pertence a este evento.',
    'LOTE_INATIVO': 'Este lote não está mais disponível.',
    'VENDAS_NAO_INICIADAS': 'As vendas deste lote ainda não começaram.',
    'VENDAS_ENCERRADAS': 'As vendas deste lote foram encerradas.',
    'ESGOTADO': 'Ingressos esgotados para este lote.',
    'PEDIDO_NAO_ENCONTRADO': 'Pedido não encontrado.',
    'PEDIDO_EXPIRADO': 'A reserva expirou. Selecione os ingressos novamente.',
    'PEDIDO_INDISPONIVEL': 'Este pedido não pode mais ser pago.',
    'PAGAMENTO_INVALIDO': 'Pagamento inválido.',
    'VALOR_DIVERGENTE': 'O valor do pagamento não confere com o pedido.',
    'RESERVA_INCONSISTENTE':
        'Não foi possível reservar os ingressos. Tente novamente.',
    'SEM_PERMISSAO': 'Você não tem permissão para esta operação.',
    'ORGANIZADOR_NAO_APROVADO':
        'Seu cadastro de organizador ainda não foi aprovado.',
    'SEM_LOTES_DISPONIVEIS':
        'Cadastre ao menos um lote de ingresso disponível.',
    'STATUS_INVALIDO': 'O evento não está em um status que permite esta ação.',
    'EVENTO_COM_PEDIDOS': 'Este evento possui pedidos e não pode ser excluído.',
    'EVENTO_COM_INGRESSOS':
        'Este evento possui ingressos emitidos e não pode ser excluído.',
    'LOTE_COM_VENDAS':
        'Este lote possui vendas/reservas e não pode ser excluído.',
    'USUARIO_NAO_ENCONTRADO': 'Usuário não encontrado.',
    'ORGANIZADOR_NAO_ENCONTRADO': 'Organizador não encontrado.',
    'ORGANIZADOR_JA_POSSUI_ACESSO': 'O organizador já possui acesso ao evento.',
    'DESTINATARIO_INVALIDO': 'Destinatário inválido.',
    'DESTINATARIO_NAO_ENCONTRADO': 'Destinatário não encontrado.',
    'CONVERSA_NAO_ENCONTRADA': 'Conversa não encontrada.',
    'CONVERSA_INDISPONIVEL': 'Esta conversa não está disponível.',
    'MENSAGEM_VAZIA': 'Digite uma mensagem.',
    'TIPO_INVALIDO': 'Tipo de mensagem inválido.',
    'TIPO_INVALIDO_USUARIO': 'Tipo de usuário inválido.',
    'NAO_ALTERE_SEU_PROPRIO_TIPO':
        'Não é permitido alterar o próprio tipo de usuário.',
    'TOKEN_INVALIDO': 'Token de dispositivo inválido.',
    'PLATAFORMA_INVALIDA': 'Plataforma inválida.',
    'GATEWAY_NAO_CONFIGURADO':
        'Pagamento online ainda não configurado neste ambiente.',
    'GATEWAY_ERRO': 'O gateway recusou a cobrança. Tente novamente.',
    'EMAIL_AUSENTE': 'Sua conta não possui e-mail para pagamento.',
    'FCM_NAO_CONFIGURADO': 'Recurso não configurado no servidor.',
    'USE_O_FLUXO_DE_EXCLUSAO_PROPRIA': 'Use a exclusão da própria conta.',
    'PROFISSIONAL_NAO_ENCONTRADO': 'Profissional não encontrado.',
    'SERVICO_NAO_ENCONTRADO': 'Serviço não encontrado.',
    'LOJISTA_NAO_ENCONTRADO': 'Lojista não encontrado.',
    'NOME_LOJA_OBRIGATORIO': 'Informe o nome da loja.',
    'NOME_PROFISSIONAL_OBRIGATORIO': 'Informe o nome profissional.',
    'NOME_OBRIGATORIO': 'Informe o nome.',
    'ESTADO_OBRIGATORIO': 'Informe o estado.',
    'UF_INVALIDA': 'Informe uma UF válida com 2 letras.',
    'CATEGORIA_EM_USO':
        'Esta categoria está em uso por profissionais e não pode ser excluída.',
    'CATEGORIA_JA_EXISTE': 'Já existe uma categoria com este nome.',
    'CATEGORIA_NAO_ENCONTRADA': 'Categoria não encontrada.',
    'CIDADE_EM_USO':
        'Esta cidade possui dados vinculados e não pode ser excluída. Desative-a para ocultá-la do app.',
    'CIDADE_JA_EXISTE': 'Já existe uma cidade com este nome e UF.',
    'CIDADE_NAO_ENCONTRADA': 'Cidade não encontrada.',
    'CIDADE_NAO_ATENDIDA': 'Esta cidade não está publicada no aplicativo.',
    'NAO_ALTERE_SUA_CONTA': 'Você não pode suspender ou banir a própria conta.',
    'ULTIMO_ADMIN': 'Não é possível remover o último administrador ativo.',
    'CONTA_EXCLUIDA': 'Esta conta foi excluída e não pode ser reativada.',
    'FUNCAO_INVALIDA': 'Função de usuário inválida.',
  };

  static AppException tratar(Object erro, {String? fallback}) {
    if (erro is AppException) return erro;

    if (erro is TimeoutException) {
      return AppException(
        'TEMPO_ESGOTADO',
        'A conexão demorou demais. Verifique sua internet e tente novamente.',
        erro,
      );
    }

    if (ehErroRede(erro)) {
      return AppException(
        'SEM_CONEXAO',
        'Sem conexão com a internet. Verifique sua rede.',
        erro,
      );
    }

    if (erro is AuthException) {
      return _auth(erro);
    }

    if (erro is PostgrestException) {
      final mensagem = _mensagemPostgrest(erro.message);
      return AppException(_codigoPostgrest(erro.message), mensagem, erro);
    }

    if (erro is StorageException) {
      return AppException(
        'ARMAZENAMENTO',
        'Falha no envio de arquivo: ${erro.message}',
        erro,
      );
    }

    if (erro is FunctionException) {
      final texto = '${erro.details ?? erro.reasonPhrase ?? ''}';
      return AppException(
        'FUNCAO',
        _mensagemPostgrest(texto.isNotEmpty ? texto : erro.toString()),
        erro,
      );
    }

    return AppException(
      'ERRO_INESPERADO',
      fallback ?? 'Não foi possível concluir a operação. Tente novamente.',
      erro,
    );
  }

  static AppException _auth(AuthException erro) {
    final codigo = erro.code ?? '';
    switch (codigo) {
      case 'invalid_credentials':
        return const AppException(
          'CREDENCIAIS_INVALIDAS',
          'E-mail ou senha inválidos.',
        );
      case 'email_not_confirmed':
        return const AppException(
          'EMAIL_NAO_CONFIRMADO',
          'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.',
        );
      case 'user_not_found':
        return const AppException(
          'CONTA_INEXISTENTE',
          'Conta não encontrada para este e-mail.',
        );
      case 'user_already_exists':
      case 'email_exists':
        return const AppException(
          'EMAIL_JA_CADASTRADO',
          'Já existe uma conta com este e-mail.',
        );
      case 'weak_password':
        return const AppException(
          'SENHA_FRACA',
          'A senha é muito fraca. Use ao menos 8 caracteres com letras e números.',
        );
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return const AppException(
          'RATE_LIMIT',
          'Muitas tentativas. Aguarde alguns minutos antes de tentar novamente.',
        );
      case 'otp_expired':
        return const AppException(
          'CODIGO_EXPIRADO',
          'O código expirou. Solicite um novo código.',
        );
      case 'invalid_otp':
        return const AppException(
          'CODIGO_INVALIDO',
          'Código inválido. Confira e tente novamente.',
        );
      case 'phone_exists':
        return const AppException(
          'TELEFONE_JA_CADASTRADO',
          'Este telefone já está vinculado a outra conta.',
        );
      case 'signup_disabled':
        return const AppException(
          'CADASTRO_DESATIVADO',
          'O cadastro está temporariamente indisponível.',
        );
      case 'same_password':
        return const AppException(
          'SENHA_IGUAL',
          'A nova senha deve ser diferente da atual.',
        );
      default:
        if (erro.statusCode == '429') {
          return const AppException(
            'RATE_LIMIT',
            'Muitas tentativas. Aguarde alguns minutos.',
          );
        }
        return AppException(
          'AUTH',
          erro.message.isNotEmpty
              ? erro.message
              : 'Não foi possível autenticar. Tente novamente.',
          erro,
        );
    }
  }

  static String _codigoPostgrest(String mensagem) {
    final bruto = mensagem.toUpperCase();
    for (final codigo in _mensagensNegocio.keys) {
      if (bruto.contains(codigo)) return codigo;
    }
    return 'BANCO';
  }

  static String _mensagemPostgrest(String mensagem) {
    final bruto = mensagem.toUpperCase();
    for (final entrada in _mensagensNegocio.entries) {
      if (bruto.contains(entrada.key)) {
        if (entrada.key == 'ESGOTADO' && mensagem.contains(':')) {
          final lote = mensagem.split(':').last.trim();
          return 'Ingressos esgotados para o lote $lote.';
        }
        return entrada.value;
      }
    }
    if (bruto.contains('ROW LEVEL SECURITY') ||
        bruto.contains('PERMISSION DENIED')) {
      return 'Você não tem permissão para acessar estes dados.';
    }
    if (bruto.contains('JWT') || bruto.contains('TOKEN')) {
      return 'Sua sessão expirou. Entre novamente.';
    }
    if (bruto.contains('DUPLICATE KEY') || bruto.contains('UNIQUE')) {
      return 'Este registro já existe.';
    }
    return 'Não foi possível concluir a operação no servidor.';
  }

  static String mensagem(Object erro, {String? fallback}) {
    return tratar(erro, fallback: fallback).mensagem;
  }
}

class AppLog {
  AppLog._();

  static void info(String evento, [Map<String, Object?>? dados]) {
    if (kDebugMode) {
      debugPrint('[AFEST][INFO] $evento ${_limpar(dados)}');
    }
  }

  static void erro(String evento, Object erro, [Map<String, Object?>? dados]) {
    if (kDebugMode) {
      debugPrint('[AFEST][ERRO] $evento ${_limpar(dados)} :: $erro');
    }
  }

  static Map<String, Object?>? _limpar(Map<String, Object?>? dados) {
    if (dados == null) return null;
    const proibidos = {
      'token',
      'access_token',
      'refresh_token',
      'authorization',
      'password',
      'senha',
      'card',
      'cartao',
      'cvv',
      'secret',
    };
    return {
      for (final entrada in dados.entries)
        if (!proibidos.contains(entrada.key.toLowerCase()))
          entrada.key: entrada.value,
    };
  }
}

Future<T> comTimeout<T>(
  Future<T> futuro, {
  Duration timeout = const Duration(seconds: 20),
  String? operacao,
}) async {
  try {
    return await futuro.timeout(timeout);
  } on TimeoutException catch (e) {
    AppLog.erro('timeout', e, {'operacao': operacao});
    throw AppException(
      'TEMPO_ESGOTADO',
      'A conexão demorou demais. Tente novamente.',
      e,
    );
  }
}

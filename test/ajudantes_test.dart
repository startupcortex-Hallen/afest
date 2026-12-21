import 'package:flutter_test/flutter_test.dart';
import 'package:afest/core/ajudantes.dart';
import 'package:afest/core/supabase_config.dart';

void main() {
  group('validadores', () {
    test('email válido e inválido', () {
      expect(validarEmail('usuario@afest.app'), isNull);
      expect(validarEmail('invalido'), isNotNull);
      expect(validarEmail(''), isNotNull);
    });

    test('senha forte exige letra e número', () {
      expect(validarSenhaForte('12345678'), isNotNull);
      expect(validarSenhaForte('abcdefgh'), isNotNull);
      expect(validarSenhaForte('abcd1234'), isNull);
      expect(validarSenhaForte('curta1'), isNotNull);
    });

    test('telefone com DDD', () {
      expect(validarTelefone('(11) 99999-9999'), isNull);
      expect(validarTelefone('1199'), isNotNull);
      expect(validarTelefone(''), isNull);
    });
  });

  group('formatadores', () {
    test('preço em BRL', () {
      expect(formatarPreco(50), contains('50,00'));
      expect(formatarPrecoCompacto(1500), contains('1.5k'));
    });

    test('data ISO', () {
      expect(formatarData('2026-11-12'), '12/11/2026');
      expect(formatarData(''), '');
    });

    test('iniciais', () {
      expect(iniciaisDe('Ana Maria Silva'), 'AM');
      expect(iniciaisDe('Afest'), 'A');
    });

    test('normaliza instantes para America/Sao_Paulo', () {
      expect(paraHorarioBrasilia('2026-11-13T01:30:00Z')!.hour, 22);
      expect(formatarData('2026-11-13T01:30:00Z'), '12/11/2026');
      expect(formatarDataHora('2026-11-13T01:30:00Z'), '12/11/2026 às 22:30');
      expect(formatarData('2026-11-12'), '12/11/2026');
    });

    test('filtro ilike escapa separadores do PostgREST', () {
      expect(
        filtroIlikePostgrest('nome', 'Open Bar, Sertanejo'),
        'nome.ilike."%Open Bar, Sertanejo%"',
      );
      expect(
        filtroIlikePostgrest('descricao', 'show "especial" (VIP)'),
        r'descricao.ilike."%show \"especial\" (VIP)%"',
      );
      expect(
        filtroIlikePostgrest('categoria', r'caminho\teste'),
        r'categoria.ilike."%caminho\\teste%"',
      );
    });
  });

  group('configuração Supabase', () {
    test('URL padrão aponta para o novo projeto', () {
      expect(SupabaseConfig.url, 'https://chdzcsrwwzmmvuujbnkk.supabase.co');
      expect(SupabaseConfig.projectId, 'chdzcsrwwzmmvuujbnkk');
    });

    test('detecta chave service_role sem expor segredo', () {
      const payload = 'eyJyb2xlIjoic2VydmljZV9yb2xlIn0';
      final chave = 'aaaa.$payload.bbbb';
      expect(SupabaseConfig.chavePareceAdministrativa(chave), isTrue);
      expect(SupabaseConfig.chavePareceAdministrativa('nao-e-jwt'), isFalse);
    });
  });
}

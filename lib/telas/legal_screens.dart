import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:afest/core/constantes.dart';
import 'package:afest/core/tema.dart';

class TermosScreen extends StatelessWidget {
  const TermosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _LegalScaffold(
      titulo: 'Termos de Uso',
      secoes: const [
        (
          '1. Sobre o Afest 1.0',
          'O Afest 1.0 é uma plataforma de descoberta e venda de ingressos para eventos. '
              'A operação inicial é realizada em Barreiras e Luís Eduardo Magalhães, Bahia.',
        ),
        (
          '2. Conta do usuário',
          'O usuário é responsável pelos dados informados, pela guarda da senha e pelo uso da conta. '
              'É proibido criar contas com dados falsos ou usar a plataforma para fraudes.',
        ),
        (
          '3. Compra de ingressos',
          'A disponibilidade, o preço e as regras de cada evento são definidos pelo organizador e '
              'validados pelo servidor. O ingresso somente é emitido após a confirmação do pagamento.',
        ),
        (
          '4. Cancelamento e reembolso',
          'A política de cancelamento é informada na página do evento. Quando não informada, '
              'o participante deve procurar o organizador responsável antes de solicitar o cancelamento.',
        ),
        (
          '5. Eventos e organizadores',
          'O organizador é responsável pelas informações, imagens, regras, acessibilidade e execução do evento. '
              'O Afest modera cadastros e eventos, mas não substitui a responsabilidade do produtor.',
        ),
        (
          '6. Conduta',
          'É proibido publicar conteúdo ilegal, ofensivo ou de terceiros sem autorização. '
              'O descumprimento pode levar à suspensão da conta.',
        ),
        (
          '7. Contato',
          'Dúvidas sobre estes termos podem ser enviadas para ${Constantes.emailSuporte}.',
        ),
      ],
    );
  }
}

class PrivacidadeScreen extends StatelessWidget {
  const PrivacidadeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _LegalScaffold(
      titulo: 'Política de Privacidade',
      secoes: const [
        (
          '1. Dados coletados',
          'Coletamos dados de cadastro (nome, e-mail, telefone e foto), dados de uso necessários '
              'para ingressos e dados de pedidos. Não coletamos dados além do necessário para o serviço.',
        ),
        (
          '2. Finalidades',
          'Os dados são usados para autenticação, emissão e validação de ingressos, comunicação sobre '
              'eventos, suporte, prevenção a fraudes e cumprimento de obrigações legais.',
        ),
        (
          '3. Compartilhamento',
          'Os dados necessários para a entrada no evento são compartilhados com o organizador responsável. '
              'Pagamentos são processados por um gateway externo, que trata os dados conforme suas próprias políticas.',
        ),
        (
          '4. Segurança',
          'O acesso é protegido por autenticação e políticas de segurança no banco. '
              'A plataforma não armazena senhas em texto aberto nem expõe chaves administrativas no aplicativo.',
        ),
        (
          '5. Direitos do titular',
          'O usuário pode acessar, corrigir, excluir ou solicitar informações sobre seus dados. '
              'A exclusão da conta está disponível no perfil e preserva apenas registros exigidos por lei.',
        ),
        (
          '6. Contato',
          'Solicitações de privacidade podem ser enviadas para ${Constantes.emailSuporte}.',
        ),
      ],
    );
  }
}

class SuporteScreen extends StatelessWidget {
  const SuporteScreen({super.key});

  Future<void> _abrir(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o contato.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Suporte')),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const Icon(
              Icons.support_agent_rounded,
              size: 64,
              color: AfestCores.primary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Fale com o Afest',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Atendimento para participantes, organizadores e dúvidas sobre ingressos e eventos em Barreiras.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: escuro ? AfestCores.cardDark : Colors.white,
              leading: const Icon(
                Icons.email_outlined,
                color: AfestCores.primary,
              ),
              title: const Text('E-mail de suporte'),
              subtitle: const Text(Constantes.emailSuporte),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => _abrir(
                context,
                'mailto:${Constantes.emailSuporte}?subject=Suporte%20Afest%201.0',
              ),
            ),
            if (Constantes.whatsappSuporte.isNotEmpty) ...[
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                tileColor: escuro ? AfestCores.cardDark : Colors.white,
                leading: const Icon(
                  Icons.chat_rounded,
                  color: AfestCores.success,
                ),
                title: const Text('WhatsApp'),
                subtitle: const Text(Constantes.whatsappSuporte),
                onTap: () => _abrir(
                  context,
                  'https://wa.me/${Constantes.whatsappSuporte.replaceAll(RegExp(r'[^0-9]'), '')}',
                ),
              ),
            ],
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: escuro ? AfestCores.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: escuro
                      ? AfestCores.borderDark
                      : AfestCores.borderLight,
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Antes de abrir um chamado',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  SizedBox(height: 6),
                  Text(
                    '• Problemas com um evento específico devem ser tratados com o organizador responsável.\n'
                    '• Para pagamentos, tenha o identificador do pedido em mãos.\n'
                    '• Para check-in, informe o evento e o e-mail da compra.\n'
                    '• Nunca compartilhe sua senha ou o QR Code do ingresso.',
                    style: TextStyle(fontSize: 11, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalScaffold extends StatelessWidget {
  final String titulo;
  final List<(String, String)> secoes;

  const _LegalScaffold({required this.titulo, required this.secoes});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Container(
        decoration: BoxDecoration(
          gradient: escuro
              ? AfestGradientes.fundoEscuro
              : AfestGradientes.fundoClaro,
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          children: [
            Text(
              titulo,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: escuro ? Colors.white : AfestCores.textLight,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Documento-base do Afest 1.0. Última atualização: 06/12/2026.',
              style: TextStyle(
                fontSize: 10,
                color: escuro ? AfestCores.mutedDark : AfestCores.mutedLight,
              ),
            ),
            const SizedBox(height: 18),
            ...secoes.map(
              (secao) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      secao.$1,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: escuro ? Colors.white : AfestCores.textLight,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      secao.$2,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: escuro
                            ? AfestCores.mutedDark
                            : AfestCores.mutedLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

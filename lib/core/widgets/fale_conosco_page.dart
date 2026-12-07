import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../layout/page_body.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_footer.dart';
import 'app_toast.dart';

/// Pergunta frequente: texto fixo, embutido no código.
class _Pergunta {
  const _Pergunta(this.pergunta, this.resposta);

  final String pergunta;
  final String resposta;
}

const _perguntasJogadores = [
  _Pergunta(
    'Preciso criar uma conta para reservar uma quadra?',
    'Não. Escolha a quadra e o horário e informe seu nome completo e '
        'telefone para confirmar a reserva.',
  ),
  _Pergunta(
    'Onde encontro minhas próximas reservas?',
    'Entre com seu nome e o telefone usado na reserva. Em Meu perfil, você '
        'encontra suas próximas reservas e os jogos que confirmou.',
  ),
  _Pergunta(
    'Como convido amigos para jogar e acompanho quem confirmou presença?',
    'Na confirmação da reserva ou em Meu perfil, selecione Copiar convite e '
        'envie o link. Em Meu perfil, você vê quem confirmou. Até três '
        'amigos podem participar.',
  ),
  _Pergunta(
    'Recebi um convite para jogar. Como confirmo minha presença?',
    'Abra o link do convite, informe seu nome completo e telefone e '
        'selecione Se juntar ao jogo.',
  ),
];

const _perguntasProprietarios = [
  _Pergunta(
    'Como anuncio minha primeira quadra no BateBola?',
    'Selecione Anunciar minha quadra e crie sua conta de proprietário. '
        'Informe os dados da quadra, o endereço e os horários. Depois, '
        'selecione Publicar quadra.',
  ),
  _Pergunta(
    'Como altero os dias e horários disponíveis para reserva?',
    'Em Minhas quadras, abra a edição da quadra, ajuste os dias e horários '
        'de funcionamento e selecione Salvar alterações.',
  ),
  _Pergunta(
    'Como gero um relatório de reservas por período?',
    'No painel, abra Relatórios, informe as datas inicial e final e '
        'selecione Gerar relatório. Você também pode baixar o resultado em '
        'CSV.',
  ),
];

/// "Fale conosco" (Figma G01): chamada para o fórum do projeto no GitHub e as
/// perguntas frequentes de jogadores e proprietários, com o rodapé do site.
class FaleConoscoPage extends StatelessWidget {
  const FaleConoscoPage({super.key});

  /// Largura mínima para as duas colunas lado a lado.
  static const _larguraDuasColunas = 900.0;

  Future<void> _abrirForum(BuildContext context) async {
    final forum = Uri.https(
      'github.com',
      '/BateBola-Ufop/BateBola/discussions',
    );
    if (await launchUrl(forum) || !context.mounted) return;
    mostrarToast(
      context,
      tipo: TipoToast.erro,
      titulo: 'Fórum indisponível',
      mensagem: 'Não foi possível abrir o fórum do projeto.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final larga = MediaQuery.sizeOf(context).width >= _larguraDuasColunas;
    final contato = _Contato(onAbrirForum: () => _abrirForum(context));
    const faq = _PerguntasFrequentes();

    return PageBody(
      footer: const AppFooter(),
      child: larga
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: contato),
                const SizedBox(width: AppSpacing.xxl + AppSpacing.md),
                const Expanded(child: faq),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                contato,
                const SizedBox(height: AppSpacing.xxl),
                faq,
              ],
            ),
    );
  }
}

TextStyle _titulo(FontWeight peso) => TextStyle(
  fontFamily: AppTypography.fontFamilyAlternates,
  fontSize: 34,
  height: 1.45,
  fontWeight: peso,
  color: AppColors.textPrimary,
);

/// Coluna da esquerda: título, texto e cartão do fórum.
class _Contato extends StatelessWidget {
  const _Contato({required this.onAbrirForum});

  final VoidCallback onAbrirForum;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: 'Tem alguma dúvida?\n',
            style: _titulo(FontWeight.w400),
            children: [
              TextSpan(text: 'Fale conosco.', style: _titulo(FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Tire dúvidas sobre reservas, convites e administração de quadras. '
          'Você também pode relatar erros no site ou enviar sugestões.',
          style: texto.bodyLarge?.copyWith(
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          key: const Key('cartao-forum'),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Fórum do BateBola no GitHub',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamilyAlternates,
                  fontSize: 20,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Consulte as respostas da equipe e da comunidade ou abra uma '
                'nova discussão.',
                style: texto.bodyLarge?.copyWith(
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                key: const Key('abrir-forum'),
                onPressed: onAbrirForum,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                child: const Text('Abrir fórum no GitHub'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'As postagens são públicas. Para publicar, entre com sua '
                'conta do GitHub e evite incluir dados pessoais.',
                style: texto.bodySmall?.copyWith(
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Coluna da direita: perguntas frequentes em dois grupos.
class _PerguntasFrequentes extends StatelessWidget {
  const _PerguntasFrequentes();

  @override
  Widget build(BuildContext context) {
    const subtitulo = TextStyle(
      fontFamily: AppTypography.fontFamilyAlternates,
      fontSize: 20,
      height: 1.45,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: 'Ou confira nas nossas ',
            style: _titulo(FontWeight.w400),
            children: [
              TextSpan(
                text: 'perguntas frequentes!',
                style: _titulo(FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text('Para jogadores', style: subtitulo),
        const SizedBox(height: AppSpacing.lg),
        for (final p in _perguntasJogadores) _ItemPergunta(pergunta: p),
        const SizedBox(height: AppSpacing.md),
        const Text('Para proprietários de quadras', style: subtitulo),
        const SizedBox(height: AppSpacing.lg),
        for (final p in _perguntasProprietarios) _ItemPergunta(pergunta: p),
      ],
    );
  }
}

/// Cartão de pergunta que abre e fecha a resposta. Começa fechado.
class _ItemPergunta extends StatefulWidget {
  const _ItemPergunta({required this.pergunta});

  final _Pergunta pergunta;

  @override
  State<_ItemPergunta> createState() => _ItemPerguntaState();
}

class _ItemPerguntaState extends State<_ItemPergunta> {
  bool _aberta = false;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final p = widget.pergunta;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          key: ValueKey('pergunta-${p.pergunta}'),
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          onTap: () => setState(() => _aberta = !_aberta),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.pergunta,
                        style: texto.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textStrong,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AnimatedRotation(
                      turns: _aberta ? 0.5 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 150),
                  alignment: Alignment.topCenter,
                  child: _aberta
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Text(
                            p.resposta,
                            style: texto.bodyLarge?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

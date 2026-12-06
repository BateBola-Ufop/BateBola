import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/agendamento_repositorio.dart';
import '../../domain/agendamento_erro.dart';
import '../../domain/convite.dart';
import '../widgets/caixa_destaque.dart';

/// Nome do convidado: de 2 a 120 caracteres (igual ao banco).
String? validarNomeConvidado(String? valor) {
  final nome = valor?.trim() ?? '';
  if (nome.length < 2) return 'Informe seu nome';
  if (nome.length > 120) return 'O nome pode ter no máximo 120 caracteres';
  return null;
}

/// Link do convite (`/convite/<codigo>`): mostra a reserva e quem já
/// confirmou, e o amigo confirma presença com nome e telefone, sem login.
class ConvitePage extends StatefulWidget {
  const ConvitePage({super.key, required this.codigo});

  final String codigo;

  @override
  State<ConvitePage> createState() => _ConvitePageState();
}

class _ConvitePageState extends State<ConvitePage> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();

  late Future<Convite?> _convite = _carregar();
  bool _enviando = false;
  bool _confirmado = false;
  String? _erro;

  Future<Convite?> _carregar() =>
      AgendamentoRepositorio.atual.verConvite(widget.codigo);

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });

    String? erro;
    try {
      await AgendamentoRepositorio.atual.entrarNoConvite(
        codigo: widget.codigo,
        nome: _nome.text,
        telefone: _telefone.text,
      );
    } on AgendamentoException catch (e) {
      erro = e.mensagem;
    } catch (_) {
      erro = 'Não foi possível confirmar agora. Tente de novo em instantes.';
    }
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _erro = erro;
      if (erro == null) {
        _confirmado = true;
        _convite = _carregar();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Convite?>(
      future: _convite,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingView(message: 'Abrindo o convite...');
        }
        if (snapshot.hasError) {
          return ErrorView(
            message: 'Não foi possível abrir o convite.',
            onRetry: () => setState(() => _convite = _carregar()),
          );
        }
        final convite = snapshot.data;
        if (convite == null) {
          return EmptyView(
            key: const Key('convite-invalido'),
            message: 'Convite não encontrado. Confira o link.',
            icon: Icons.link_off,
            action: AppSecondaryButton(
              label: 'Ver quadras',
              onPressed: () => context.go(AppRoutes.quadras),
            ),
          );
        }
        return _conteudo(context, convite);
      },
    );
  }

  Widget _conteudo(BuildContext context, Convite convite) {
    final text = Theme.of(context).textTheme;
    final espaco = convite.nomeEspaco.isEmpty ? '' : ' · ${convite.nomeEspaco}';
    final jogadores = [
      '${convite.responsavel} (quem reservou)',
      ...convite.convidados,
    ];

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          '${convite.responsavel} te chamou para jogar tênis',
          style: text.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        CaixaDestaque(
          titulo: '${convite.quadraNome}$espaco',
          texto:
              '${Datas.diaPorExtenso(convite.data)} · '
              '${Datas.faixaHoras(convite.hora)}',
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Confirmados', style: text.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        for (final nome in jogadores)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: AppColors.success,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(nome, style: text.bodyMedium)),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        if (_confirmado)
          Text(
            'Presença confirmada! Até o jogo. Para ver este jogo depois, '
            'abra Minhas reservas e informe o seu telefone.',
            key: const Key('presenca-confirmada'),
            style: text.titleMedium?.copyWith(color: AppColors.success),
          )
        else if (convite.encerrado)
          Text(
            'Este jogo já começou ou já passou.',
            key: const Key('convite-encerrado'),
            style: text.bodyMedium,
          )
        else if (convite.lotado)
          Text(
            'O jogo já está completo.',
            key: const Key('convite-lotado'),
            style: text.bodyMedium,
          )
        else
          _formulario(context, convite),
      ],
    );
  }

  Widget _formulario(BuildContext context, Convite convite) {
    final text = Theme.of(context).textTheme;
    final vagas = convite.vagas == 1
        ? 'Resta 1 lugar.'
        : 'Restam ${convite.vagas} lugares.';
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Vai jogar? $vagas', style: text.titleMedium),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('convite-nome'),
            label: 'Seu nome',
            hint: 'Digite seu nome',
            controller: _nome,
            validator: validarNomeConvidado,
          ),
          const SizedBox(height: AppSpacing.md),
          AppPhoneField(
            key: const Key('convite-telefone'),
            label: 'Seu telefone',
            controller: _telefone,
            textInputAction: TextInputAction.done,
          ),
          if (_erro != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _erro!,
              key: const Key('erro-convite'),
              style: text.bodyMedium?.copyWith(color: AppColors.required),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('confirmar-presenca'),
            onPressed: _enviando ? null : _confirmar,
            child: Text(_enviando ? 'Confirmando...' : 'Confirmar presença'),
          ),
        ],
      ),
    );
  }
}

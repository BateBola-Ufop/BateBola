import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../data/agendamento_repositorio.dart';
import '../../data/reservas_do_aparelho.dart';
import '../../domain/reserva.dart';
import '../widgets/caixa_destaque.dart';

/// Minhas reservas (mudança #121): as reservas feitas neste aparelho e a
/// busca pelo telefone, que funciona em qualquer aparelho, sem login. A busca
/// mostra só as reservas de hoje em diante.
class MinhasReservasPage extends StatefulWidget {
  const MinhasReservasPage({super.key});

  @override
  State<MinhasReservasPage> createState() => _MinhasReservasPageState();
}

class _MinhasReservasPageState extends State<MinhasReservasPage> {
  final _form = GlobalKey<FormState>();
  final _telefone = TextEditingController();

  final List<Reserva> _doAparelho = ReservasDoAparelho.listar();

  /// Resultado da última busca; `null` enquanto não buscou.
  List<Reserva>? _encontradas;
  String _telefoneBuscado = '';
  bool _buscando = false;
  String? _erro;

  @override
  void dispose() {
    _telefone.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final telefone = Validators.onlyDigits(_telefone.text);
    setState(() {
      _buscando = true;
      _erro = null;
    });

    List<Reserva>? encontradas;
    String? erro;
    try {
      encontradas = await AgendamentoRepositorio.atual.consultarReservas(
        telefone: telefone,
      );
    } catch (_) {
      erro = 'Não foi possível buscar agora. Tente de novo em instantes.';
    }
    if (!mounted) return;
    setState(() {
      _buscando = false;
      _erro = erro;
      _encontradas = encontradas;
      _telefoneBuscado = telefone;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hoje = AgendamentoRepositorio.atual.hoje();
    final proximas = [
      for (final r in _doAparelho)
        if (!r.horario.data.isBefore(hoje)) r,
    ]..sort(_porHorario);
    final passadas = [
      for (final r in _doAparelho)
        if (r.horario.data.isBefore(hoje)) r,
    ]..sort((a, b) => _porHorario(b, a));
    final encontradas = _encontradas;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Minhas reservas', style: text.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Informe o telefone usado na reserva para ver as suas reservas de '
          'hoje em diante, em qualquer aparelho.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPhoneField(
                key: const Key('busca-telefone'),
                label: 'Telefone usado na reserva',
                controller: _telefone,
                textInputAction: TextInputAction.done,
              ),
              if (_erro != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _erro!,
                  key: const Key('erro-busca'),
                  style: text.bodyMedium?.copyWith(color: AppColors.required),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const Key('buscar-reserva'),
                onPressed: _buscando ? null : _buscar,
                child: Text(_buscando ? 'Buscando...' : 'Ver minhas reservas'),
              ),
            ],
          ),
        ),
        if (encontradas != null) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Reservas de ${Formatters.phone(_telefoneBuscado)}',
            style: text.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (encontradas.isEmpty)
            Text(
              'Nenhuma reserva de hoje em diante para esse telefone.',
              key: const Key('nenhuma-encontrada'),
              style: text.bodyMedium,
            )
          else
            for (final r in encontradas) _CartaoReserva(reserva: r),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text('Feitas neste aparelho', style: text.titleLarge),
        const SizedBox(height: AppSpacing.md),
        if (_doAparelho.isEmpty)
          Text(
            'Nenhuma reserva feita neste aparelho ainda.',
            key: const Key('sem-reservas'),
            style: text.bodyMedium,
          )
        else ...[
          for (final r in proximas) _CartaoReserva(reserva: r),
          if (passadas.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Já passaram', style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final r in passadas) _CartaoReserva(reserva: r, passada: true),
          ],
        ],
        const SizedBox(height: AppSpacing.lg),
        AppSecondaryButton(
          label: 'Fazer uma reserva',
          onPressed: () => context.go(AppRoutes.quadras),
        ),
      ],
    );
  }
}

int _porHorario(Reserva a, Reserva b) {
  final porData = a.horario.data.compareTo(b.horario.data);
  return porData != 0 ? porData : a.horario.hora.compareTo(b.horario.hora);
}

class _CartaoReserva extends StatelessWidget {
  const _CartaoReserva({required this.reserva, this.passada = false});

  final Reserva reserva;
  final bool passada;

  @override
  Widget build(BuildContext context) {
    final quadra = reserva.horario.quadra;
    final espaco = quadra.nomeEspaco.isEmpty ? '' : ' · ${quadra.nomeEspaco}';
    return Padding(
      key: Key('minha-reserva-${reserva.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Opacity(
        opacity: passada ? 0.6 : 1,
        child: CaixaDestaque(
          titulo: '${quadra.nome}$espaco',
          texto: '${textoHorario(reserva.horario)}\n${reserva.nomeCliente}',
        ),
      ),
    );
  }
}

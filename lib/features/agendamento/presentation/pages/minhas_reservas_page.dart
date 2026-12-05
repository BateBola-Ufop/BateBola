import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/agendamento_repositorio.dart';
import '../../data/reservas_do_aparelho.dart';
import '../../domain/reserva.dart';
import '../widgets/caixa_destaque.dart';

/// Código: 6 caracteres do alfabeto da reserva (sem 0/O, 1/I/L).
String? validarCodigoReserva(String? valor) {
  final codigo = normalizarCodigoReserva(valor ?? '');
  if (codigo.isEmpty) return 'Informe o código da reserva';
  if (codigo.length != 6) return 'O código tem 6 caracteres';
  return null;
}

/// Minhas reservas (mudança #121): as reservas feitas neste aparelho e a
/// busca por telefone + código, que funciona em qualquer aparelho, sem login.
class MinhasReservasPage extends StatefulWidget {
  const MinhasReservasPage({super.key});

  @override
  State<MinhasReservasPage> createState() => _MinhasReservasPageState();
}

class _MinhasReservasPageState extends State<MinhasReservasPage> {
  final _form = GlobalKey<FormState>();
  final _telefone = TextEditingController();
  final _codigo = TextEditingController();

  late List<Reserva> _doAparelho = ReservasDoAparelho.listar();
  bool _buscando = false;
  String? _erro;

  @override
  void dispose() {
    _telefone.dispose();
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _buscando = true;
      _erro = null;
    });

    String? erro;
    try {
      final reserva = await AgendamentoRepositorio.atual.consultarReserva(
        telefone: Validators.onlyDigits(_telefone.text),
        codigo: _codigo.text,
      );
      if (reserva == null) {
        erro = 'Nenhuma reserva com esse telefone e código. Confira os dados.';
      } else {
        ReservasDoAparelho.salvar(reserva);
        _codigo.clear();
      }
    } catch (_) {
      erro = 'Não foi possível buscar agora. Tente de novo em instantes.';
    }
    if (!mounted) return;
    setState(() {
      _buscando = false;
      _erro = erro;
      _doAparelho = ReservasDoAparelho.listar();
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

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Minhas reservas', style: text.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'As reservas feitas neste aparelho aparecem aqui. Em outro '
          'aparelho, busque com o telefone e o código da reserva.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_doAparelho.isEmpty)
          Text(
            'Nenhuma reserva neste aparelho ainda.',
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
        const SizedBox(height: AppSpacing.xl),
        Text('Buscar uma reserva', style: text.titleLarge),
        const SizedBox(height: AppSpacing.md),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPhoneField(
                key: const Key('busca-telefone'),
                label: 'Telefone usado na reserva',
                controller: _telefone,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                key: const Key('busca-codigo'),
                label: 'Código da reserva',
                hint: 'Ex.: K7M2QX',
                controller: _codigo,
                validator: validarCodigoReserva,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  LengthLimitingTextInputFormatter(6),
                ],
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
                child: Text(_buscando ? 'Buscando...' : 'Buscar reserva'),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppSecondaryButton(
                label: 'Fazer uma reserva',
                onPressed: () => context.go(AppRoutes.quadras),
              ),
            ],
          ),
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
          texto:
              '${textoHorario(reserva.horario)}\n'
              'Código ${reserva.codigo} · ${reserva.nomeCliente}',
        ),
      ),
    );
  }
}

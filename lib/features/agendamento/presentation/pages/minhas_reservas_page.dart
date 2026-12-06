import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../data/agendamento_repositorio.dart';
import '../../data/reservas_do_aparelho.dart';
import '../../domain/reserva.dart';
import '../widgets/caixa_destaque.dart';
import 'confirmacao_page.dart';

/// Minhas reservas (mudança #121): as reservas feitas neste aparelho e a
/// busca pelo telefone, que funciona em qualquer aparelho, sem login. A busca
/// mostra só as reservas de hoje em diante.
class MinhasReservasPage extends StatefulWidget {
  const MinhasReservasPage({super.key, this.telefoneInicial});

  final String? telefoneInicial;

  @override
  State<MinhasReservasPage> createState() => _MinhasReservasPageState();
}

class _MinhasReservasPageState extends State<MinhasReservasPage> {
  final _form = GlobalKey<FormState>();
  final _telefone = TextEditingController();

  late final List<Reserva> _doAparelho;

  /// Quem confirmou presença em cada reserva (id → nomes).
  final Map<String, List<String>> _convidados = {};

  /// Resultado da última busca; `null` enquanto não buscou.
  List<Reserva>? _encontradas;

  /// Jogos em que o telefone buscado é convidado.
  List<Reserva> _comoConvidado = const [];
  String _telefoneBuscado = '';
  bool _buscando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final telefoneInicial = widget.telefoneInicial;
    final reservas = ReservasDoAparelho.listar();
    _doAparelho = telefoneInicial == null
        ? reservas
        : reservas.where((r) => r.telefone == telefoneInicial).toList();
    if (telefoneInicial != null) {
      _consultar(telefoneInicial);
      return;
    }
    final hoje = AgendamentoRepositorio.atual.hoje();
    final telefones = {
      for (final r in _doAparelho)
        if (!r.horario.data.isBefore(hoje)) r.telefone,
    };
    for (final telefone in telefones) {
      _carregarConvidados(telefone);
    }
  }

  Future<void> _carregarConvidados(String telefone) async {
    try {
      final porReserva = await AgendamentoRepositorio.atual
          .convidadosDoTelefone(telefone);
      if (!mounted) return;
      setState(() => _convidados.addAll(porReserva));
    } catch (_) {
      // Sem a lista de convidados a tela continua útil; não mostra erro.
    }
  }

  @override
  void dispose() {
    _telefone.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await _consultar(Validators.onlyDigits(_telefone.text));
  }

  Future<void> _consultar(String telefone) async {
    setState(() {
      _buscando = true;
      _erro = null;
    });

    List<Reserva>? encontradas;
    var comoConvidado = const <Reserva>[];
    String? erro;
    try {
      final repositorio = AgendamentoRepositorio.atual;
      encontradas = await repositorio.consultarReservas(telefone: telefone);
      comoConvidado = await repositorio.reservasComoConvidado(telefone);
      await _carregarConvidados(telefone);
    } catch (_) {
      erro = 'Não foi possível buscar agora. Tente de novo em instantes.';
    }
    if (!mounted) return;
    setState(() {
      _buscando = false;
      _erro = erro;
      _encontradas = encontradas;
      _comoConvidado = comoConvidado;
      _telefoneBuscado = telefone;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final telefoneInicial = widget.telefoneInicial;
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
        if (telefoneInicial == null) ...[
          Text(
            'Informe o seu telefone para ver, em qualquer aparelho, as suas '
            'reservas e os jogos em que você confirmou presença por convite, '
            'de hoje em diante.',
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
                  label: 'Seu telefone',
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
                  child: Text(
                    _buscando ? 'Buscando...' : 'Ver minhas reservas',
                  ),
                ),
              ],
            ),
          ),
        ] else if (_buscando) ...[
          const SizedBox(height: AppSpacing.lg),
          const Text('Buscando seus jogos...'),
        ] else if (_erro != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(_erro!, key: const Key('erro-busca')),
          OutlinedButton(
            onPressed: () => _consultar(telefoneInicial),
            child: const Text('Tentar novamente'),
          ),
        ],
        if (encontradas != null) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Reservas de ${Formatters.phone(_telefoneBuscado)}',
            style: text.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (encontradas.isEmpty && _comoConvidado.isEmpty)
            Text(
              'Nenhuma reserva nem convite de hoje em diante para esse '
              'telefone.',
              key: const Key('nenhuma-encontrada'),
              style: text.bodyMedium,
            ),
          for (final r in encontradas)
            _CartaoReserva(reserva: r, convidados: _convidados[r.id]),
          if (_comoConvidado.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text('Jogos em que você foi convidado', style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final r in _comoConvidado) _CartaoConvite(reserva: r),
          ],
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
          for (final r in proximas)
            _CartaoReserva(reserva: r, convidados: _convidados[r.id]),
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
  const _CartaoReserva({
    required this.reserva,
    this.passada = false,
    this.convidados,
  });

  final Reserva reserva;
  final bool passada;

  /// Nomes de quem confirmou pelo convite; `null` se não carregou.
  final List<String>? convidados;

  Future<void> _copiarConvite(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: textoConvite(reserva)));
    if (!context.mounted) return;
    mostrarToast(
      context,
      titulo: 'Convite copiado',
      mensagem: 'Cole o convite na conversa com quem vai jogar.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final quadra = reserva.horario.quadra;
    final espaco = quadra.nomeEspaco.isEmpty ? '' : ' · ${quadra.nomeEspaco}';
    final confirmados = convidados ?? const [];
    return Padding(
      key: Key('minha-reserva-${reserva.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Opacity(
        opacity: passada ? 0.6 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CaixaDestaque(
              titulo: '${quadra.nome}$espaco',
              texto: [
                textoHorario(reserva.horario),
                reserva.nomeCliente,
                if (confirmados.isNotEmpty)
                  'Confirmados: ${confirmados.join(', ')}',
              ].join('\n'),
            ),
            if (!passada && reserva.codigo.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: Key('copiar-convite-${reserva.id}'),
                  onPressed: () => _copiarConvite(context),
                  icon: const Icon(Icons.link, size: 18),
                  label: Text(
                    confirmados.isEmpty
                        ? 'Copiar convite'
                        : 'Copiar convite (${confirmados.length} '
                              '${confirmados.length == 1 ? 'confirmado' : 'confirmados'})',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Jogo em que a pessoa confirmou presença pelo convite de outra.
class _CartaoConvite extends StatelessWidget {
  const _CartaoConvite({required this.reserva});

  /// `nomeCliente` é o primeiro nome de quem reservou.
  final Reserva reserva;

  @override
  Widget build(BuildContext context) {
    final quadra = reserva.horario.quadra;
    final espaco = quadra.nomeEspaco.isEmpty ? '' : ' · ${quadra.nomeEspaco}';
    return Padding(
      key: Key('convite-${reserva.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaixaDestaque(
            titulo: '${quadra.nome}$espaco',
            texto:
                '${textoHorario(reserva.horario)}\n'
                'Convite de ${reserva.nomeCliente} · presença confirmada',
          ),
          if (reserva.codigo.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: Key('ver-convite-${reserva.id}'),
                onPressed: () =>
                    context.go(AppRoutes.conviteDaReserva(reserva.codigo)),
                icon: const Icon(Icons.groups_outlined, size: 18),
                label: const Text('Ver quem vai jogar'),
              ),
            ),
        ],
      ),
    );
  }
}

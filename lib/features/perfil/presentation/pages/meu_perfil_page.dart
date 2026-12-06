import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../agendamento/data/agendamento_repositorio.dart';
import '../../../agendamento/data/reservas_do_aparelho.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../../agendamento/presentation/pages/confirmacao_page.dart';

/// Quem abriu o "Meu perfil".
enum TipoPerfil { proprietario, jogador }

/// Jogo do histórico: a reserva e quem participou.
class JogoDoHistorico {
  const JogoDoHistorico({
    required this.reserva,
    this.amigos = const [],
    this.conviteDe,
  });

  final Reserva reserva;

  /// Nomes de quem aceitou o convite da reserva.
  final List<String> amigos;

  /// Primeiro nome de quem reservou, quando a pessoa entrou como convidada.
  final String? conviteDe;
}

/// "Meu perfil" (Figma 21): identificação à esquerda, "Editar perfil" à
/// direita e, para o jogador, "Seu histórico de jogos" com um cartão por
/// jogo e os amigos que aceitaram o convite.
///
/// Substitui a antiga tela "Minhas reservas": nos próximos jogos da pessoa,
/// o cartão tem "Copiar convite"; nos jogos em que ela foi convidada, "Ver
/// quem vai jogar".
///
/// A mesma tela serve ao proprietário, que não tem jogos: ele vê só os
/// dados da conta.
class MeuPerfilPage extends StatefulWidget {
  const MeuPerfilPage({
    super.key,
    required this.tipo,
    required this.nome,
    this.telefone,
    this.email,
    this.onSalvarNome,
  });

  final TipoPerfil tipo;

  /// Nome completo do jogador ou nome do espaço do proprietário.
  final String nome;

  /// Celular do jogador (só dígitos): é por ele que as reservas são achadas.
  final String? telefone;

  /// E-mail da conta do proprietário.
  final String? email;

  /// Grava o nome novo do jogador.
  final ValueChanged<String>? onSalvarNome;

  @override
  State<MeuPerfilPage> createState() => _MeuPerfilPageState();
}

class _MeuPerfilPageState extends State<MeuPerfilPage> {
  final _formulario = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.nome);
  late final _telefone = TextEditingController(
    text: Formatters.phone(widget.telefone ?? ''),
  );
  late final _email = TextEditingController(text: widget.email ?? '');

  List<JogoDoHistorico>? _jogos;
  bool _erroJogos = false;

  bool get _jogador => widget.tipo == TipoPerfil.jogador;
  bool get _alterado => _nome.text.trim() != widget.nome.trim();

  @override
  void initState() {
    super.initState();
    _nome.addListener(() => setState(() {}));
    final telefone = widget.telefone;
    if (_jogador && telefone != null) _carregarJogos(telefone);
  }

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    _email.dispose();
    super.dispose();
  }

  /// Junta as reservas guardadas neste aparelho (inclusive as que já
  /// passaram), as reservas do celular de hoje em diante e os jogos em que a
  /// pessoa entrou pelo convite de alguém. O mais recente vem primeiro.
  Future<void> _carregarJogos(String telefone) async {
    final repositorio = AgendamentoRepositorio.atual;
    final porId = <String, JogoDoHistorico>{};
    for (final reserva in ReservasDoAparelho.listar()) {
      if (reserva.telefone == telefone) {
        porId[reserva.id] = JogoDoHistorico(reserva: reserva);
      }
    }
    try {
      final minhas = await repositorio.consultarReservas(telefone: telefone);
      final comoConvidado = await repositorio.reservasComoConvidado(telefone);
      var amigos = const <String, List<String>>{};
      try {
        amigos = await repositorio.convidadosDoTelefone(telefone);
      } catch (_) {
        // Sem os convidados, os cartões aparecem sem os amigos.
      }
      for (final reserva in minhas) {
        porId[reserva.id] = JogoDoHistorico(reserva: reserva);
      }
      for (final MapEntry(key: id, value: jogo) in porId.entries.toList()) {
        porId[id] = JogoDoHistorico(
          reserva: jogo.reserva,
          amigos: amigos[id] ?? const [],
        );
      }
      for (final reserva in comoConvidado) {
        porId.putIfAbsent(
          reserva.id,
          () =>
              JogoDoHistorico(reserva: reserva, conviteDe: reserva.nomeCliente),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _erroJogos = true);
    }
    if (!mounted) return;
    final jogos = porId.values.toList()
      ..sort((a, b) {
        final porData = b.reserva.horario.data.compareTo(
          a.reserva.horario.data,
        );
        return porData != 0
            ? porData
            : b.reserva.horario.hora.compareTo(a.reserva.horario.hora);
      });
    setState(() => _jogos = jogos);
  }

  void _salvar() {
    if (!_formulario.currentState!.validate()) return;
    widget.onSalvarNome?.call(_nome.text.trim());
    mostrarToast(
      context,
      key: const Key('perfil-salvo'),
      titulo: 'Dados salvos',
      mensagem: 'Seu nome foi atualizado.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final larga = largura >= 900;
    final identificacao = _Identificacao(
      nome: _jogador ? _nome.text.trim() : widget.nome,
      linha: _jogador
          ? Formatters.phone(widget.telefone ?? '')
          : (widget.email ?? ''),
      jogos: _jogador ? _jogos?.length : null,
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.lg),
          if (larga)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 380, child: identificacao),
                const SizedBox(width: AppSpacing.xl),
                Expanded(child: _editarPerfil(context)),
              ],
            )
          else ...[
            identificacao,
            const SizedBox(height: AppSpacing.xl),
            _editarPerfil(context),
          ],
          if (_jogador) ...[
            const SizedBox(height: AppSpacing.xxl),
            _historico(context, largura),
          ],
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _editarPerfil(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final campos = _jogador
        ? [
            AppTextField(
              key: const Key('perfil-nome'),
              label: 'Nome completo',
              hint: 'Digite seu nome completo',
              controller: _nome,
              validator: Validators.nomeCompleto,
            ),
            AppTextField(
              key: const Key('perfil-telefone'),
              label: 'Número de telefone',
              hint: '',
              controller: _telefone,
              readOnly: true,
              helper: 'É por ele que encontramos suas reservas.',
            ),
          ]
        : [
            AppTextField(
              key: const Key('perfil-espaco'),
              label: 'Nome do espaço',
              hint: '',
              controller: _nome,
              readOnly: true,
              isRequired: false,
            ),
            AppTextField(
              key: const Key('perfil-email'),
              label: 'E-mail',
              hint: '',
              controller: _email,
              readOnly: true,
              isRequired: false,
            ),
          ];

    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Editar perfil',
            style: estilos.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, limites) => limites.maxWidth < 560
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      campos[0],
                      const SizedBox(height: AppSpacing.md),
                      campos[1],
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: campos[0]),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(child: campos[1]),
                    ],
                  ),
          ),
          if (_jogador) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FilledButton(
                  key: const Key('perfil-salvar'),
                  onPressed: _alterado ? _salvar : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(96, 44),
                  ),
                  child: const Text('Salvar'),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Para mudar esses dados, fale com o suporte pelo Fale conosco.',
              style: estilos.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _historico(BuildContext context, double largura) {
    final estilos = Theme.of(context).textTheme;
    final hoje = AgendamentoRepositorio.atual.hoje();
    final jogos = _jogos;
    final quantidade = jogos?.length ?? 0;

    final Widget corpo;
    if (jogos == null && !_erroJogos) {
      corpo = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (jogos == null || jogos.isEmpty) {
      corpo = Column(
        key: const Key('historico-vazio'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _erroJogos
                ? 'Não foi possível carregar seus jogos agora.'
                : 'Você ainda não tem jogos por aqui.',
            style: estilos.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: () => context.go(AppRoutes.quadras),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            child: const Text('Reservar uma quadra'),
          ),
        ],
      );
    } else {
      corpo = LayoutBuilder(
        builder: (context, limites) {
          final colunas = (limites.maxWidth / 300).floor().clamp(1, 4);
          final larguraCartao =
              (limites.maxWidth - AppSpacing.lg * (colunas - 1)) / colunas;
          return Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.lg,
            children: [
              for (final jogo in jogos)
                SizedBox(
                  width: larguraCartao,
                  child: CartaoJogo(
                    jogo: jogo,
                    passado: jogo.reserva.horario.data.isBefore(hoje),
                  ),
                ),
            ],
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: 'Seu histórico de jogos',
            style: estilos.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            children: [
              if (jogos != null)
                TextSpan(
                  text: '  ${quantidade == 1 ? '1 jogo' : '$quantidade jogos'}',
                  style: estilos.titleLarge?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          key: const Key('titulo-historico'),
        ),
        const SizedBox(height: AppSpacing.lg),
        corpo,
      ],
    );
  }
}

/// Avatar com a inicial, o número de jogos, o nome e o telefone ou e-mail.
class _Identificacao extends StatelessWidget {
  const _Identificacao({
    required this.nome,
    required this.linha,
    required this.jogos,
  });

  final String nome;
  final String linha;

  /// Quantidade de jogos; `null` esconde o número (proprietário ou
  /// carregando).
  final int? jogos;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final jogos = this.jogos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Avatar(nome: nome, raio: 50),
            if (jogos != null) ...[
              const SizedBox(width: AppSpacing.xl),
              Column(
                key: const Key('perfil-jogos'),
                children: [
                  Text('Jogos', style: estilos.bodyMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    jogos.toString().padLeft(2, '0'),
                    style: estilos.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          nome,
          key: const Key('perfil-nome-exibido'),
          style: estilos.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (linha.isNotEmpty)
          Text(
            linha,
            style: estilos.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

/// Círculo com a inicial do nome.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.nome, this.raio = 16});

  final String nome;
  final double raio;

  @override
  Widget build(BuildContext context) {
    final texto = nome.trim();
    return CircleAvatar(
      radius: raio,
      backgroundColor: AppColors.secondary,
      foregroundColor: AppColors.onPrimary,
      child: texto.isEmpty
          ? Icon(Icons.person_outline, size: raio)
          : Text(
              texto.characters.first.toUpperCase(),
              style: TextStyle(fontSize: raio * 0.96),
            ),
    );
  }
}

/// Cartão de um jogo do histórico (Figma): foto da quadra, nome do espaço,
/// bairro e cidade, data e os amigos que aceitaram o convite.
class CartaoJogo extends StatelessWidget {
  const CartaoJogo({super.key, required this.jogo, this.passado = false});

  final JogoDoHistorico jogo;

  /// O jogo já aconteceu: não tem mais convite para copiar.
  final bool passado;

  Future<void> _copiarConvite(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: textoConvite(jogo.reserva)));
    if (!context.mounted) return;
    mostrarToast(
      context,
      titulo: 'Convite copiado',
      mensagem: 'Cole o convite na conversa com quem vai jogar.',
    );
  }

  /// Avatares mostrados antes de "+N".
  static const _maximoAvatares = 4;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final reserva = jogo.reserva;
    final quadra = reserva.horario.quadra;
    final endereco = quadra.endereco;
    final local = [
      if (endereco.bairro.isNotEmpty) endereco.bairro,
      if (endereco.localidade.isNotEmpty) endereco.localidade,
    ].join(', ');
    final amigos = jogo.amigos;
    final conviteDe = jogo.conviteDe;

    return Column(
      key: ValueKey('jogo-${reserva.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          child: AspectRatio(
            aspectRatio: 300 / 230,
            child: FotoDaQuadra(url: quadra.fotoUrl),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          quadra.nomeEspaco.isEmpty ? quadra.nome : quadra.nomeEspaco,
          style: estilos.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          [
            if (quadra.nomeEspaco.isNotEmpty) quadra.nome,
            if (local.isNotEmpty) local,
          ].join(' · '),
          style: estilos.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                '${Formatters.date(reserva.horario.data)} · '
                '${reserva.horario.rotulo}',
                style: estilos.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (conviteDe != null)
          Text(
            'Você foi pelo convite de $conviteDe',
            key: ValueKey('jogo-convite-${reserva.id}'),
            style: estilos.bodyMedium?.copyWith(color: AppColors.textSecondary),
          )
        else
          Row(
            key: ValueKey('jogo-amigos-${reserva.id}'),
            children: [
              if (amigos.isNotEmpty) ...[
                _AvataresAmigos(nomes: amigos, maximo: _maximoAvatares),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Text(
                  switch (amigos.length) {
                    0 => 'Nenhum amigo aceitou o convite ainda',
                    1 => '1 amigo tenista participou',
                    final n => '$n amigos tenistas participaram',
                  },
                  style: estilos.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        if (reserva.codigo.isNotEmpty)
          if (conviteDe != null)
            TextButton.icon(
              key: ValueKey('ver-convite-${reserva.id}'),
              onPressed: () =>
                  context.go(AppRoutes.conviteDaReserva(reserva.codigo)),
              icon: const Icon(Icons.groups_outlined, size: 18),
              label: const Text('Ver quem vai jogar'),
            )
          else if (!passado)
            TextButton.icon(
              key: ValueKey('copiar-convite-${reserva.id}'),
              onPressed: () => _copiarConvite(context),
              icon: const Icon(Icons.link, size: 18),
              label: const Text('Copiar convite'),
            ),
      ],
    );
  }
}

/// Avatares dos amigos, um pouco sobrepostos, com "+N" se passar do máximo.
class _AvataresAmigos extends StatelessWidget {
  const _AvataresAmigos({required this.nomes, required this.maximo});

  final List<String> nomes;
  final int maximo;

  @override
  Widget build(BuildContext context) {
    final visiveis = nomes.take(maximo).toList();
    final resto = nomes.length - visiveis.length;
    final total = visiveis.length + (resto > 0 ? 1 : 0);
    const passo = 24.0;
    return SizedBox(
      width: passo * (total - 1) + 32,
      height: 32,
      child: Stack(
        children: [
          for (var i = 0; i < visiveis.length; i++)
            Positioned(
              left: passo * i,
              child: Tooltip(
                message: visiveis[i],
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.background,
                  ),
                  padding: const EdgeInsets.all(1.5),
                  child: Avatar(nome: visiveis[i], raio: 14.5),
                ),
              ),
            ),
          if (resto > 0)
            Positioned(
              left: passo * visiveis.length,
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primaryLight,
                foregroundColor: AppColors.primaryDark,
                child: Text('+$resto', style: const TextStyle(fontSize: 12)),
              ),
            ),
        ],
      ),
    );
  }
}

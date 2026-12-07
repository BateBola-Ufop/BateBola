import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../auth/data/autenticacao.dart';
import 'meu_perfil_page.dart';

/// "Meu perfil" do proprietário (Figma P25): cartão de identidade, "Dados
/// pessoais", "Meu espaço" e "Seu histórico de jogos".
///
/// Nome completo e telefone são salvos juntos; o nome do espaço é salvo à
/// parte e aparece nos anúncios das quadras do dono. O histórico usa o
/// telefone da conta, como no perfil do jogador.
class PerfilProprietarioPage extends StatefulWidget {
  const PerfilProprietarioPage({super.key, required this.autenticacao});

  final Autenticacao autenticacao;

  @override
  State<PerfilProprietarioPage> createState() => _PerfilProprietarioPageState();
}

class _PerfilProprietarioPageState extends State<PerfilProprietarioPage> {
  /// Largura mínima do desktop: duas colunas no topo e três no histórico.
  static const _larguraDesktop = 900.0;

  final _formDados = GlobalKey<FormState>();
  final _formEspaco = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();
  final _espaco = TextEditingController();
  late final _email = TextEditingController(
    text: widget.autenticacao.email ?? '',
  );

  PerfilProprietario? _perfil;
  bool _erroPerfil = false;
  bool _salvandoDados = false;
  bool _salvandoEspaco = false;

  List<JogoDoHistorico>? _jogos;
  bool _erroJogos = false;

  @override
  void initState() {
    super.initState();
    _carregarPerfil();
  }

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    _espaco.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _carregarPerfil() async {
    setState(() => _erroPerfil = false);
    try {
      final perfil = await widget.autenticacao.carregarPerfil();
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _nome.text = perfil.nomeCompleto;
        _telefone.text = Formatters.phone(perfil.telefone);
        _espaco.text = perfil.nomeEspaco;
      });
      _carregarJogos(perfil.telefone);
    } catch (_) {
      if (mounted) setState(() => _erroPerfil = true);
    }
  }

  Future<void> _carregarJogos(String telefone) async {
    if (telefone.isEmpty) {
      setState(() {
        _jogos = const [];
        _erroJogos = false;
      });
      return;
    }
    setState(() => _jogos = null);
    final historico = await carregarHistoricoDeJogos(telefone);
    if (!mounted) return;
    setState(() {
      _jogos = historico.jogos;
      _erroJogos = historico.erro;
    });
  }

  Future<void> _salvarDados() async {
    if (!_formDados.currentState!.validate()) return;
    final perfil = _perfil!;
    final nome = _nome.text.trim();
    final telefone = Validators.onlyDigits(_telefone.text);
    setState(() => _salvandoDados = true);
    try {
      await widget.autenticacao.salvarPerfil(
        nomeCompleto: nome,
        telefone: telefone,
      );
      if (!mounted) return;
      final telefoneMudou = telefone != perfil.telefone;
      setState(() {
        _perfil = perfil.copiaCom(nomeCompleto: nome, telefone: telefone);
        _salvandoDados = false;
      });
      mostrarToast(
        context,
        key: const Key('perfil-salvo'),
        titulo: 'Perfil salvo',
        mensagem: 'Seu nome e telefone foram atualizados.',
      );
      if (telefoneMudou) _carregarJogos(telefone);
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvandoDados = false);
      mostrarToast(
        context,
        tipo: TipoToast.erro,
        titulo: 'Não foi possível salvar',
        mensagem: 'Confira a conexão e tente de novo.',
      );
    }
  }

  Future<void> _salvarEspaco() async {
    if (!_formEspaco.currentState!.validate()) return;
    final perfil = _perfil!;
    final nome = _espaco.text.trim();
    setState(() => _salvandoEspaco = true);
    try {
      await widget.autenticacao.salvarNomeEspaco(nome);
      if (!mounted) return;
      setState(() {
        _perfil = perfil.copiaCom(nomeEspaco: nome);
        _salvandoEspaco = false;
      });
      mostrarToast(
        context,
        key: const Key('espaco-salvo'),
        titulo: 'Nome do espaço salvo',
        mensagem: 'O novo nome aparece nos anúncios das suas quadras.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvandoEspaco = false);
      mostrarToast(
        context,
        tipo: TipoToast.erro,
        titulo: 'Não foi possível salvar',
        mensagem: 'Confira a conexão e tente de novo.',
      );
    }
  }

  /// Copia o convite para conhecer o espaço, só com dados públicos: o nome do
  /// espaço e o link da lista de quadras. O app ainda não tem um endereço
  /// público de perfil.
  Future<void> _compartilhar(String espaco) async {
    final link = AppRoutes.linkPublico(AppRoutes.quadras);
    final texto = espaco.isEmpty
        ? 'Reserve quadras de tênis no Bate-Bola: $link'
        : 'Conheça as quadras do $espaco no Bate-Bola: $link';
    await Clipboard.setData(ClipboardData(text: texto));
    if (!mounted) return;
    mostrarToast(
      context,
      key: const Key('perfil-compartilhado'),
      titulo: 'Link copiado',
      mensagem: 'Cole na conversa para compartilhar.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final perfil = _perfil;
    final Widget corpo;
    if (perfil == null) {
      corpo = _erroPerfil
          ? Column(
              key: const Key('perfil-erro'),
              children: [
                const Text('Não foi possível carregar seu perfil agora.'),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(
                  onPressed: _carregarPerfil,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  child: const Text('Tentar de novo'),
                ),
              ],
            )
          : const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            );
    } else {
      corpo = _conteudo(context, perfil);
    }

    return PageBody(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Meu perfil',
                style: AppTypography.pageTitle.copyWith(
                  fontSize: 34,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              corpo,
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _conteudo(BuildContext context, PerfilProprietario perfil) {
    final largura = MediaQuery.sizeOf(context).width;
    final larga = largura >= _larguraDesktop;
    final nomeExibido = perfil.nomeCompleto.isNotEmpty
        ? perfil.nomeCompleto
        : (perfil.nomeEspaco.isNotEmpty ? perfil.nomeEspaco : 'Minha conta');
    final identidade = _CartaoIdentidade(
      nome: nomeExibido,
      jogos: _jogos?.length ?? 0,
      onCompartilhar: () => _compartilhar(perfil.nomeEspaco),
    );
    final direita = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _dadosPessoais(context),
        const SizedBox(height: AppSpacing.lg),
        _meuEspaco(context),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (larga)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 320, child: identidade),
              const SizedBox(width: AppSpacing.xl),
              Expanded(child: direita),
            ],
          )
        else ...[
          identidade,
          const SizedBox(height: AppSpacing.lg),
          direita,
        ],
        const SizedBox(height: AppSpacing.xl),
        _historico(context, larga: larga, largura: largura),
      ],
    );
  }

  Widget _dadosPessoais(BuildContext context) {
    return _Cartao(
      key: const Key('cartao-dados-pessoais'),
      child: Form(
        key: _formDados,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _TituloCartao('Dados pessoais'),
            const SizedBox(height: AppSpacing.md),
            _DuasColunas(
              esquerda: AppTextField(
                key: const Key('perfil-nome'),
                label: 'Nome completo',
                hint: 'Digite seu nome completo',
                controller: _nome,
                validator: Validators.nomeCompletoProprietario,
              ),
              direita: AppPhoneField(
                key: const Key('perfil-telefone'),
                label: 'Número de telefone',
                controller: _telefone,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _DuasColunas(
              esquerda: AppTextField(
                key: const Key('perfil-email'),
                label: 'E-mail',
                hint: '',
                controller: _email,
                readOnly: true,
                isRequired: false,
              ),
              direita: const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                key: const Key('salvar-perfil'),
                onPressed: _salvandoDados ? null : _salvarDados,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                child: const Text('Salvar perfil'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meuEspaco(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return _Cartao(
      key: const Key('cartao-meu-espaco'),
      child: Form(
        key: _formEspaco,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(child: _TituloCartao('Meu espaço')),
                TextButton(
                  key: const Key('minhas-quadras'),
                  onPressed: () => context.go(AppRoutes.proprietarioQuadras),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                    ),
                  ),
                  child: const Text('Minhas quadras'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, limites) {
                final campo = AppTextField(
                  key: const Key('perfil-espaco'),
                  label: 'Nome do espaço',
                  hint: 'Digite o nome do espaço',
                  controller: _espaco,
                  validator: (valor) => (valor ?? '').trim().length < 2
                      ? 'Informe o nome do espaço'
                      : null,
                );
                final botao = OutlinedButton(
                  key: const Key('salvar-espaco'),
                  onPressed: _salvandoEspaco ? null : _salvarEspaco,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  child: const Text('Salvar nome do espaço'),
                );
                if (limites.maxWidth < 560) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      campo,
                      const SizedBox(height: AppSpacing.md),
                      botao,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: campo),
                    const SizedBox(width: AppSpacing.md),
                    // Alinha o botão com o campo, abaixo do rótulo (20 + 8).
                    Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: botao,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'O nome do espaço aparece nos anúncios das suas quadras.',
              style: estilos.bodySmall?.copyWith(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historico(
    BuildContext context, {
    required bool larga,
    required double largura,
  }) {
    final estilos = Theme.of(context).textTheme;
    final jogos = _jogos;

    final Widget corpo;
    if (jogos == null) {
      corpo = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (jogos.isEmpty) {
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
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: const Text('Reservar uma quadra'),
          ),
        ],
      );
    } else {
      corpo = LayoutBuilder(
        builder: (context, limites) {
          final colunas = limites.maxWidth >= 840
              ? 3
              : (limites.maxWidth >= 560 ? 2 : 1);
          final larguraCartao =
              (limites.maxWidth - AppSpacing.md * (colunas - 1)) / colunas;
          return Wrap(
            key: const Key('historico-grade'),
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              for (final jogo in jogos)
                SizedBox(
                  width: larguraCartao,
                  child: _CartaoJogoPerfil(jogo: jogo),
                ),
            ],
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Seu histórico de jogos',
          key: const Key('titulo-historico'),
          style: estilos.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        corpo,
      ],
    );
  }
}

/// Cartão com contorno e cantos do Figma.
class _Cartao extends StatelessWidget {
  const _Cartao({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: child,
    );
  }
}

class _TituloCartao extends StatelessWidget {
  const _TituloCartao(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontSize: 22, height: 1.45, fontWeight: FontWeight.w700),
    );
  }
}

/// Dois campos lado a lado; em espaço estreito, um embaixo do outro.
class _DuasColunas extends StatelessWidget {
  const _DuasColunas({required this.esquerda, required this.direita});

  final Widget esquerda;
  final Widget direita;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        if (limites.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              esquerda,
              if (direita is! SizedBox) ...[
                const SizedBox(height: AppSpacing.md),
                direita,
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: esquerda),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: direita),
          ],
        );
      },
    );
  }
}

/// Avatar, quadro "Jogos", nome, etiqueta "Proprietário" e "Compartilhar
/// perfil". O app ainda não tem nome de usuário, então a linha "@usuário" do
/// Figma não aparece.
class _CartaoIdentidade extends StatelessWidget {
  const _CartaoIdentidade({
    required this.nome,
    required this.jogos,
    required this.onCompartilhar,
  });

  final String nome;
  final int jogos;
  final VoidCallback onCompartilhar;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    return _Cartao(
      key: const Key('cartao-identidade'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(nome: nome, raio: 50),
              Container(
                key: const Key('perfil-jogos'),
                width: 80,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jogos',
                      style: estilos.bodyMedium?.copyWith(
                        fontSize: 14,
                        height: 20 / 14,
                        color: AppColors.textStrong,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      jogos.toString().padLeft(2, '0'),
                      style: estilos.titleLarge?.copyWith(
                        fontSize: 24,
                        height: 34 / 24,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textStrong,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            nome,
            key: const Key('perfil-nome-exibido'),
            style: estilos.headlineSmall?.copyWith(
              fontSize: 24,
              height: 1.45,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: const Color(0x1A0086FF),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Text(
                'Proprietário',
                style: estilos.bodyMedium?.copyWith(
                  fontSize: 14,
                  height: 20 / 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            key: const Key('compartilhar-perfil'),
            onPressed: onCompartilhar,
            icon: const Icon(Icons.share_outlined, size: 20),
            label: const Text('Compartilhar perfil'),
          ),
        ],
      ),
    );
  }
}

/// Cartão de jogo do histórico (Figma P25): foto, local, data e os amigos
/// que participaram.
class _CartaoJogoPerfil extends StatelessWidget {
  const _CartaoJogoPerfil({required this.jogo});

  final JogoDoHistorico jogo;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final reserva = jogo.reserva;
    final quadra = reserva.horario.quadra;
    final endereco = quadra.endereco;
    final cidade = [if (endereco.localidade.isNotEmpty) endereco.localidade]
        .join();
    final local = [
      if (endereco.bairro.isNotEmpty) endereco.bairro,
      if (cidade.isNotEmpty) cidade,
    ].join(', ');
    final amigos = jogo.amigos;
    final conviteDe = jogo.conviteDe;

    return _Cartao(
      key: ValueKey('jogo-${reserva.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            child: SizedBox(
              height: 244,
              width: double.infinity,
              child: FotoDaQuadra(url: quadra.fotoUrl),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            quadra.nomeEspaco.isEmpty ? quadra.nome : quadra.nomeEspaco,
            style: estilos.titleMedium?.copyWith(
              fontSize: 18,
              height: 28 / 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            [
              if (quadra.nomeEspaco.isNotEmpty) quadra.nome,
              if (local.isNotEmpty) local,
            ].join(' · '),
            style: estilos.bodyLarge?.copyWith(fontSize: 16, height: 24 / 16),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 20,
                color: AppColors.textHint,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                Formatters.date(reserva.horario.data),
                style: estilos.bodyMedium?.copyWith(
                  fontSize: 14,
                  height: 20 / 14,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (conviteDe != null)
            Text(
              'Você foi pelo convite de $conviteDe',
              key: ValueKey('jogo-convite-${reserva.id}'),
              style: estilos.bodyMedium?.copyWith(
                fontSize: 14,
                color: AppColors.textHint,
              ),
            )
          else
            Row(
              key: ValueKey('jogo-amigos-${reserva.id}'),
              children: [
                if (amigos.isNotEmpty) ...[
                  AvataresAmigos(nomes: amigos, maximo: 4),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Text(
                    switch (amigos.length) {
                      0 => 'Nenhum amigo participou ainda',
                      1 => '1 amigo tenista participou',
                      final n => '$n amigos tenistas participaram',
                    },
                    style: estilos.bodyMedium?.copyWith(
                      fontSize: 14,
                      height: 20 / 14,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

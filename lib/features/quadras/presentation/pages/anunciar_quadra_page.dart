import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/breakpoints.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/breadcrumb.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../data/quadras_repositorio.dart';
import '../widgets/campo_foto.dart';
import '../widgets/campos_endereco.dart';
import '../widgets/editor_janelas.dart';

/// Etapas do anúncio, na ordem do Figma.
enum EtapaAnuncio {
  dados('Sua quadra'),
  localizacao('Localização'),
  fotos('Fotos'),
  funcionamento('Funcionamento'),
  revisao('Revisão');

  const EtapaAnuncio(this.titulo);

  final String titulo;
}

/// Regra de reserva mostrada na revisão (a mesma do banco: 1 hora por
/// horário e até 2 horários por dia para o mesmo telefone).
const regraDasReservas = '1 hora por reserva · até 2 por dia por telefone';

/// "Anunciar minha quadra" (T21, T23; Figma P03 a P07): cadastra a quadra em
/// etapas, com nome e descrição, foto, horários de funcionamento e revisão.
class AnunciarQuadraPage extends StatefulWidget {
  const AnunciarQuadraPage({super.key});

  @override
  State<AnunciarQuadraPage> createState() => _AnunciarQuadraPageState();
}

class _AnunciarQuadraPageState extends State<AnunciarQuadraPage> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _formEndereco = GlobalKey<FormState>();
  final _endereco = ControlesEndereco();
  final _foto = EstadoFoto();
  final List<(int, int)?> _janelas = List<(int, int)?>.filled(7, null);

  EtapaAnuncio _etapa = EtapaAnuncio.dados;

  /// Etapas já preenchidas (podem ser abertas pela lista ao lado).
  final _concluidas = <EtapaAnuncio>{};

  bool _faltaNome = false;
  bool _faltaEndereco = false;
  String? _erroNome;
  String? _erroJanelas;
  String? _erroPublicar;
  bool _publicando = false;

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _endereco.dispose();
    super.dispose();
  }

  /// Início da página: ao trocar de etapa, a tela volta para o topo.
  final _topo = GlobalKey();

  void _irPara(EtapaAnuncio etapa) {
    setState(() => _etapa = etapa);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _topo.currentContext;
      if (contexto != null && contexto.mounted) {
        Scrollable.ensureVisible(contexto);
      }
    });
  }

  void _continuar() {
    switch (_etapa) {
      case EtapaAnuncio.dados:
        final valido = _formKey.currentState!.validate();
        setState(() => _faltaNome = !valido);
        if (!valido) return;
      case EtapaAnuncio.localizacao:
        final valido = _formEndereco.currentState!.validate();
        setState(() => _faltaEndereco = !valido);
        if (!valido) return;
      case EtapaAnuncio.funcionamento:
        final erro = validarJanelas(_janelas);
        setState(() => _erroJanelas = erro);
        if (erro != null) return;
      case EtapaAnuncio.fotos:
      case EtapaAnuncio.revisao:
        break;
    }
    _concluidas.add(_etapa);
    if (_etapa == EtapaAnuncio.revisao) {
      _publicar();
    } else {
      _irPara(EtapaAnuncio.values[_etapa.index + 1]);
    }
  }

  void _voltar() {
    if (_etapa == EtapaAnuncio.dados) {
      context.go(AppRoutes.proprietarioQuadras);
    } else {
      _irPara(EtapaAnuncio.values[_etapa.index - 1]);
    }
  }

  Future<void> _publicar() async {
    setState(() {
      _publicando = true;
      _erroPublicar = null;
    });
    try {
      final id = await QuadrasRepositorio.atual.cadastrar(
        nome: _nome.text.trim(),
        descricao: _descricao.text.trim(),
        janelas: janelasDoEditor(_janelas),
        foto: _foto.nova,
        endereco: _endereco.valor,
      );
      if (!mounted) return;
      context.go(AppRoutes.resultadoDaQuadra(id, 'publicada'));
    } on NomeQuadraEmUsoException catch (erro) {
      if (!mounted) return;
      // Volta para a etapa do nome, com o erro no próprio campo.
      setState(() {
        _publicando = false;
        _erroNome = erro.mensagem;
        _etapa = EtapaAnuncio.dados;
      });
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _formKey.currentState?.validate(),
      );
    } on EnderecoQuadraSchemaAusenteException catch (erro) {
      if (!mounted) return;
      setState(() {
        _publicando = false;
        _erroPublicar = erro.mensagem;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _publicando = false;
        _erroPublicar = 'Não foi possível publicar a quadra. Tente de novo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final largura = MediaQuery.sizeOf(context).width;
    final comLista = largura >= Breakpoints.desktop;

    final conteudo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ETAPA ${_etapa.index + 1} DE ${EtapaAnuncio.values.length}',
          key: const Key('etapa-atual'),
          style: text.labelMedium?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _corpoDaEtapa(context),
        const SizedBox(height: AppSpacing.lg),
        if (_erroPublicar case final erro?) ...[
          CaixaInfo(titulo: 'Quadra não publicada', texto: erro, erro: true),
          const SizedBox(height: AppSpacing.md),
        ],
        _botoes(),
      ],
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Figma: "Anunciar quadra › <etapa atual>"; o primeiro item volta
          // para a primeira etapa.
          Breadcrumb(
            key: _topo,
            itens: [
              ItemBreadcrumb(
                'Anunciar quadra',
                onTap: _etapa == EtapaAnuncio.dados || _publicando
                    ? null
                    : () => _irPara(EtapaAnuncio.dados),
              ),
              ItemBreadcrumb(_etapa.titulo),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (comLista)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 230, child: _listaDeEtapas(context)),
                const SizedBox(width: AppSpacing.xxl),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: conteudo,
                  ),
                ),
              ],
            )
          else
            conteudo,
        ],
      ),
    );
  }

  Widget _listaDeEtapas(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final etapa in EtapaAnuncio.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Material(
              color: AppColors.primaryLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                side: etapa == _etapa
                    ? const BorderSide(color: AppColors.primary)
                    : BorderSide.none,
              ),
              child: InkWell(
                key: ValueKey('etapa-${etapa.name}'),
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                onTap: _concluidas.contains(etapa) && !_publicando
                    ? () => _irPara(etapa)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (etapa.index + 1).toString().padLeft(2, '0'),
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(etapa.titulo, style: text.titleLarge),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        etapa == _etapa
                            ? 'Você está nesta etapa'
                            : _concluidas.contains(etapa)
                            ? 'Concluída'
                            : 'Próxima etapa',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _corpoDaEtapa(BuildContext context) {
    return switch (_etapa) {
      EtapaAnuncio.dados => _etapaDados(),
      EtapaAnuncio.localizacao => _etapaLocalizacao(),
      EtapaAnuncio.fotos => _etapaFotos(),
      EtapaAnuncio.funcionamento => _etapaFuncionamento(context),
      EtapaAnuncio.revisao => _etapaRevisao(context),
    };
  }

  Widget _etapaDados() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TituloPagina(
            titulo: 'Vamos conhecer sua quadra',
            subtitulo:
                'Comece pelas informações que vão ajudar os jogadores a '
                'escolher seu espaço.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Nome da quadra',
            hint: 'Ex.: Quadra 2',
            controller: _nome,
            validator: (valor) {
              final erro = Validators.required(
                valor,
                message: 'Informe o nome da quadra',
              );
              if (erro != null) return erro;
              final emUso = _erroNome;
              _erroNome = null;
              return emUso;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Descrição',
            hint: 'Ex.: Piso rápido, coberta, com iluminação',
            helper:
                'Descreva o piso, a estrutura e o que torna sua quadra '
                'especial.',
            controller: _descricao,
            isRequired: false,
            maxLines: 4,
            minLines: 3,
            maxLength: 500,
            textInputAction: TextInputAction.newline,
          ),
          if (_faltaNome) ...[
            const SizedBox(height: AppSpacing.md),
            const CaixaInfo(
              key: Key('falta-nome'),
              titulo: 'Falta uma informação',
              texto:
                  'Preencha o nome da quadra. Os outros dados foram mantidos.',
              erro: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _etapaLocalizacao() {
    return Form(
      key: _formEndereco,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TituloPagina(
            titulo: 'Onde a quadra fica?',
            subtitulo:
                'Informe o endereço que os jogadores vão usar para chegar ao '
                'local.',
          ),
          const SizedBox(height: AppSpacing.lg),
          CamposEndereco(controles: _endereco),
          const SizedBox(height: AppSpacing.lg),
          if (_faltaEndereco)
            const CaixaInfo(
              key: Key('falta-endereco'),
              titulo: 'Faltam informações',
              texto:
                  'Preencha os campos destacados. Os outros dados foram '
                  'mantidos.',
              erro: true,
            )
          else
            const CaixaInfo(
              titulo: 'Facilite a chegada',
              texto:
                  'Confira o endereço antes de continuar. Ele será exibido '
                  'nas informações da quadra.',
            ),
        ],
      ),
    );
  }

  Widget _etapaFotos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloPagina(
          titulo: 'Mostre sua quadra aos jogadores',
          subtitulo:
              'Use uma foto nítida para apresentar o espaço e as condições de '
              'jogo.',
        ),
        const SizedBox(height: AppSpacing.lg),
        CampoFotoAnuncio(
          estado: _foto,
          onMudou: () => setState(() {}),
          habilitado: !_publicando,
        ),
        const SizedBox(height: AppSpacing.lg),
        const CaixaInfo(
          titulo: 'Uma boa primeira impressão',
          texto:
              'Mostre a quadra inteira, o piso e a iluminação. A foto será a '
              'capa do anúncio. Ela é opcional e pode ser trocada depois.',
        ),
      ],
    );
  }

  Widget _etapaFuncionamento(BuildContext context) {
    final fechados = [
      for (final dia in ordemDosDias)
        if (_janelas[dia] == null) diasDaSemana[dia],
    ];
    final erro = _erroJanelas;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloPagina(
          titulo: 'Quando sua quadra pode receber jogos?',
          subtitulo:
              'As reservas têm duração de 1 hora. Defina os dias e os '
              'horários de funcionamento.',
        ),
        const SizedBox(height: AppSpacing.lg),
        EditorJanelas(
          janelas: _janelas,
          onChanged: (dia, faixa) => setState(() {
            _janelas[dia] = faixa;
            _erroJanelas = null;
          }),
        ),
        if (erro != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(erro, style: const TextStyle(color: AppColors.required)),
        ],
        if (fechados.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          CaixaInfo(
            titulo: fechados.length == 7
                ? 'Todos os dias fechados'
                : '${fechados.join(', ')} · fechado',
            texto:
                'Os horários desses dias não serão oferecidos aos jogadores. '
                'Você pode mudar isso depois.',
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'As alterações de disponibilidade poderão ser feitas em Minhas '
          'quadras.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _etapaRevisao(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final descricao = _descricao.text.trim();
    final endereco = _endereco.valor;
    final local = endereco.localidade;

    final foto = ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      child: SizedBox(width: 240, height: 170, child: _foto.imagem()),
    );
    final resumo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const EtiquetaSituacao(texto: 'Pronta para publicar'),
        const SizedBox(height: AppSpacing.smd),
        Text(_nome.text.trim(), style: text.headlineMedium),
        if (local.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            local,
            key: const Key('local-revisao'),
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
        if (descricao.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            descricao,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloPagina(
          titulo: 'Tudo pronto para anunciar?',
          subtitulo:
              'Revise as informações. Você pode editar sua quadra depois de '
              'publicar.',
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.md,
          children: [
            foto,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: resumo,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        CartaoContorno(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RotuloValor(
                key: const Key('endereco-revisao'),
                rotulo: 'Endereço',
                valor: endereco.completo,
              ),
              RotuloValor(
                rotulo: 'Funcionamento',
                valor: resumoFuncionamento(_janelas),
              ),
              const RotuloValor(rotulo: 'Reservas', valor: regraDasReservas),
              TextButton(
                key: const Key('editar-informacoes'),
                onPressed: _publicando
                    ? null
                    : () => _irPara(EtapaAnuncio.dados),
                child: const Text('Editar informações'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const CaixaInfo(
          titulo: 'Sua quadra ficará disponível',
          texto:
              'Ao publicar, os jogadores poderão consultar os horários e '
              'reservar sem criar conta.',
        ),
      ],
    );
  }

  Widget _botoes() {
    final ultima = _etapa == EtapaAnuncio.revisao;
    return Row(
      children: [
        TextButton(
          key: const Key('voltar-etapa'),
          onPressed: _publicando ? null : _voltar,
          child: const Text('Voltar'),
        ),
        const Spacer(),
        Flexible(
          child: FilledButton(
            key: Key(ultima ? 'publicar' : 'continuar'),
            style: estiloPrincipalCompacto,
            onPressed: _publicando ? null : _continuar,
            child: Text(
              ultima
                  ? (_publicando ? 'Publicando...' : 'Publicar quadra')
                  : 'Continuar',
            ),
          ),
        ),
      ],
    );
  }
}

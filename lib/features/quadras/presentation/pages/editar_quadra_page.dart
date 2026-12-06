import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/calendario_suspenso.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../data/quadras_repositorio.dart';
import '../../domain/quadra.dart';
import '../widgets/campo_foto.dart';
import '../widgets/campos_endereco.dart';
import '../widgets/editor_janelas.dart';
import '../widgets/quadra_carregada.dart';

/// Edita os dados, a foto, os horários e as datas bloqueadas da quadra.
class EditarQuadraPage extends StatelessWidget {
  const EditarQuadraPage({super.key, required this.quadraId});

  final String quadraId;

  @override
  Widget build(BuildContext context) {
    return QuadraCarregada(
      quadraId: quadraId,
      builder: (context, quadra) => _Formulario(quadra: quadra),
    );
  }
}

class _Formulario extends StatefulWidget {
  const _Formulario({required this.quadra});

  final Quadra quadra;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final _formKey = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.quadra.nome);
  late final _descricao = TextEditingController(text: widget.quadra.descricao);
  late final _rua = TextEditingController(text: widget.quadra.rua);
  late final _numero = TextEditingController(text: widget.quadra.numero);
  late final _complemento = TextEditingController(
    text: widget.quadra.complemento,
  );
  late final _bairro = TextEditingController(text: widget.quadra.bairro);
  late final _cidade = TextEditingController(text: widget.quadra.cidade);
  late final _uf = TextEditingController(text: widget.quadra.uf);
  late final _cep = TextEditingController(text: widget.quadra.cep);
  late final _foto = EstadoFoto(atual: widget.quadra.fotoUrl);
  late final List<(int, int)?> _janelas = janelasDaQuadra(widget.quadra);

  String? _erroNome;
  String? _erroSalvar;
  String? _erroJanelas;
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _rua.dispose();
    _numero.dispose();
    _complemento.dispose();
    _bairro.dispose();
    _cidade.dispose();
    _uf.dispose();
    _cep.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    setState(() => _erroJanelas = validarJanelas(_janelas));
    if (_erroJanelas != null || !_formKey.currentState!.validate()) return;

    setState(() {
      _salvando = true;
      _erroSalvar = null;
    });
    try {
      await QuadrasRepositorio.atual.editar(
        id: widget.quadra.id,
        nome: _nome.text.trim(),
        descricao: _descricao.text.trim(),
        janelas: janelasDoEditor(_janelas),
        foto: _foto.nova,
        removerFoto: _foto.remover,
        rua: _rua.text,
        numero: _numero.text,
        complemento: _complemento.text,
        bairro: _bairro.text,
        cidade: _cidade.text,
        uf: _uf.text,
        cep: _cep.text,
      );
    } on NomeQuadraEmUsoException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erroNome = erro.mensagem;
        _salvando = false;
      });
      _formKey.currentState!.validate();
      return;
    } on EnderecoQuadraSchemaAusenteException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erroSalvar = erro.mensagem;
        _salvando = false;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erroSalvar = 'Não foi possível salvar as alterações. Tente de novo.';
        _salvando = false;
      });
      return;
    }
    if (!mounted) return;
    context.go(AppRoutes.resultadoDaQuadra(widget.quadra.id, 'salva'));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fechados = [
      for (final dia in ordemDosDias)
        if (_janelas[dia] == null) diasDaSemana[dia],
    ];
    final formulario = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              return _erroNome;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Descrição',
            hint: 'Ex.: Piso rápido, coberta, com iluminação',
            controller: _descricao,
            isRequired: false,
            maxLines: 4,
            minLines: 3,
            maxLength: 500,
            textInputAction: TextInputAction.newline,
          ),
          const SizedBox(height: AppSpacing.md),
          CamposEndereco(
            rua: _rua,
            numero: _numero,
            complemento: _complemento,
            bairro: _bairro,
            cidade: _cidade,
            uf: _uf,
            cep: _cep,
          ),
        ],
      ),
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloPagina(titulo: 'Editar quadra', subtitulo: widget.quadra.nome),
          const SizedBox(height: AppSpacing.lg),
          DuasColunas(
            flexEsquerda: 3,
            flexDireita: 2,
            esquerda: formulario,
            direita: CartaoFotoEdicao(
              estado: _foto,
              onMudou: () => setState(() {}),
              habilitado: !_salvando,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Horários de funcionamento', style: text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          EditorJanelas(
            janelas: _janelas,
            onChanged: (dia, faixa) => setState(() {
              _janelas[dia] = faixa;
              _erroJanelas = null;
            }),
          ),
          if (fechados.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            CaixaInfo(
              titulo: fechados.length == 7
                  ? 'Todos os dias fechados'
                  : '${fechados.join(', ')} · fechado',
              texto: 'Nenhum horário disponível para reserva nesse dia.',
            ),
          ],
          if (_erroJanelas case final erro?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              erro,
              key: const Key('erro-horarios'),
              style: const TextStyle(color: AppColors.required),
            ),
          ],
          if (_erroSalvar case final erro?) ...[
            const SizedBox(height: AppSpacing.md),
            CaixaInfo(titulo: 'Alterações não salvas', texto: erro, erro: true),
          ],
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              TextButton(
                key: const Key('cancelar'),
                onPressed: _salvando
                    ? null
                    : () => context.go(AppRoutes.proprietarioQuadras),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                key: const Key('salvar'),
                style: estiloPrincipalCompacto,
                onPressed: _salvando ? null : _salvar,
                child: Text(_salvando ? 'Salvando...' : 'Salvar alterações'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          _GerenciadorDatasBloqueadas(quadraId: widget.quadra.id),
        ],
      ),
    );
  }
}

class _GerenciadorDatasBloqueadas extends StatefulWidget {
  const _GerenciadorDatasBloqueadas({required this.quadraId});

  final String quadraId;

  @override
  State<_GerenciadorDatasBloqueadas> createState() =>
      _GerenciadorDatasBloqueadasState();
}

class _GerenciadorDatasBloqueadasState
    extends State<_GerenciadorDatasBloqueadas> {
  late Future<List<DateTime>> _datasBloqueadas;
  bool _alterando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    _datasBloqueadas = QuadrasRepositorio.atual.datasBloqueadas(
      widget.quadraId,
    );
  }

  /// Escolhe a data no calendário do Figma, aberto logo abaixo do botão
  /// "Bloquear uma data" ([ancora]); a confirmação vem em seguida.
  Future<void> _bloquearData(BuildContext ancora) async {
    final hoje = hojeEmBrasilia();
    final data = await mostrarCalendario(
      ancora,
      selecionada: null,
      primeiro: hoje,
      ultimo: DateTime(hoje.year + 2, hoje.month, hoje.day),
    );
    if (data == null || !mounted) return;

    final List<DateTime> existentes;
    try {
      existentes = await _datasBloqueadas;
    } catch (_) {
      if (!mounted) return;
      _avisar('Não foi possível verificar as datas bloqueadas.');
      return;
    }
    if (!mounted) return;
    if (existentes.any(
      (existente) =>
          existente.year == data.year &&
          existente.month == data.month &&
          existente.day == data.day,
    )) {
      _avisar('Essa data já está bloqueada.');
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bloquear esta data?'),
        content: const Text(
          'A quadra não aparecerá para novas reservas nessa data. '
          'As reservas já realizadas serão mantidas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmar-bloqueio-data'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bloquear data'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _alterando = true);
    try {
      await QuadrasRepositorio.atual.bloquearData(
        quadraId: widget.quadraId,
        data: data,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _alterando = false);
      _avisar('Não foi possível bloquear a data.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _alterando = false;
      _carregar();
    });
  }

  Future<void> _desbloquearData(DateTime data) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Liberar esta data?'),
        content: const Text(
          'Novas reservas voltarão a ser permitidas. '
          'As reservas já realizadas serão mantidas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: Key('confirmar-liberacao-data:${Datas.iso(data)}'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Liberar data'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _alterando = true);
    try {
      await QuadrasRepositorio.atual.desbloquearData(
        quadraId: widget.quadraId,
        data: data,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _alterando = false);
      _avisar('Não foi possível liberar a data.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _alterando = false;
      _carregar();
    });
  }

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            Text('Datas bloqueadas', style: text.titleLarge),
            Builder(
              builder: (ancora) => OutlinedButton.icon(
                key: const Key('bloquear-data'),
                onPressed: _alterando ? null : () => _bloquearData(ancora),
                icon: const Icon(Icons.event_busy),
                label: const Text('Bloquear uma data'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'As reservas existentes são mantidas; o bloqueio impede apenas '
          'novas reservas.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        FutureBuilder<List<DateTime>>(
          future: _datasBloqueadas,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'Não foi possível carregar as datas bloqueadas.',
              );
            }
            if (!snapshot.hasData) {
              return const LinearProgressIndicator();
            }
            if (snapshot.data!.isEmpty) {
              return const Text('Nenhuma data bloqueada.');
            }
            return Column(
              children: [
                for (final data in snapshot.data!)
                  ListTile(
                    key: ValueKey('data-bloqueada:${Datas.iso(data)}'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_busy),
                    title: Text(Datas.diaPorExtensoComAno(data)),
                    trailing: IconButton(
                      key: Key('liberar-data:${Datas.iso(data)}'),
                      tooltip: 'Liberar data',
                      onPressed: _alterando
                          ? null
                          : () => _desbloquearData(data),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localizacao/servico_localizacao.dart';
import '../../../../core/widgets/app_alert_box.dart';
import '../../../../core/widgets/app_toast.dart';

/// Campo "Buscar por cidade ou estado..." do Figma (tela inicial e modal de
/// busca). Filtra pela cidade e pela UF que o proprietário informou.
class CampoLocal extends StatelessWidget {
  const CampoLocal({
    super.key,
    required this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: const InputDecoration(
        hintText: 'Buscar por cidade ou estado...',
        suffixIcon: Icon(Icons.location_on_outlined, size: 20),
      ),
    );
  }
}

/// Link "Usar minha localização" do Figma. Abre o aviso "Podemos usar sua
/// localização?"; ao aceitar, pede a posição ao navegador, descobre a cidade
/// ([ServicoLocalizacao]) e preenche o [controller] do campo de cidade,
/// chamando [onLocal] para filtrar como se a pessoa tivesse digitado. Se não
/// der (permissão negada, sem internet...), o cursor vai para o campo de
/// cidade, com um aviso explicando.
class LinkUsarLocalizacao extends StatefulWidget {
  const LinkUsarLocalizacao({
    super.key,
    required this.campoLocal,
    required this.controller,
    this.onLocal,
  });

  /// Foco do campo de cidade, que recebe o cursor se a cidade não vier.
  final FocusNode campoLocal;

  /// Texto do campo de cidade, preenchido com a cidade encontrada.
  final TextEditingController controller;

  /// Chamado depois de preencher o campo (a mesma filtragem da digitação).
  final VoidCallback? onLocal;

  @override
  State<LinkUsarLocalizacao> createState() => _LinkUsarLocalizacaoState();
}

class _LinkUsarLocalizacaoState extends State<LinkUsarLocalizacao> {
  bool _buscando = false;

  Future<void> _usar() async {
    final aceitou = await mostrarAlerta(
      context,
      titulo: 'Podemos usar sua localização?',
      mensagem: 'Assim, mostramos as quadras de tênis mais perto de você.',
      rotuloPrincipal: 'Usar minha localização',
      rotuloFechar: 'Agora não',
      icone: Icons.location_on_outlined,
    );
    if (!aceitou || !mounted) return;

    setState(() => _buscando = true);
    CidadeAtual? local;
    MotivoFalhaLocalizacao? falha;
    try {
      local = await ServicoLocalizacao.atual.cidadeAtual();
    } on FalhaLocalizacao catch (e) {
      falha = e.motivo;
    } catch (_) {
      falha = MotivoFalhaLocalizacao.indisponivel;
    }
    if (!mounted) return;
    setState(() => _buscando = false);

    if (local != null) {
      final texto = textoCidade(local);
      widget.controller.value = TextEditingValue(
        text: texto,
        selection: TextSelection.collapsed(offset: texto.length),
      );
      widget.onLocal?.call();
      mostrarToast(
        context,
        key: const Key('localizacao-encontrada'),
        tipo: TipoToast.sucesso,
        titulo: 'Localização encontrada',
        mensagem: 'Mostrando quadras em $texto.',
      );
      return;
    }

    widget.campoLocal.requestFocus();
    mostrarToast(
      context,
      key: const Key('aviso-localizacao'),
      tipo: TipoToast.aviso,
      titulo: _tituloFalha(falha!),
      mensagem: 'Digite sua cidade ou estado para ver as quadras na região.',
    );
  }

  static String _tituloFalha(MotivoFalhaLocalizacao motivo) => switch (motivo) {
    MotivoFalhaLocalizacao.negada => 'Localização não permitida',
    MotivoFalhaLocalizacao.tempoEsgotado =>
      'A localização demorou para responder',
    MotivoFalhaLocalizacao.indisponivel =>
      'Não conseguimos obter sua localização',
    MotivoFalhaLocalizacao.semConexao =>
      'Sem conexão para encontrar sua cidade',
    MotivoFalhaLocalizacao.cidadeNaoEncontrada => 'Não encontramos sua cidade',
  };

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('usar-localizacao'),
        onPressed: _buscando ? null : _usar,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        icon: _buscando
            ? const SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.location_on_outlined, size: 18),
        label: Text(
          _buscando ? 'Buscando sua localização...' : 'Usar minha localização',
        ),
      ),
    );
  }
}

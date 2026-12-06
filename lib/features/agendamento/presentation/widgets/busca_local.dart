import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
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
/// localização?"; as quadras ainda não têm coordenadas para comparar com a
/// posição do aparelho, então, ao aceitar, o cursor vai para o campo de
/// cidade para a pessoa digitar onde está.
class LinkUsarLocalizacao extends StatelessWidget {
  const LinkUsarLocalizacao({super.key, required this.campoLocal});

  /// Foco do campo de cidade, que recebe o cursor depois do aviso.
  final FocusNode campoLocal;

  Future<void> _usar(BuildContext context) async {
    final aceitou = await mostrarAlerta(
      context,
      titulo: 'Podemos usar sua localização?',
      mensagem: 'Assim, mostramos as quadras de tênis mais perto de você.',
      rotuloPrincipal: 'Usar minha localização',
      rotuloFechar: 'Agora não',
      icone: Icons.location_on_outlined,
    );
    if (!aceitou || !context.mounted) return;
    campoLocal.requestFocus();
    mostrarToast(
      context,
      key: const Key('aviso-localizacao'),
      tipo: TipoToast.info,
      titulo: 'Encontre quadras perto de você',
      mensagem: 'Digite sua cidade ou estado para ver as opções na região.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('usar-localizacao'),
        onPressed: () => _usar(context),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        icon: const Icon(Icons.location_on_outlined, size: 18),
        label: const Text('Usar minha localização'),
      ),
    );
  }
}

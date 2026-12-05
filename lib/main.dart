import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/supabase/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Carrega os nomes de dias e meses em português para o `Formatters`.
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';
  // Sem as chaves no build, a aplicação segue com os dados simulados.
  await iniciarSupabase();
  runApp(const BateBolaApp());
}

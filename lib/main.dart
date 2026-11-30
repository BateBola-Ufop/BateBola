import 'package:batebola/config/supabase.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() async {
  await SupaBaseConfig.init();
  runApp(const BateBolaApp());
}

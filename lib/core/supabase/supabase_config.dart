import 'package:supabase_flutter/supabase_flutter.dart';

/// Endereço do projeto no Supabase, passado no build com
/// `--dart-define=SUPABASE_URL=...` (no Pages, vem dos secrets do repositório).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

/// Chave pública (publishable, antiga `anon`). Nunca a `service_role`.
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Sem as duas chaves, a aplicação usa os dados simulados.
const supabaseConfigurado = supabaseUrl != '' && supabaseAnonKey != '';

/// Liga o cliente do Supabase quando as chaves foram informadas no build.
Future<void> iniciarSupabase() async {
  if (!supabaseConfigurado) return;
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
}

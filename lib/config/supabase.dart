import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

class SupaBaseConfig{
  static init() async{
    await Supabase.initialize(
      url: _url,
      publishableKey: _publishableKey,
    );
  }
}
// ---------------------------------------------------------------------------
// Point d'entrée de l'application BB-Rank.
// Initialise Flutter, Supabase puis lance l'arbre de widgets sous Riverpod.
// Aucune logique métier ici : tout passe par app/app.dart et les features.
// ---------------------------------------------------------------------------
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/env.dart';

Future<void> main() async {
  // --- Bootstrap Flutter ---
  // Obligatoire avant await, plugins (geolocator, image_picker) et Supabase.
  WidgetsFlutterBinding.ensureInitialized();

  // --- Connexion Supabase ---
  // URL et clé anon injectées via --dart-define (voir scripts/run_local.ps1).
  // Sans init, supabaseClientProvider et auth échouent au premier accès.
  await Supabase.initialize(url: Env.supabaseUrl, anonKey: Env.supabaseAnonKey);

  // --- Lancement UI ---
  // ProviderScope enveloppe toute l'app pour Riverpod (repositories, providers).
  runApp(const ProviderScope(child: BBRankApp()));
}

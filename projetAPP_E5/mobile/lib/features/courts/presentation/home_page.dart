// Page d'accueil : grille des terrains disponibles.
// Point d'entrée principal après connexion — navigation vers le détail terrain.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_page_scaffold.dart';
import '../data/court_repository.dart';

// --- Écran principal ---

/// Écran principal listant les terrains actifs sous forme de grille.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Charge la liste via le FutureProvider partagé
    final courts = ref.watch(courtsProvider);
    return AppPageScaffold(
      title: 'Terrains',
      subtitle: 'Rejoins une file, lance un match et grimpe au classement.',
      body: courts.when(
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.sports_basketball_outlined,
              message: 'Aucun terrain disponible pour le moment.',
            );
          }
          // Grille responsive : 2 colonnes sur tablette, 1 sur mobile
          return LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 720 ? 2 : 1;
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  // Ratio plus large en colonne unique pour laisser place à l'image
                  childAspectRatio: crossAxisCount == 1 ? 1.35 : 1.1,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) =>
                    _CourtCard(court: items[index]),
              );
            },
          );
        },
        loading: () => const AppLoadingView(),
        error: (error, _) => AppEmptyState(
          icon: Icons.error_outline,
          message: 'Erreur chargement terrains: $error',
        ),
      ),
    );
  }
}

// --- Carte terrain ---

/// Carte cliquable affichant image, nom et adresse — mène au détail.
class _CourtCard extends StatelessWidget {
  const _CourtCard({required this.court});

  /// Terrain source pour l'affichage et la navigation.
  final Court court;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/court/${court.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Zone image (flex 5 = ~55 % de la hauteur)
            Expanded(
              flex: 5,
              child: _CourtImage(imageUrl: court.imageUrl),
            ),
            // Zone texte (flex 4 = ~45 %)
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            court.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 14),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(court.city),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 15),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            court.address.isEmpty
                                ? 'Adresse a renseigner'
                                : court.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Image terrain ---

/// Image réseau du terrain ou placeholder dégradé si URL absente.
class _CourtImage extends StatelessWidget {
  const _CourtImage({required this.imageUrl});

  /// URL de l'image de couverture (chaîne vide = placeholder).
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      // Pas d'image en base : dégradé + icône basket
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.navySoft,
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.85),
            ],
          ),
        ),
        child: const Center(
          child: Icon(
            Icons.sports_basketball_rounded,
            size: 56,
            color: Colors.white,
          ),
        ),
      );
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        // Fallback si l'URL est invalide ou le CDN indisponible
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(
          Icons.broken_image_outlined,
          color: Theme.of(context).colorScheme.primary,
          size: 40,
        ),
      ),
    );
  }
}

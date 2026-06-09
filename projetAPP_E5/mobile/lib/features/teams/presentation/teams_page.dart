// ---------------------------------------------------------------------------

// Écran « Mes équipes » — création de roster et liste des équipes du joueur.

// ---------------------------------------------------------------------------

// Flux : le joueur connecté est auto-ajouté comme capitaine → recherche d'autres

// joueurs par pseudo → validation de l'effectif selon le mode (GameRules) →

// création en BDD via TeamRepository. Les équipes créées servent ensuite à

// rejoindre les files sur les terrains (CourtDetailPage).

// ---------------------------------------------------------------------------



import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';



import '../../../shared/widgets/app_page_scaffold.dart';

import '../../../shared/widgets/rank_badge.dart';

import '../data/team_repository.dart';



/// Page Stateful : formulaire de création + liste reactive (myTeamsProvider).

class TeamsPage extends ConsumerStatefulWidget {

  const TeamsPage({super.key});



  @override

  ConsumerState<TeamsPage> createState() => _TeamsPageState();

}



class _TeamsPageState extends ConsumerState<TeamsPage> {

  // --- Contrôleurs formulaire ---

  final _nameController = TextEditingController(); // Nom de la nouvelle équipe

  final _searchController = TextEditingController(); // Recherche pseudo joueur



  // --- État local du formulaire de création ---

  String _mode = '3v3'; // Mode de jeu sélectionné (1v1 … 5v5)

  bool _creating = false; // true pendant l'appel createTeam (désactive le bouton)

  bool _searching = false; // true pendant la requête searchPlayers

  List<PlayerOption> _selectedPlayers = []; // Roster en cours de composition

  List<PlayerOption> _searchResults = []; // Résultats de la recherche pseudo



  @override

  void initState() {

    super.initState();

    // Le capitaine = joueur connecté, pré-sélectionné dès l'ouverture de la page.

    _bootstrapCaptain();

  }



  @override

  void dispose() {

    _nameController.dispose();

    _searchController.dispose();

    super.dispose();

  }



  @override

  Widget build(BuildContext context) {

    // myTeamsProvider recharge la liste quand on invalide après create/delete.

    final teams = ref.watch(myTeamsProvider);

    final repo = ref.read(teamRepositoryProvider);



    // Nombre exact de joueurs exigé par le mode (ex. 3v3 → 3 joueurs).

    final expectedPlayers = repo.requiredPlayersForMode(_mode);

    // Le bouton « Créer » n'est actif que si le roster est complet.

    final hasRequiredPlayers = _selectedPlayers.length == expectedPlayers;



    return AppPageScaffold(

      title: 'Mes equipes',

      subtitle: 'Compose ton roster et rejoins les files sur les terrains.',

      body: ListView(

        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),

        children: [

          // --- Carte : formulaire de création d'équipe ---

          Card(

              child: Padding(

                padding: const EdgeInsets.all(16),

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    // Nom affiché sur les terrains et dans les matchs.

                    TextField(

                      controller: _nameController,

                      decoration: const InputDecoration(

                        labelText: 'Nom equipe',

                        hintText: 'Ex: Scialo Ballers',

                      ),

                    ),

                    const SizedBox(height: 12),

                    // Le mode fixe l'effectif requis et doit correspondre à la file.

                    DropdownButtonFormField<String>(

                      initialValue: _mode,

                      items: const ['1v1', '2v2', '3v3', '4v4', '5v5']

                          .map(

                            (mode) => DropdownMenuItem(

                              value: mode,

                              child: Text(mode),

                            ),

                          )

                          .toList(growable: false),

                      onChanged: (value) {

                        setState(() => _mode = value ?? '3v3');

                      },

                      decoration: const InputDecoration(labelText: 'Mode'),

                    ),

                    const SizedBox(height: 12),

                    // Déclenche _onSearchChanged à chaque frappe (min 2 caractères).

                    TextField(

                      controller: _searchController,

                      onChanged: _onSearchChanged,

                      decoration: const InputDecoration(

                        labelText: 'Ajouter des joueurs',

                        hintText: 'Rechercher par pseudo...',

                        prefixIcon: Icon(Icons.search),

                      ),

                    ),

                    // Barre de progression pendant la recherche Supabase.

                    if (_searching) const LinearProgressIndicator(minHeight: 2),

                    // --- Liste déroulante des joueurs trouvés ---

                    if (_searchResults.isNotEmpty) ...[

                      const SizedBox(height: 8),

                      Container(

                        constraints: const BoxConstraints(maxHeight: 170),

                        decoration: BoxDecoration(

                          color: Colors.white,

                          borderRadius: BorderRadius.circular(12),

                          border: Border.all(

                            color: Theme.of(context).colorScheme.outlineVariant,

                          ),

                        ),

                        child: ListView.builder(

                          itemCount: _searchResults.length,

                          itemBuilder: (context, index) {

                            final player = _searchResults[index];

                            return ListTile(

                              dense: true,

                              title: Text(player.pseudo),

                              subtitle: Row(

                                children: [

                                  RankInline(rank: player.rank),

                                  const SizedBox(width: 8),

                                  Text('Elo ${player.elo}'),

                                ],

                              ),

                              trailing: const Icon(Icons.add),

                              onTap: () => _addPlayer(player),

                            );

                          },

                        ),

                      ),

                    ],

                    const SizedBox(height: 10),

                    // Compteur effectif actuel / requis.

                    Text(

                      'Joueurs selectionnes (${_selectedPlayers.length}/$expectedPlayers)',

                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(

                        fontWeight: FontWeight.w600,

                      ),

                    ),

                    const SizedBox(height: 8),

                    // Chips : le capitaine ne peut pas être retiré (onDeleted: null).

                    Wrap(

                      spacing: 8,

                      runSpacing: 8,

                      children: _selectedPlayers

                          .map((player) {

                            final isCaptain = player.id == repo.currentUserId;

                            return InputChip(

                              label: Text(

                                '${player.pseudo}${isCaptain ? ' (Capitaine)' : ''}',

                              ),

                              onDeleted: isCaptain

                                  ? null

                                  : () => _removePlayer(player.id),

                            );

                          })

                          .toList(growable: false),

                    ),

                    const SizedBox(height: 12),

                    Text(

                      'Le mode $_mode exige exactement $expectedPlayers joueur(s).',

                      style: Theme.of(context).textTheme.bodySmall,

                    ),

                    const SizedBox(height: 12),

                    SizedBox(

                      width: double.infinity,

                      child: FilledButton.icon(

                        onPressed: _creating || !hasRequiredPlayers

                            ? null

                            : _createTeam,

                        icon: _creating

                            ? const SizedBox(

                                width: 16,

                                height: 16,

                                child: CircularProgressIndicator(

                                  strokeWidth: 2,

                                ),

                              )

                            : const Icon(Icons.group_add),

                        label: const Text('Creer equipe'),

                      ),

                    ),

                  ],

                ),

              ),

            ),

                const Divider(height: 24),

                // --- Section : équipes déjà enregistrées ---

                Text(

                  'Mes equipes enregistrees',

                  style: Theme.of(context).textTheme.titleMedium,

                ),

                const SizedBox(height: 12),

                // teams.when gère loading / erreur / données (pattern Riverpod).

                ...teams.when(

                  data: (rows) => [

                    for (final team in rows)

                      Padding(

                        padding: const EdgeInsets.only(bottom: 10),

                        child: Card(

                          child: ListTile(

                            leading: Container(

                              width: 42,

                              height: 42,

                              decoration: BoxDecoration(

                                color: Theme.of(context)

                                    .colorScheme

                                    .primaryContainer,

                                borderRadius: BorderRadius.circular(10),

                              ),

                              child: Icon(

                                Icons.groups_2,

                                color: Theme.of(context).colorScheme.primary,

                              ),

                            ),

                            title: Text(team['name'] as String),

                            // Stats agrégées depuis team_elo_view + table teams.

                            subtitle: Text(

                              'Mode ${team['mode']} · Joueurs ${team['members_count']} · '

                              'Elo ${team['team_elo_avg']}\n'

                              'Matchs ${team['matches_played']} · W ${team['wins']} · '

                              'Streak ${team['win_streak']} (best ${team['best_streak']})',

                            ),

                            isThreeLine: true,

                            onTap: () => _showTeamDetails(team),

                            // Seul le capitaine voit le bouton supprimer.

                            trailing: team['captain_id'] == repo.currentUserId

                                ? IconButton(

                                    icon: const Icon(Icons.delete_outline),

                                    onPressed: () => _deleteTeam(

                                      team['team_id'] as String,

                                    ),

                                  )

                                : const SizedBox.shrink(),

                          ),

                        ),

                      ),

                  ],

                  loading: () => [

                    const Padding(

                      padding: EdgeInsets.all(24),

                      child: Center(child: CircularProgressIndicator()),

                    ),

                  ],

                  error: (error, _) => [

                    Text('Erreur: $error'),

                  ],

                ),

        ],

      ),

    );

  }



  /// Charge le profil du joueur connecté et le place comme 1er membre (capitaine).

  Future<void> _bootstrapCaptain() async {

    final captain = await ref.read(teamRepositoryProvider).fetchCurrentPlayer();

    if (!mounted || captain == null) return;

    setState(() {

      _selectedPlayers = [captain];

    });

  }



  /// Recherche async : min 2 caractères, exclut les joueurs déjà dans le roster.

  Future<void> _onSearchChanged(String query) async {

    if (query.trim().length < 2) {

      setState(() => _searchResults = []);

      return;

    }

    setState(() => _searching = true);

    final results = await ref.read(teamRepositoryProvider).searchPlayers(query);

    if (!mounted) return;

    // Évite les doublons dans la sélection.

    final filtered = results

        .where((p) => !_selectedPlayers.any((selected) => selected.id == p.id))

        .toList(growable: false);

    setState(() {

      _searchResults = filtered;

      _searching = false;

    });

  }



  /// Ajoute un joueur au roster et vide la recherche.

  void _addPlayer(PlayerOption player) {

    setState(() {

      _selectedPlayers = [..._selectedPlayers, player];

      _searchController.clear();

      _searchResults = [];

    });

  }



  /// Retire un joueur (sauf capitaine, géré côté UI via onDeleted).

  void _removePlayer(String playerId) {

    setState(() {

      _selectedPlayers = _selectedPlayers

          .where((player) => player.id != playerId)

          .toList(growable: false);

    });

  }



  /// Insère l'équipe en BDD puis réinitialise le formulaire.

  Future<void> _createTeam() async {

    setState(() => _creating = true);

    try {

      await ref

          .read(teamRepositoryProvider)

          .createTeam(

            name: _nameController.text.trim(),

            mode: _mode,

            memberIds: _selectedPlayers

                .map((p) => p.id)

                .toList(growable: false),

          );

      // Force le rechargement de la liste sous le formulaire.

      ref.invalidate(myTeamsProvider);

      _nameController.clear();

      _searchController.clear();

      _searchResults = [];

      await _bootstrapCaptain();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text('Equipe creee avec succes.')),

      );

    } catch (error) {

      if (!mounted) return;

      ScaffoldMessenger.of(

        context,

      ).showSnackBar(SnackBar(content: Text('Erreur: $error')));

    } finally {

      if (mounted) setState(() => _creating = false);

    }

  }



  /// Confirmation puis RPC delete_team_safe (vérifie capitaine côté serveur).

  Future<void> _deleteTeam(String teamId) async {

    final confirmed = await showDialog<bool>(

      context: context,

      builder: (context) => AlertDialog(

        title: const Text('Supprimer cette equipe ?'),

        content: const Text(

          'Seul le capitaine peut supprimer son equipe. Cette action est irreversible.',

        ),

        actions: [

          TextButton(

            onPressed: () => Navigator.pop(context, false),

            child: const Text('Annuler'),

          ),

          FilledButton(

            onPressed: () => Navigator.pop(context, true),

            child: const Text('Supprimer'),

          ),

        ],

      ),

    );

    if (confirmed != true) return;

    try {

      await ref.read(teamRepositoryProvider).deleteTeam(teamId);

      ref.invalidate(myTeamsProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(

        context,

      ).showSnackBar(const SnackBar(content: Text('Equipe supprimee.')));

    } catch (error) {

      if (!mounted) return;

      ScaffoldMessenger.of(

        context,

      ).showSnackBar(SnackBar(content: Text('Erreur suppression: $error')));

    }

  }



  /// Bottom sheet : stats équipe + liste des membres avec rang/Elo.

  Future<void> _showTeamDetails(Map<String, dynamic> team) async {

    final repo = ref.read(teamRepositoryProvider);

    final isCaptain = team['captain_id'] == repo.currentUserId;

    final members = await repo.fetchTeamMembers(team['team_id'] as String);

    if (!mounted) return;



    await showModalBottomSheet<void>(

      context: context,

      showDragHandle: true,

      isScrollControlled: true,

      builder: (context) {

        return SafeArea(

          child: Padding(

            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),

            child: SingleChildScrollView(

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  Text(

                    team['name'] as String,

                    style: Theme.of(context).textTheme.headlineSmall,

                  ),

                  const SizedBox(height: 8),

                  Row(

                    children: [

                      Chip(label: Text('Mode ${team['mode']}')),

                      const SizedBox(width: 8),

                      Chip(

                        label: Text(

                          isCaptain ? 'Tu es capitaine' : 'Tu es membre',

                        ),

                      ),

                    ],

                  ),

                  const SizedBox(height: 10),

                  Text(

                    'Stats equipe',

                    style: Theme.of(context).textTheme.titleMedium?.copyWith(

                      fontWeight: FontWeight.w700,

                    ),

                  ),

                  const SizedBox(height: 6),

                  Text(

                    'Elo moyen ${team['team_elo_avg']} · Matchs ${team['matches_played']} · '

                    'W ${team['wins']} · Streak ${team['win_streak']} (best ${team['best_streak']})',

                  ),

                  const SizedBox(height: 14),

                  Text(

                    'Joueurs (${members.length})',

                    style: Theme.of(context).textTheme.titleMedium?.copyWith(

                      fontWeight: FontWeight.w700,

                    ),

                  ),

                  const SizedBox(height: 8),

                  ...members.map(

                    (player) => ListTile(

                      contentPadding: EdgeInsets.zero,

                      leading: CircleAvatar(

                        child: Text(

                          player.pseudo.isEmpty

                              ? '?'

                              : player.pseudo.substring(0, 1).toUpperCase(),

                        ),

                      ),

                      title: Text(player.pseudo),

                      subtitle: Row(

                        children: [

                          RankInline(rank: player.rank),

                          const SizedBox(width: 8),

                          Text('Elo ${player.elo}'),

                        ],

                      ),

                    ),

                  ),

                ],

              ),

            ),

          ),

        );

      },

    );

  }

}



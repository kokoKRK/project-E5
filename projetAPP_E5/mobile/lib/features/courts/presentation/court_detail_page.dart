import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../matches/data/match_repository.dart';
import '../../queue/data/queue_repository.dart';
import '../../teams/data/team_repository.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../data/court_repository.dart';

class CourtDetailPage extends ConsumerStatefulWidget {
  const CourtDetailPage({super.key, required this.courtId});
  final String courtId;

  @override
  ConsumerState<CourtDetailPage> createState() => _CourtDetailPageState();
}

class _CourtDetailPageState extends ConsumerState<CourtDetailPage> {
  String? _selectedTeamId;
  final _scoreController = TextEditingController();
  String _result = 'win';
  RealtimeChannel? _courtRealtimeChannel;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _subscribeRealtime();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) return;
      ref.invalidate(courtLiveProvider(widget.courtId));
    });
  }

  @override
  void dispose() {
    if (_courtRealtimeChannel != null) {
      Supabase.instance.client.removeChannel(_courtRealtimeChannel!);
      _courtRealtimeChannel = null;
    }
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
    _scoreController.dispose();
    super.dispose();
  }

  void _subscribeRealtime() {
    final client = ref.read(supabaseClientProvider);
    final channelName = 'court-live-${widget.courtId}';
    _courtRealtimeChannel = client
        .channel(channelName)
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'court_queues',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'court_id',
            value: widget.courtId,
          ),
          callback: (payload) {
            ref.invalidate(courtLiveProvider(widget.courtId));
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'matches',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'court_id',
            value: widget.courtId,
          ),
          callback: (payload) {
            ref.invalidate(courtLiveProvider(widget.courtId));
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'match_validations',
          callback: (payload) {
            ref.invalidate(courtLiveProvider(widget.courtId));
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'match_ready_confirmations',
          callback: (payload) {
            ref.invalidate(courtLiveProvider(widget.courtId));
          },
        )
        .subscribe();
  }

  String _currentMatchLabel(Map<String, dynamic>? rawMatch) {
    if (rawMatch == null) return 'Aucun';
    final teamA = rawMatch['team_a']?.toString() ?? 'Equipe A';
    final teamB = rawMatch['team_b']?.toString() ?? 'Equipe B';
    final status = rawMatch['status']?.toString() ?? '';
    return '$teamA vs $teamB${status.isEmpty ? '' : ' ($status)'}';
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(courtLiveProvider(widget.courtId));
    final teams = ref.watch(myTeamsProvider);
    final courtList =
        ref.watch(courtsProvider).asData?.value ?? const <Court>[];

    Court? selectedCourt;
    for (final court in courtList) {
      if (court.id == widget.courtId) {
        selectedCourt = court;
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(selectedCourt?.name ?? 'Terrain')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: live.when(
          data: (data) {
            final queue = (data['queue'] as List<dynamic>)
                .map((entry) => entry as Map<String, dynamic>)
                .toList(growable: false);
            final activeMode = queue.isNotEmpty
                ? queue.first['mode']?.toString()
                : null;

            final teamsData =
                teams.asData?.value ?? const <Map<String, dynamic>>[];
            Map<String, dynamic>? selectedTeam;
            for (final item in teamsData) {
              if (item['team_id'] == _selectedTeamId) {
                selectedTeam = item;
                break;
              }
            }

            final selectedTeamMode = selectedTeam == null
                ? null
                : selectedTeam['mode']?.toString();
            final canJoinByMode =
                activeMode == null || selectedTeamMode == activeMode;

            final currentMatch = data['current_match'] as Map<String, dynamic>?;
            final matchId = currentMatch?['match_id']?.toString();
            final matchStatus = currentMatch?['status']?.toString();
            final teamAId = currentMatch?['team_a_id']?.toString();
            final teamBId = currentMatch?['team_b_id']?.toString();
            final myTeamInCurrentMatch =
                _selectedTeamId != null &&
                (_selectedTeamId == teamAId || _selectedTeamId == teamBId);
            final showReadyButton =
                matchId != null &&
                matchStatus == 'ready' &&
                myTeamInCurrentMatch;
            final showValidation =
                matchId != null &&
                (matchStatus == 'in_progress' ||
                    matchStatus == 'validation_pending') &&
                myTeamInCurrentMatch;

            return RefreshIndicator(
              onRefresh: () async =>
                  ref.invalidate(courtLiveProvider(widget.courtId)),
              child: ListView(
                children: [
                  if (selectedCourt != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: AspectRatio(
                        aspectRatio: 16 / 8,
                        child: selectedCourt.imageUrl.isEmpty
                            ? Container(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primaryContainer,
                                child: Icon(
                                  Icons.sports_basketball,
                                  size: 44,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              )
                            : Image.network(
                                selectedCourt.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primaryContainer,
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                    ),
                              ),
                      ),
                    ),
                  if (selectedCourt != null) const SizedBox(height: 12),
                  if (selectedCourt != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    selectedCourt.address.isEmpty
                                        ? 'Adresse non renseignee'
                                        : selectedCourt.address,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              selectedCourt.description.isEmpty
                                  ? 'Description terrain non renseignee.'
                                  : selectedCourt.description,
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (selectedCourt != null) const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.sports_score,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Match en cours: ${_currentMatchLabel(currentMatch)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'File d\'attente (FIFO)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (activeMode != null) ...[
                    const SizedBox(height: 6),
                    Text('Mode actif du terrain: $activeMode'),
                  ],
                  const SizedBox(height: 8),
                  if (queue.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Text('Aucune equipe en attente pour le moment.'),
                      ),
                    )
                  else
                    ...queue.asMap().entries.map((entry) {
                      final index = entry.key;
                      final row = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            title: Text(row['team_name'] as String),
                            subtitle: Text(
                              'Mode: ${row['mode']} · Statut: ${row['status']} · Attente: ${row['wait_minutes']} min',
                            ),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  teams.when(
                    data: (values) => DropdownButtonFormField<String>(
                      initialValue: _selectedTeamId,
                      items: values
                          .map(
                            (entry) => DropdownMenuItem(
                              value: entry['team_id'] as String,
                              child: Text(
                                '${entry['name']} (${entry['mode']})',
                              ),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) =>
                          setState(() => _selectedTeamId = value),
                      decoration: const InputDecoration(
                        labelText: 'Mon equipe',
                      ),
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (error, stackTrace) => const SizedBox.shrink(),
                  ),
                  if (!canJoinByMode && _selectedTeamId != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Ton equipe est en mode $selectedTeamMode, incompatible avec le terrain ($activeMode).',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  if (showReadyButton) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _setReady(matchId),
                        icon: const Icon(Icons.done_all),
                        label: const Text('Je suis pret (capitaine)'),
                      ),
                    ),
                  ],
                  if (showValidation) ...[
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Validation de fin de match',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _scoreController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Score de mon equipe',
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _result,
                              items: const [
                                DropdownMenuItem(
                                  value: 'win',
                                  child: Text('Victoire'),
                                ),
                                DropdownMenuItem(
                                  value: 'loss',
                                  child: Text('Defaite'),
                                ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _result = value ?? 'win'),
                              decoration: const InputDecoration(
                                labelText: 'Resultat',
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () => _submitValidation(matchId),
                                icon: const Icon(Icons.verified),
                                label: const Text('Valider le match'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              _selectedTeamId == null ||
                                  selectedCourt == null ||
                                  !canJoinByMode
                              ? null
                              : () => _join(
                                  selectedCourt!.latitude,
                                  selectedCourt.longitude,
                                ),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Rejoindre la file'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _selectedTeamId == null
                              ? null
                              : _leaveQueue,
                          icon: const Icon(Icons.exit_to_app),
                          label: const Text('Quitter'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Erreur: $error')),
        ),
      ),
    );
  }

  Future<void> _join(double lat, double lng) async {
    try {
      await ref
          .read(queueRepositoryProvider)
          .joinQueue(
            courtId: widget.courtId,
            teamId: _selectedTeamId!,
            courtLat: lat,
            courtLng: lng,
          );
      ref.invalidate(courtLiveProvider(widget.courtId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Equipe ajoutee dans la file.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erreur: $error')));
    }
  }

  Future<void> _leaveQueue() async {
    try {
      await ref
          .read(queueRepositoryProvider)
          .leaveQueue(courtId: widget.courtId, teamId: _selectedTeamId!);
      ref.invalidate(courtLiveProvider(widget.courtId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Equipe retiree de la file.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erreur: $error')));
    }
  }

  Future<void> _setReady(String matchId) async {
    try {
      await ref.read(matchRepositoryProvider).setTeamReady(matchId);
      ref.invalidate(courtLiveProvider(widget.courtId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Confirmation prise en compte.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erreur readiness: $error')));
    }
  }

  Future<void> _submitValidation(String matchId) async {
    final score = int.tryParse(_scoreController.text.trim());
    if (score == null || score < 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Score invalide.')));
      return;
    }
    try {
      await ref
          .read(matchRepositoryProvider)
          .submitValidation(matchId: matchId, score: score, result: _result);
      _scoreController.clear();
      ref.invalidate(courtLiveProvider(widget.courtId));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Validation envoyee.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erreur validation: $error')));
    }
  }
}

-- ===========================================================================
-- Tests métier PostgreSQL — BB-Rank
-- ===========================================================================
-- À exécuter dans le SQL Editor Supabase après toutes les migrations.
-- Tout est dans une transaction ROLLBACK : rien n'est modifié en base,
-- c'est uniquement pour vérifier que les fonctions SQL répondent bien.
--
-- Côté Flutter, les mêmes paliers Elo sont testés dans :
--   mobile/test/unit/elo_rules_test.dart
-- ===========================================================================

begin;

-- ---------------------------------------------------------------------------
-- Rangs : Argent (0-249), Or (250-499), Diamant (500-749), Elite (750+)
-- Pas de rang "Rookie" — voir migration 019_fix_rank_no_rookie.sql
-- ---------------------------------------------------------------------------
select public.compute_rank(0) = 'Argent' as rank_argent_zero;
select public.compute_rank(50) = 'Argent' as rank_argent_low;
select public.compute_rank(99) = 'Argent' as rank_argent_99;
select public.compute_rank(100) = 'Argent' as rank_argent_100;
select public.compute_rank(249) = 'Argent' as rank_argent_high;
select public.compute_rank(250) = 'Or' as rank_or_ok;
select public.compute_rank(499) = 'Or' as rank_or_high;
select public.compute_rank(500) = 'Diamant' as rank_diamant;
select public.compute_rank(749) = 'Diamant' as rank_diamant_high;
select public.compute_rank(750) = 'Elite' as rank_elite_ok;
select public.compute_rank(900) = 'Elite' as rank_elite_high;

-- ---------------------------------------------------------------------------
-- File d'attente : la fonction de nettoyage doit tourner sans erreur
-- ---------------------------------------------------------------------------
select public.cleanup_inactive_queue() is null as cleanup_ok;

rollback;

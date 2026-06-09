// Avatar cliquable : choix galerie ou suppression de la photo.
// Wrapper autour de PlayerAvatar avec upload Supabase et overlay caméra.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/player_avatar.dart';
import '../data/profile_repository.dart';

// --- Widget public ---

/// Avatar de profil modifiable au tap : galerie, suppression, indicateur chargement.
class EditableProfileAvatar extends ConsumerStatefulWidget {
  const EditableProfileAvatar({
    super.key,
    required this.pseudo,
    required this.avatarUrl,
    required this.size,
  });

  /// Pseudo affiché en initiale si pas d'image.
  final String pseudo;
  /// URL de l'avatar distant (null ou vide = initiale).
  final String? avatarUrl;
  /// Diamètre du cercle avatar en pixels logiques.
  final double size;

  @override
  ConsumerState<EditableProfileAvatar> createState() =>
      _EditableProfileAvatarState();
}

// --- État local ---

class _EditableProfileAvatarState extends ConsumerState<EditableProfileAvatar> {
  /// Verrouille les interactions pendant upload / suppression.
  bool _uploading = false;

  // --- Menu d'actions ---

  /// Affiche le bottom sheet : galerie ou suppression (si photo existante).
  Future<void> _openPickerSheet() async {
    if (_uploading) return;

    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir une photo'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            // Option suppression visible uniquement si un avatar est déjà défini
            if (widget.avatarUrl?.trim().isNotEmpty == true)
              ListTile(
                leading: Icon(Icons.delete_outline, color: Colors.red.shade700),
                title: Text(
                  'Supprimer la photo',
                  style: TextStyle(color: Colors.red.shade700),
                ),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;

    if (action == 'remove') {
      await _removePhoto();
    } else if (action == 'gallery') {
      await _pickFromGallery();
    }
  }

  // --- Upload galerie ---

  /// Sélection image, redimensionnement, upload Supabase et rafraîchissement profil.
  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      await ref.read(profileRepositoryProvider).uploadAvatar(file);
      ref.invalidate(profileProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo de profil mise a jour.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  // --- Suppression ---

  /// Supprime l'avatar distant (Storage + colonne profiles) et met à jour l'UI.
  Future<void> _removePhoto() async {
    setState(() => _uploading = true);
    try {
      await ref.read(profileRepositoryProvider).removeAvatar();
      ref.invalidate(profileProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo de profil supprimee.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  // --- Rendu ---

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Modifier la photo de profil',
      child: GestureDetector(
        onTap: _uploading ? null : _openPickerSheet,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PlayerAvatar(
              pseudo: widget.pseudo,
              avatarUrl: widget.avatarUrl,
              size: widget.size,
              showInitialWhenDefault: widget.avatarUrl?.trim().isEmpty ?? true,
            ),
            // Overlay semi-transparent + spinner pendant l'upload
            if (_uploading)
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            // Badge caméra en bas à droite (indicateur visuel d'édition)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: widget.size * 0.32,
                height: widget.size * 0.32,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(
                  Icons.camera_alt,
                  size: widget.size * 0.16,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

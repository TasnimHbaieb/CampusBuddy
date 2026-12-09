import 'dart:typed_data';

import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/services/event_image_service.dart';
import 'package:campus_buddy/utils/date_time_picker.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:flutter/material.dart';

/// Formulaire d'ajout ou de modification d'un événement.
///
/// L'écran ne modifie pas directement l'état : il retourne un [CampusEvent]
/// via `Navigator.pop`. L'écran d'administration se charge de l'enregistrer.
class EventEditorScreen extends StatefulWidget {
  const EventEditorScreen({this.initialEvent, this.imagePicker, super.key});

  final CampusEvent? initialEvent;

  /// Sélecteur injectable : les tests fournissent une image sans ouvrir la
  /// boîte de dialogue du système. En production, `null` utilise le sélecteur
  /// natif de `file_selector`.
  final Future<Uint8List?> Function()? imagePicker;

  bool get isEditing => initialEvent != null;

  @override
  State<EventEditorScreen> createState() => _EventEditorScreenState();
}

class _EventEditorScreenState extends State<EventEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _urlController;
  late final TextEditingController _tagsController;
  late EventCategory _category;
  late DateTime _start;
  late String _imageAsset;

  /// Image importée depuis l'appareil, `null` tant que l'administration n'a
  /// pas choisi de fichier (l'image par défaut de la catégorie est alors
  /// utilisée).
  Uint8List? _imageBytes;
  bool _pickingImage = false;

  @override
  void initState() {
    super.initState();
    final CampusEvent? event = widget.initialEvent;
    _titleController = TextEditingController(text: event?.title ?? '');
    _descriptionController = TextEditingController(
      text: event?.description ?? '',
    );
    _locationController = TextEditingController(text: event?.location ?? '');
    _urlController = TextEditingController(text: event?.url ?? '');
    _tagsController = TextEditingController(text: event?.tags.join(', ') ?? '');
    _category = event?.category ?? EventCategory.study;
    _start =
        event?.start ?? DateTime.now().add(const Duration(days: 2, hours: 2));
    _imageBytes = event?.imageBytes;
    _imageAsset = event?.imageAsset ?? _category.asset;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _urlController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await pickDateTime(
      context,
      _start,
      dateHelp: 'Date de l’événement',
      timeHelp: 'Heure de l’événement',
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (picked == null || !mounted) return;
    setState(() => _start = picked);
  }

  Future<void> _pickImage() async {
    if (_pickingImage) return;
    setState(() => _pickingImage = true);
    try {
      final Future<Uint8List?> Function() picker =
          widget.imagePicker ?? pickEventImageFromDevice;
      final Uint8List? bytes = await picker();
      if (!mounted || bytes == null) return;
      final String? error = validateEventImageBytes(bytes);
      if (error != null) {
        showAppSnackBar(context, error);
        return;
      }
      setState(() {
        _imageBytes = bytes;
        // L'illustration de la catégorie reste le repli si l'image importée
        // ne peut pas être décodée.
        _imageAsset = _category.asset;
      });
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Impossible de lire cette image.');
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  void _resetImage() {
    setState(() {
      _imageBytes = null;
      _imageAsset = _category.asset;
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final CampusEvent? initial = widget.initialEvent;
    final List<String> tags = _tagsController.text
        .split(',')
        .map((String tag) => tag.trim())
        .where((String tag) => tag.isNotEmpty)
        .toList();
    final String? url = _urlController.text.trim().isEmpty
        ? null
        : _urlController.text.trim();
    final CampusEvent event = CampusEvent(
      id: initial?.id ?? 'evt-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      start: _start,
      location: _locationController.text.trim(),
      imageAsset: _imageAsset,
      imageBytes: _imageBytes,
      url: url,
      tags: tags,
      isFavorite: initial?.isFavorite ?? false,
    );
    Navigator.of(context).pop(event);
  }

  Widget _buildImageField(ThemeData theme) {
    final bool hasCustomImage = _imageBytes != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Illustration de l’événement',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            key: const ValueKey<String>('event-image-preview'),
            height: 170,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                if (hasCustomImage)
                  Image.memory(
                    _imageBytes!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) =>
                        Image.asset(_imageAsset, fit: BoxFit.cover),
                  )
                else
                  Image.asset(
                    _imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        Image.asset(_category.asset, fit: BoxFit.cover),
                  ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      hasCustomImage
                          ? 'Image importée'
                          : 'Image par défaut · ${_category.label}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.tonalIcon(
              onPressed: _pickingImage ? null : _pickImage,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(_pickingImage ? 'Ouverture…' : 'Importer une image'),
            ),
            OutlinedButton.icon(
              onPressed: hasCustomImage ? _resetImage : null,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Image par défaut'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'PNG, JPG ou WebP · 5 Mo maximum. Sans import, l’illustration de la '
          'catégorie « ${_category.label} » est appliquée automatiquement.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Modifier l’événement' : 'Nouvel événement',
        ),
        actions: <Widget>[
          TextButton.icon(
            key: const ValueKey<String>('event-save-top'),
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Enregistrer'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            'Informations de l’événement',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _titleController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Titre',
                              prefixIcon: Icon(Icons.title),
                            ),
                            validator: (String? value) {
                              final String title = value?.trim() ?? '';
                              if (title.isEmpty) {
                                return 'Saisissez un titre.';
                              }
                              if (title.length < 3) {
                                return 'Le titre doit contenir au moins 3 caractères.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _descriptionController,
                            minLines: 3,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                              alignLabelWithHint: true,
                              prefixIcon: Icon(Icons.notes),
                            ),
                            validator: (String? value) =>
                                (value?.trim().isEmpty ?? true)
                                ? 'Saisissez une description.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<EventCategory>(
                            initialValue: _category,
                            decoration: const InputDecoration(
                              labelText: 'Catégorie',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                            items: EventCategory.values
                                .map(
                                  (EventCategory category) =>
                                      DropdownMenuItem<EventCategory>(
                                        value: category,
                                        child: Text(category.label),
                                      ),
                                )
                                .toList(),
                            onChanged: (EventCategory? value) {
                              if (value == null) return;
                              setState(() {
                                _category = value;
                                // Sans image importée, l'illustration suit le
                                // concept de la catégorie choisie.
                                if (_imageBytes == null) {
                                  _imageAsset = value.asset;
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _locationController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Lieu',
                              prefixIcon: Icon(Icons.place_outlined),
                            ),
                            validator: (String? value) =>
                                (value?.trim().isEmpty ?? true)
                                ? 'Saisissez un lieu.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _pickDateTime,
                            icon: const Icon(Icons.event_outlined),
                            label: Text(
                              'Date : ${formatLongDate(_start)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildImageField(theme),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: <Widget>[
                          TextFormField(
                            controller: _urlController,
                            keyboardType: TextInputType.url,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Lien externe (facultatif)',
                              prefixIcon: Icon(Icons.link),
                            ),
                            validator: (String? value) {
                              final String url = value?.trim() ?? '';
                              if (url.isEmpty) return null;
                              final Uri? uri = Uri.tryParse(url);
                              if (uri == null ||
                                  !uri.hasScheme ||
                                  !uri.hasAuthority) {
                                return 'Lien invalide (https://…).';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _tagsController,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: 'Tags (séparés par des virgules)',
                              prefixIcon: Icon(Icons.sell_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                          label: const Text('Annuler'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          key: const ValueKey<String>('event-save-bottom'),
                          onPressed: _save,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            widget.isEditing ? 'Enregistrer' : 'Créer',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

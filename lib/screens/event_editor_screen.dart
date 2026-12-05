import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/utils/date_time_picker.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:flutter/material.dart';

/// Formulaire d'ajout ou de modification d'un événement.
///
/// L'écran ne modifie pas directement l'état : il retourne un [CampusEvent]
/// via `Navigator.pop`. L'écran d'administration se charge de l'enregistrer.
class EventEditorScreen extends StatefulWidget {
  const EventEditorScreen({this.initialEvent, super.key});

  final CampusEvent? initialEvent;

  bool get isEditing => initialEvent != null;

  @override
  State<EventEditorScreen> createState() => _EventEditorScreenState();
}

class _EventEditorScreenState extends State<EventEditorScreen> {
  static const List<String> _imageAssets = <String>[
    'assets/images/event_study.png',
    'assets/images/event_sport.png',
    'assets/images/event_culture.png',
    'assets/images/event_social.png',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _urlController;
  late final TextEditingController _tagsController;
  late EventCategory _category;
  late DateTime _start;
  late String _imageAsset;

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
    _imageAsset = event?.imageAsset ?? _imageAssets.first;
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
      url: url,
      tags: tags,
      isFavorite: initial?.isFavorite ?? false,
    );
    Navigator.of(context).pop(event);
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
                              if (value != null) {
                                setState(() => _category = value);
                              }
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
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _imageAsset,
                            decoration: const InputDecoration(
                              labelText: 'Illustration locale',
                              prefixIcon: Icon(Icons.image_outlined),
                            ),
                            items: _imageAssets
                                .map(
                                  (String asset) => DropdownMenuItem<String>(
                                    value: asset,
                                    child: Text(asset.split('/').last),
                                  ),
                                )
                                .toList(),
                            onChanged: (String? value) {
                              if (value != null) {
                                setState(() => _imageAsset = value);
                              }
                            },
                          ),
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

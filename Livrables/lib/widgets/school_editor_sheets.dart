import 'package:campus_buddy/models/school_class.dart';
import 'package:campus_buddy/models/school_group.dart';
import 'package:campus_buddy/widgets/form_sheet.dart';
import 'package:flutter/material.dart';

/// Feuille de création / modification d'une classe.
class ClassEditorSheet extends StatefulWidget {
  const ClassEditorSheet({this.schoolClass, super.key});

  final SchoolClass? schoolClass;

  @override
  State<ClassEditorSheet> createState() => _ClassEditorSheetState();
}

class _ClassEditorSheetState extends State<ClassEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.schoolClass?.name ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.schoolClass?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final SchoolClass? initial = widget.schoolClass;
    Navigator.of(context).pop(
      SchoolClass(
        id: initial?.id ?? 'class-${DateTime.now().microsecondsSinceEpoch}',
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        createdAt: initial?.createdAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      formKey: _formKey,
      children: <Widget>[
        SheetHeader(
          icon: Icons.school_outlined,
          title: widget.schoolClass == null
              ? 'Nouvelle classe'
              : 'Modifier la classe',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _nameController,
          autofocus: true,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Nom de la classe',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
          validator: (String? value) => (value?.trim().length ?? 0) < 2
              ? 'Saisissez un nom de classe.'
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descriptionController,
          minLines: 2,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Description (facultatif)',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.notes),
          ),
        ),
        const SizedBox(height: 20),
        SheetActions(onSave: _save),
      ],
    );
  }
}

/// Feuille de création / modification d'un groupe rattaché à une classe.
class GroupEditorSheet extends StatefulWidget {
  const GroupEditorSheet({required this.classes, this.group, super.key});

  final SchoolGroup? group;
  final List<SchoolClass> classes;

  @override
  State<GroupEditorSheet> createState() => _GroupEditorSheetState();
}

class _GroupEditorSheetState extends State<GroupEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String? _classId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.group?.name ?? '');
    _classId =
        widget.group?.classId ??
        (widget.classes.isEmpty ? null : widget.classes.first.id);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_classId == null) return;
    final SchoolGroup? initial = widget.group;
    final SchoolClass? parent = widget.classes
        .where((SchoolClass item) => item.id == _classId)
        .firstOrNull;
    Navigator.of(context).pop(
      SchoolGroup(
        id: initial?.id ?? 'group-${DateTime.now().microsecondsSinceEpoch}',
        name: _nameController.text.trim(),
        classId: _classId!,
        className: parent?.name,
        createdAt: initial?.createdAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheet(
      formKey: _formKey,
      children: <Widget>[
        SheetHeader(
          icon: Icons.groups_outlined,
          title: widget.group == null ? 'Nouveau groupe' : 'Modifier le groupe',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _nameController,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Nom du groupe',
            prefixIcon: Icon(Icons.group_outlined),
          ),
          validator: (String? value) => (value?.trim().length ?? 0) < 2
              ? 'Saisissez un nom de groupe.'
              : null,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          initialValue: _classId,
          decoration: const InputDecoration(
            labelText: 'Classe de rattachement',
            prefixIcon: Icon(Icons.school_outlined),
          ),
          items: <DropdownMenuItem<String?>>[
            for (final SchoolClass schoolClass in widget.classes)
              DropdownMenuItem<String?>(
                value: schoolClass.id,
                child: Text(schoolClass.name),
              ),
          ],
          onChanged: (String? value) => setState(() => _classId = value),
          validator: (String? value) =>
              value == null ? 'Choisissez une classe.' : null,
        ),
        const SizedBox(height: 20),
        SheetActions(onSave: _save),
      ],
    );
  }
}

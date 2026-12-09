import 'dart:typed_data';

import 'event_category.dart';

/// Modèle de données complet transmis entre l'accueil et l'écran de détail.
class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.start,
    required this.location,
    required this.imageAsset,
    this.imageBytes,
    this.url,
    this.tags = const <String>[],
    this.isFavorite = false,
  });

  final String id;
  final String title;
  final String description;
  final EventCategory category;
  final DateTime start;
  final String location;

  /// Illustration fournie avec l'application (image par défaut de la
  /// catégorie) ou choisie par l'administration.
  final String imageAsset;

  /// Image importée depuis l'appareil de l'administrateur. Quand elle est
  /// présente, elle est affichée à la place de [imageAsset].
  final Uint8List? imageBytes;

  final String? url;
  final List<String> tags;
  final bool isFavorite;

  CampusEvent copyWith({
    String? id,
    String? title,
    String? description,
    EventCategory? category,
    DateTime? start,
    String? location,
    String? imageAsset,
    Uint8List? imageBytes,
    bool clearImageBytes = false,
    String? url,
    List<String>? tags,
    bool? isFavorite,
  }) {
    return CampusEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      start: start ?? this.start,
      location: location ?? this.location,
      imageAsset: imageAsset ?? this.imageAsset,
      imageBytes: clearImageBytes ? null : (imageBytes ?? this.imageBytes),
      url: url ?? this.url,
      tags: tags ?? this.tags,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  /// Sérialisation simple : utile pour un futur stockage local ou une API.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'title': title,
    'description': description,
    'category': category.name,
    'start': start.toIso8601String(),
    'location': location,
    'imageAsset': imageAsset,
    'url': url,
    'tags': tags,
    'isFavorite': isFavorite,
  };

  factory CampusEvent.fromMap(Map<String, dynamic> map) => CampusEvent(
    id: map['id'] as String,
    title: map['title'] as String,
    description: map['description'] as String,
    category: EventCategory.values.byName(map['category'] as String),
    start: DateTime.parse(map['start'] as String),
    location: map['location'] as String,
    imageAsset: map['imageAsset'] as String,
    url: map['url'] as String?,
    tags: List<String>.from(map['tags'] as List<dynamic>? ?? <dynamic>[]),
    isFavorite: map['isFavorite'] as bool? ?? false,
  );

  @override
  String toString() => 'CampusEvent($id: $title)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CampusEvent &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          isFavorite == other.isFavorite;

  @override
  int get hashCode => Object.hash(id, isFavorite);
}

import 'package:campus_buddy/models/campus_event.dart';

/// Arguments typés de la route d'édition d'un événement.
///
/// `event == null` signifie « créer un nouvel événement ».
class EventEditorArguments {
  const EventEditorArguments({this.event});

  final CampusEvent? event;
}

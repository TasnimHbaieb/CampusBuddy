import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:flutter/widgets.dart';

/// Rend le [CampusDataController] accessible à tous les écrans.
///
/// Les widgets qui appellent [of] dépendent de l'état et sont reconstruits
/// automatiquement lorsque les données changent.
class CampusDataScope extends InheritedNotifier<CampusDataController> {
  const CampusDataScope({
    required CampusDataController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static CampusDataController of(BuildContext context) {
    final CampusDataController? controller = maybeOf(context);
    assert(controller != null, 'CampusDataScope absent de l arbre.');
    return controller!;
  }

  static CampusDataController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<CampusDataScope>()
        ?.notifier;
  }
}

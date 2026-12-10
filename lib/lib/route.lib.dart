import 'package:material_ui/material_ui.dart';

class RouteLib {
  static Future<T?> change<T extends Object?>({
    required BuildContext context,
    required String target,
    dynamic arguments,
    bool? safeHistory,
  }) async {
    if (safeHistory == true) {
      return Navigator.pushNamed<T>(context, target, arguments: arguments);
    }

    return Navigator.pushNamedAndRemoveUntil<T>(
      context,
      target,
      (route) => false,
      arguments: arguments,
    );
  }
}
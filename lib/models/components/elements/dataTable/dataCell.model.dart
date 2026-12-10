import 'package:material_ui/material_ui.dart';

class ComponentDataCellModule<T>  {
  final Widget Function(T row) child;

  const ComponentDataCellModule({required this.child});
}
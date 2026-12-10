import 'package:material_ui/material_ui.dart';

class ComponentRadio<T> extends StatelessWidget {
  final String title;
  final void Function(T?) onChanged;
  final T value;
  final T groupValue;

  const ComponentRadio({super.key, required this.title, required this.onChanged, required this.value, required this.groupValue});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => onChanged(value),
      title: Text(title),
      leading: Radio(
        value: value,
        groupValue: groupValue,
        onChanged: onChanged,
      ),
    );
  }
}
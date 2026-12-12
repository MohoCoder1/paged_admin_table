import 'package:flutter/material.dart';

/// Builds the editor of one filter inside the filter dialog.
///
/// Call [onChanged] with the new value, or with null to clear the filter.
typedef FilterEditorBuilder = Widget Function(
  BuildContext context,
  Object? value,
  ValueChanged<Object?> onChanged,
);

/// A filter shown in the table's filter dialog and as a chip when active.
@immutable
class TableFilter {
  /// Creates a filter with a custom editor.
  const TableFilter({
    required this.id,
    required this.label,
    required this.builder,
    this.describe,
  });

  /// A free-text filter.
  factory TableFilter.text({
    required String id,
    required String label,
    String? hint,
  }) {
    return TableFilter(
      id: id,
      label: label,
      builder: (context, value, onChanged) => _TextFilterField(
        label: label,
        hint: hint,
        value: value as String?,
        onChanged: (text) => onChanged(text.trim().isEmpty ? null : text),
      ),
    );
  }

  /// A filter that picks one of [options]. [labelOf] gives each option's
  /// text in the dropdown and in the active chip.
  static TableFilter choice<V extends Object>({
    required String id,
    required String label,
    required List<V> options,
    required String Function(V option) labelOf,
  }) {
    return TableFilter(
      id: id,
      label: label,
      describe: (value) => labelOf(value as V),
      builder: (context, value, onChanged) => DropdownButtonFormField<V>(
        initialValue: value is V ? value : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in options)
            DropdownMenuItem<V>(value: option, child: Text(labelOf(option))),
        ],
        onChanged: onChanged,
      ),
    );
  }

  /// A yes/no filter. Off means "not filtered", not "false".
  factory TableFilter.toggle({required String id, required String label}) {
    return TableFilter(
      id: id,
      label: label,
      describe: (_) => label,
      builder: (context, value, onChanged) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: value == true,
        onChanged: (on) => onChanged(on ? true : null),
      ),
    );
  }

  /// Key in [PageRequest.filters].
  final String id;

  /// Label in the dialog and on the active chip.
  final String label;

  /// Builds the editor.
  final FilterEditorBuilder builder;

  /// Text for an active value on its chip. Defaults to `value.toString()`.
  final String Function(Object value)? describe;

  /// The chip text for an active [value].
  String describeValue(Object value) =>
      describe?.call(value) ?? value.toString();
}

class _TextFilterField extends StatefulWidget {
  const _TextFilterField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
  });

  final String label;
  final String? hint;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  State<_TextFilterField> createState() => _TextFilterFieldState();
}

class _TextFilterFieldState extends State<_TextFilterField> {
  late final TextEditingController _text =
      TextEditingController(text: widget.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _text,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
        ),
        onChanged: widget.onChanged,
      );
}

import 'package:flutter/material.dart';

import '../../data/local/database.dart';
import '../settings/categories/category_manager.dart' show categoryIcon;

class FocusCategoryPicker extends StatelessWidget {
  const FocusCategoryPicker({
    super.key,
    required this.label,
    required this.categories,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<Category> categories;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = categories
        .where((category) => category.id == value)
        .firstOrNull;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DropdownButtonFormField<String?>(
      initialValue: selected?.id,
      isExpanded: true,
      isDense: false,
      itemHeight: null,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        filled: false,
        contentPadding: const EdgeInsetsDirectional.only(end: 8),
        prefixIcon: ExcludeSemantics(
          child: Icon(
            selected == null
                ? Icons.label_outline
                : categoryIcon(selected.icon),
          ),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      items: [
        const DropdownMenuItem(value: null, child: Text('Sin categoría')),
        for (final category in categories)
          DropdownMenuItem(value: category.id, child: Text(category.name)),
      ],
      onChanged: onChanged,
    );
  }
}

class FocusCommentField extends StatelessWidget {
  const FocusCommentField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.enabled = true,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final bool enabled;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    autofocus: autofocus,
    keyboardType: TextInputType.multiline,
    textInputAction: TextInputAction.newline,
    textCapitalization: TextCapitalization.sentences,
    minLines: 2,
    maxLines: 6,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
    ),
  );
}

class FocusRecentComments extends StatelessWidget {
  const FocusRecentComments({
    super.key,
    required this.comments,
    required this.onSelected,
  });

  final List<String> comments;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    if (comments.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            'Comentarios recientes',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 4),
        for (final comment in comments)
          Semantics(
            button: true,
            child: TextButton(
              onPressed: () => onSelected(comment),
              style: TextButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                minimumSize: const Size(48, 48),
                foregroundColor: theme.colorScheme.onSurface,
                padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
              ),
              child: Text(comment, style: theme.textTheme.bodyMedium),
            ),
          ),
      ],
    );
  }
}

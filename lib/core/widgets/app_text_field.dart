import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.obscure = false,
    this.keyboard,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.hint,
    this.helper,
    this.errorText,
    this.forceErrorBorder = false,
    this.labelAbove = false,
    this.prefixIcon,
    this.asSearch = false,
  });

  final String label;
  final TextEditingController? controller;
  final bool obscure;
  final TextInputType? keyboard;
  final bool enabled;
  final int maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final String? hint;
  final String? helper;
  final String? errorText;
  final bool forceErrorBorder;
  final bool labelAbove;
  final IconData? prefixIcon;
  final bool asSearch;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hidden = widget.obscure && !_revealed;
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: c.danger, width: 1.2),
    );
    final field = TextField(
      controller: widget.controller,
      obscureText: hidden,
      keyboardType: widget.keyboard,
      enabled: widget.enabled,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      minLines: widget.minLines,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        labelText: (widget.asSearch || widget.labelAbove) ? null : widget.label,
        hintText: widget.asSearch ? widget.label : widget.hint,
        helperText: widget.helper,
        errorText: widget.errorText,
        enabledBorder: widget.forceErrorBorder ? errorBorder : null,
        focusedBorder: widget.forceErrorBorder ? errorBorder : null,
        prefixIcon: widget.prefixIcon != null
            ? Icon(widget.prefixIcon)
            : (widget.asSearch ? const Icon(Icons.search) : null),
        suffixIcon: widget.obscure
            ? IconButton(
                tooltip: _revealed ? 'Hide password' : 'Show password',
                icon: Icon(
                  _revealed
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => _revealed = !_revealed),
              )
            : null,
      ),
    );
    if (!widget.labelAbove) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: context.text.labelMedium?.copyWith(color: c.muted),
        ),
        const SizedBox(height: AppSpacing.xs),
        field,
      ],
    );
  }
}

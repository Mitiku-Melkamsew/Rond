import 'package:flutter/material.dart';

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
  final IconData? prefixIcon;
  final bool asSearch;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final hidden = widget.obscure && !_revealed;
    return TextField(
      controller: widget.controller,
      obscureText: hidden,
      keyboardType: widget.keyboard,
      enabled: widget.enabled,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      minLines: widget.minLines,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        labelText: widget.asSearch ? null : widget.label,
        hintText: widget.asSearch ? widget.label : widget.hint,
        helperText: widget.helper,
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
  }
}

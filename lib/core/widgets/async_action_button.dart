import 'package:flutter/material.dart';

class AsyncActionButton extends StatelessWidget {
  final bool loading;
  final VoidCallback? onPressed;
  final String label;
  final IconData icon;
  final bool outlined;
  final double height;

  const AsyncActionButton({
    super.key,
    required this.loading,
    required this.onPressed,
    required this.label,
    required this.icon,
    this.outlined = false,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final content = loading
        ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon);

    final button = outlined
        ? OutlinedButton.icon(
            onPressed: onPressed,
            icon: content,
            label: Text(label),
          )
        : ElevatedButton.icon(
            onPressed: onPressed,
            icon: content,
            label: Text(label),
          );

    return SizedBox(height: height, width: double.infinity, child: button);
  }
}

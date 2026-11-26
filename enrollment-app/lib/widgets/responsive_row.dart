import 'package:flutter/material.dart';

/// Moves secondary information below the main content when width or enlarged
/// text makes a side-by-side layout cramped.
class ResponsiveRow extends StatelessWidget {
  final Widget leading;
  final Widget? trailing;

  const ResponsiveRow({
    super.key,
    required this.leading,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) => trailing == null
      ? leading
      : LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (constraints.maxWidth < 280 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [leading, const SizedBox(height: 12), trailing!],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: leading),
                const SizedBox(width: 12),
                trailing!,
              ],
            );
          },
        );
}

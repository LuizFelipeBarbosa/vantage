import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';

class VantageSurface extends StatelessWidget {
  const VantageSurface({
    required this.child,
    this.padding = const EdgeInsets.all(VSpace.l),
    this.margin = EdgeInsets.zero,
    this.borderColor,
    this.backgroundColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? VColors.panel,
        borderRadius: BorderRadius.circular(VRadius.card),
        border: Border.all(color: borderColor ?? VColors.graticule),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 28,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: child,
    );
  }
}

class VantageSectionLabel extends StatelessWidget {
  const VantageSectionLabel({required this.label, this.trailing, super.key});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label.toUpperCase(), style: vMono(11, c: VColors.textFaint)),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

class VantagePill extends StatelessWidget {
  const VantagePill({
    required this.label,
    this.color = VColors.iris,
    this.icon,
    this.onTap,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: VSpace.xs),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 180),
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: vMono(11, c: VColors.text),
          ),
        ),
      ],
    );

    return Material(
      color: color.withValues(alpha: 0.12),
      shape: StadiumBorder(
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: VSpace.m,
            vertical: VSpace.s,
          ),
          child: content,
        ),
      ),
    );
  }
}

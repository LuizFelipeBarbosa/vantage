import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../render/render_data.dart';
import 'vantage_surface.dart';

class LayerRail extends StatelessWidget {
  const LayerRail({
    required this.layers,
    this.onLayerTap,
    this.onAddLayer,
    super.key,
  });

  final List<LayerDescriptor> layers;
  final ValueChanged<LayerDescriptor>? onLayerTap;
  final VoidCallback? onAddLayer;

  @override
  Widget build(BuildContext context) {
    return VantageSurface(
      padding: const EdgeInsets.all(VSpace.s),
      child: Row(
        children: [
          Tooltip(
            message: 'Add layer',
            child: IconButton(
              onPressed: onAddLayer,
              icon: const Icon(Icons.add),
              color: VColors.text,
              style: IconButton.styleFrom(
                backgroundColor: VColors.panel2,
                fixedSize: const Size.square(38),
              ),
            ),
          ),
          const SizedBox(width: VSpace.s),
          Expanded(
            child: layers.isEmpty
                ? Text(
                    'No active layers',
                    style: vMono(11, c: VColors.textFaint),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final layer in layers) ...[
                          _LayerChip(
                            layer: layer,
                            onTap: onLayerTap == null
                                ? null
                                : () => onLayerTap!(layer),
                          ),
                          const SizedBox(width: VSpace.s),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LayerChip extends StatelessWidget {
  const _LayerChip({required this.layer, this.onTap});

  final LayerDescriptor layer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final opacity = layer.active ? 1.0 : 0.42;
    return Opacity(
      opacity: opacity,
      child: Material(
        color: layer.color.withValues(alpha: 0.12),
        shape: StadiumBorder(
          side: BorderSide(color: layer.color.withValues(alpha: 0.54)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VSpace.m,
              vertical: VSpace.s,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: layer.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: VSpace.s),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    layer.label,
                    overflow: TextOverflow.ellipsis,
                    style: vMono(11, c: VColors.text),
                  ),
                ),
                const SizedBox(width: VSpace.s),
                Text(layer.kind, style: vMono(9, c: VColors.textFaint)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

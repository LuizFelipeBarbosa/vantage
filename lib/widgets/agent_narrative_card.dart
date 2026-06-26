import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../models/models.dart';
import 'vantage_surface.dart';

class AgentNarrativeCard extends StatelessWidget {
  const AgentNarrativeCard({required this.spec, this.onEvidenceTap, super.key});

  final AgentNarrativeSpec spec;
  final ValueChanged<Evidence>? onEvidenceTap;

  @override
  Widget build(BuildContext context) {
    final color = _confidenceColor(spec.confidence);

    return VantageSurface(
      borderColor: color.withValues(alpha: 0.55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VantageSectionLabel(
            label: 'Agent narrative',
            trailing: VantagePill(
              label: _confidenceLabel(spec.confidence),
              color: color,
              icon: Icons.ssid_chart,
            ),
          ),
          const SizedBox(height: VSpace.l),
          Text(
            spec.text.isEmpty ? 'No explanation returned.' : spec.text,
            style: vRead(20).copyWith(height: 1.45),
          ),
          if (spec.caveat != null && spec.caveat!.isNotEmpty) ...[
            const SizedBox(height: VSpace.l),
            DecoratedBox(
              decoration: BoxDecoration(
                color: VColors.panel2.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(VRadius.ctrl),
                border: Border.all(color: VColors.graticule),
              ),
              child: Padding(
                padding: const EdgeInsets.all(VSpace.m),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 18, color: VColors.textDim),
                    const SizedBox(width: VSpace.s),
                    Expanded(
                      child: Text(
                        spec.caveat!,
                        style: vUi(
                          13,
                          c: VColors.textDim,
                        ).copyWith(height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (spec.evidence.isNotEmpty) ...[
            const SizedBox(height: VSpace.l),
            Wrap(
              spacing: VSpace.s,
              runSpacing: VSpace.s,
              children: [
                for (final evidence in spec.evidence)
                  VantagePill(
                    label: evidence.label.isEmpty
                        ? evidence.ref
                        : evidence.label,
                    color: VColors.lNews,
                    icon: Icons.link,
                    onTap: onEvidenceTap == null
                        ? null
                        : () => onEvidenceTap!(evidence),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _confidenceLabel(Confidence confidence) {
    return switch (confidence) {
      Confidence.low => 'low confidence',
      Confidence.medium => 'medium confidence',
      Confidence.high => 'high confidence',
    };
  }

  Color _confidenceColor(Confidence confidence) {
    return switch (confidence) {
      Confidence.low => VColors.fall,
      Confidence.medium => VColors.iris,
      Confidence.high => VColors.resolved,
    };
  }
}

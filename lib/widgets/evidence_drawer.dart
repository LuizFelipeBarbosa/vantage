import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../render/render_data.dart';
import 'vantage_surface.dart';

Future<void> showEvidenceDrawer(
  BuildContext context, {
  required List<EvidenceItem> evidence,
  String title = 'Evidence',
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.58,
        minChildSize: 0.32,
        maxChildSize: 0.86,
        builder: (context, controller) {
          return EvidenceDrawer(
            title: title,
            evidence: evidence,
            scrollController: controller,
            modal: true,
          );
        },
      );
    },
  );
}

class EvidenceDrawer extends StatelessWidget {
  const EvidenceDrawer({
    required this.evidence,
    this.title = 'Evidence',
    this.scrollController,
    this.modal = false,
    super.key,
  });

  final String title;
  final List<EvidenceItem> evidence;
  final ScrollController? scrollController;
  final bool modal;

  @override
  Widget build(BuildContext context) {
    final drawer = DecoratedBox(
      decoration: BoxDecoration(
        color: VColors.panel,
        borderRadius: modal
            ? const BorderRadius.vertical(top: Radius.circular(VRadius.card))
            : BorderRadius.circular(VRadius.card),
        border: modal
            ? const Border(top: BorderSide(color: VColors.graticule))
            : Border.all(color: VColors.graticule),
      ),
      child: Column(
        children: [
          if (modal) ...[
            const SizedBox(height: VSpace.s),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: VColors.textFaint,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VSpace.l,
              VSpace.l,
              VSpace.l,
              VSpace.s,
            ),
            child: VantageSectionLabel(
              label: title,
              trailing: Text(
                '${evidence.length} refs',
                style: vMono(11, c: VColors.textFaint),
              ),
            ),
          ),
          Expanded(
            child: evidence.isEmpty
                ? Center(
                    child: Text(
                      'No provenance attached.',
                      style: vUi(14, c: VColors.textFaint),
                    ),
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      VSpace.l,
                      VSpace.s,
                      VSpace.l,
                      VSpace.xxl,
                    ),
                    itemBuilder: (context, index) {
                      return _EvidenceTile(item: evidence[index]);
                    },
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: VSpace.m),
                    itemCount: evidence.length,
                  ),
          ),
        ],
      ),
    );

    if (modal) {
      return drawer;
    }

    return SizedBox(height: 420, child: drawer);
  }
}

class _EvidenceTile extends StatelessWidget {
  const _EvidenceTile({required this.item});

  final EvidenceItem item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VColors.panel2.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(VRadius.ctrl),
        border: Border.all(color: VColors.graticule),
      ),
      child: Padding(
        padding: const EdgeInsets.all(VSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(item.label, style: vUi(15, w: FontWeight.w600)),
                ),
                const SizedBox(width: VSpace.s),
                Text(item.ref, style: vMono(10, c: VColors.textFaint)),
              ],
            ),
            if (item.description != null && item.description!.isNotEmpty) ...[
              const SizedBox(height: VSpace.s),
              Text(
                item.description!,
                style: vUi(13, c: VColors.textDim).copyWith(height: 1.35),
              ),
            ],
            if (item.sourceUrl != null && item.sourceUrl!.isNotEmpty) ...[
              const SizedBox(height: VSpace.s),
              Text(
                item.sourceUrl!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: vMono(11, c: VColors.lNews),
              ),
            ],
            if (item.caveat != null && item.caveat!.isNotEmpty) ...[
              const SizedBox(height: VSpace.s),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber,
                    size: 16,
                    color: VColors.fall,
                  ),
                  const SizedBox(width: VSpace.s),
                  Expanded(
                    child: Text(
                      item.caveat!,
                      style: vUi(12, c: VColors.textDim).copyWith(height: 1.3),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import 'vantage_surface.dart';

class AskBar extends StatefulWidget {
  const AskBar({
    this.onSubmitted,
    this.hintText = 'Ask Vantage',
    this.enabled = true,
    this.loading = false,
    this.suggestions = const <String>[
      'Explain latest move',
      'Show similar resolved markets',
    ],
    super.key,
  });

  final ValueChanged<String>? onSubmitted;
  final String hintText;
  final bool enabled;
  final bool loading;
  final List<String> suggestions;

  @override
  State<AskBar> createState() => _AskBarState();
}

class _AskBarState extends State<AskBar> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit([String? value]) {
    final text = (value ?? _controller.text).trim();
    if (text.isEmpty || widget.loading || !widget.enabled) {
      return;
    }
    widget.onSubmitted?.call(text);
    _controller.clear();
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return VantageSurface(
      padding: const EdgeInsets.all(VSpace.s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled && !widget.loading,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _submit,
                  style: vUi(15),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    prefixIcon: const Icon(Icons.auto_awesome),
                    prefixIconColor: VColors.iris,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: VSpace.m,
                      vertical: VSpace.m,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: VSpace.s),
              Tooltip(
                message: 'Send',
                child: IconButton.filled(
                  onPressed: widget.enabled && !widget.loading
                      ? () => _submit()
                      : null,
                  icon: widget.loading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_upward),
                  style: IconButton.styleFrom(
                    backgroundColor: VColors.rise,
                    foregroundColor: VColors.ink,
                    disabledBackgroundColor: VColors.graticule,
                    fixedSize: const Size.square(48),
                  ),
                ),
              ),
            ],
          ),
          if (widget.suggestions.isNotEmpty) ...[
            const SizedBox(height: VSpace.s),
            Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final suggestion in widget.suggestions) ...[
                      VantagePill(
                        label: suggestion,
                        color: VColors.iris,
                        icon: Icons.bolt,
                        onTap: widget.enabled && !widget.loading
                            ? () => _submit(suggestion)
                            : null,
                      ),
                      const SizedBox(width: VSpace.s),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

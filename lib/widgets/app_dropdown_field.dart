import 'package:flutter/material.dart';

/// In-place dropdown whose menu is clipped to the field instead of an overlay.
class AppDropdownField<T> extends StatefulWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.itemBuilder,
    this.menuMaxHeight = 220,
  });

  final String label;
  final T value;
  final List<T> items;
  final ValueChanged<T> onChanged;
  final Widget Function(BuildContext context, T item, bool selected) itemBuilder;
  final double menuMaxHeight;

  @override
  State<AppDropdownField<T>> createState() => _AppDropdownFieldState<T>();
}

class _AppDropdownFieldState<T> extends State<AppDropdownField<T>> {
  bool _open = false;

  @override
  void didUpdateWidget(covariant AppDropdownField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _open = false;
    }
  }

  void _toggle() {
    setState(() => _open = !_open);
  }

  void _select(T item) {
    widget.onChanged(item);
    setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.items.contains(widget.value)
        ? widget.value
        : widget.items.first;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.hardEdge,
      child: Material(
        color: const Color(0xFFF3F4F5),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: _open
              ? const BorderSide(color: Color(0xFF2036BD), width: 1.5)
              : BorderSide.none,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: _toggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            widget.label,
                            style: TextStyle(
                              color: _open
                                  ? const Color(0xFF2036BD)
                                  : const Color(0xFF60616D),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          widget.itemBuilder(context, selected, true),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF60616D),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_open) ...[
              const Divider(height: 1, color: Color(0xFFE4E5E7)),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: widget.menuMaxHeight),
                child: ListView.builder(
                  shrinkWrap: true,
                  primary: false,
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
                  itemCount: widget.items.length,
                  itemBuilder: (context, index) {
                    final item = widget.items[index];
                    final isSelected = item == selected;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _select(item),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: widget.itemBuilder(
                                context,
                                item,
                                isSelected,
                              ),
                            ),
                            if (isSelected)
                              const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Color(0xFF2036BD),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

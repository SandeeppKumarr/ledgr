import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vault_haptics.dart';
import '../../../widgets/glass_card.dart';

class SearchFilterBar extends StatefulWidget {
  final ValueChanged<String> onChanged;
  final String query;

  const SearchFilterBar({
    super.key,
    required this.onChanged,
    this.query = '',
  });

  @override
  State<SearchFilterBar> createState() => _SearchFilterBarState();
}

class _SearchFilterBarState extends State<SearchFilterBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant SearchFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _controller.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        borderRadius: 18,
        child: Row(
          children: [
            const Icon(
              Icons.search_rounded,
              color: AppColors.textSecondary,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: (value) {
                  setState(() {});
                  widget.onChanged(value);
                },
                textAlignVertical: TextAlignVertical.center,
                cursorColor: AppColors.textPrimary.withValues(alpha: 0.85),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.1,
                ),
                decoration: const InputDecoration(
                  hintText: 'Search transactions, payees, accounts...',
                  hintStyle: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
            if (hasText)
              GestureDetector(
                onTap: () {
                  VaultHaptics.selection();
                  _controller.clear();
                  setState(() {});
                  widget.onChanged('');
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.close_rounded,
                    size: 13.5,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

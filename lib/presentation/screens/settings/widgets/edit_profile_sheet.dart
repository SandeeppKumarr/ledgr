import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../state/vault_state.dart';
import '../../../widgets/ledgr_avatar.dart';

/// Sleek neutral-cool obsidian modal sheet for editing the offline profile
/// display name and choosing one of the 10 selectable [LedgrAvatar] emblems.
class EditProfileSheet extends StatefulWidget {
  final VaultState vaultState;

  const EditProfileSheet({
    super.key,
    required this.vaultState,
  });

  static Future<void> show(BuildContext context, VaultState vaultState) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) => EditProfileSheet(vaultState: vaultState),
    );
  }

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  late final TextEditingController _nameController;
  late int _selectedAvatar;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.vaultState.displayName);
    _selectedAvatar =
        widget.vaultState.avatarIndex.clamp(0, LedgrAvatar.count - 1);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _hapticSelection() {
    if (widget.vaultState.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _hapticLight() {
    if (widget.vaultState.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    _hapticLight();
    setState(() => _isSaving = true);

    final trimmed = _nameController.text.trim();
    final finalName = trimmed.isEmpty ? 'Ledgr Vault' : trimmed;

    await widget.vaultState.updatePreferences(
      displayName: finalName,
      avatarIndex: _selectedAvatar,
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildAvatarTile(int index) {
    final isSelected = _selectedAvatar == index;
    final name = LedgrAvatar.names[index];

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_selectedAvatar == index) return;
          _hapticSelection();
          setState(() => _selectedAvatar = index);
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.10)
                : Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? Colors.white.withValues(alpha: 0.30)
                  : Colors.white.withValues(alpha: 0.07),
              width: isSelected ? 1.1 : 0.8,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                scale: isSelected ? 1.05 : 1.0,
                child: LedgrAvatar(
                  index: index,
                  size: 44,
                  isSelected: isSelected,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 9.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarRow(int startIndex) {
    final children = <Widget>[];
    for (int i = 0; i < 5; i++) {
      if (i > 0) children.add(const SizedBox(width: 6));
      children.add(_buildAvatarTile(startIndex + i));
    }
    return Row(children: children);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final bottomSafe = mediaQuery.viewPadding.bottom;
    final bottomPad =
        (bottomSafe > 16 ? bottomSafe : 16.0) + 4.0;
    final emblemNum = (_selectedAvatar + 1).toString().padLeft(2, '0');
    final emblemName = LedgrAvatar.names[_selectedAvatar];

    return RepaintBoundary(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.88,
              ),
              decoration: BoxDecoration(
                color: const Color(0xEB0E1117),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1.0,
                  ),
                  left: BorderSide(
                    color: Colors.white.withValues(alpha: 0.10),
                    width: 1.0,
                  ),
                  right: BorderSide(
                    color: Colors.white.withValues(alpha: 0.10),
                    width: 1.0,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle + Sheet title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 16, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Text(
                              'Edit Profile',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const Spacer(),
                            Material(
                              color: Colors.white.withValues(alpha: 0.06),
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  width: 0.9,
                                ),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  _hapticLight();
                                  Navigator.of(context).pop();
                                },
                                child: const SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    color: Colors.white.withValues(alpha: 0.07),
                    height: 1,
                    indent: 20,
                    endIndent: 20,
                  ),

                  // Scrollable editor content
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Live Avatar Preview + Name Input
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              LedgrAvatar(
                                index: _selectedAvatar,
                                size: 72,
                                isSelected: true,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'DISPLAY NAME',
                                      style: TextStyle(
                                        fontFamily: 'PlusJakartaSans',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.2,
                                        color:
                                            Colors.white.withValues(alpha: 0.44),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: _nameController,
                                      maxLength: 28,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      cursorColor: AppColors.textPrimary,
                                      style: const TextStyle(
                                        fontFamily: 'PlusJakartaSans',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Ledgr Vault',
                                        hintStyle: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.30),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        counterText: '',
                                        isDense: true,
                                        filled: true,
                                        fillColor:
                                            Colors.white.withValues(alpha: 0.06),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          borderSide: BorderSide(
                                            color: Colors.white
                                                .withValues(alpha: 0.12),
                                            width: 1.0,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          borderSide: BorderSide(
                                            color: Colors.white
                                                .withValues(alpha: 0.32),
                                            width: 1.1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // Avatar Picker Header
                          Row(
                            children: [
                              Text(
                                'SELECT EMBLEM',
                                style: TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: Colors.white.withValues(alpha: 0.44),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  '$emblemName · $emblemNum/${LedgrAvatar.count}',
                                  style: const TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // 5 × 2 Avatar Grid
                          _buildAvatarRow(0),
                          const SizedBox(height: 8),
                          _buildAvatarRow(5),

                          const SizedBox(height: 14),

                          // Nano Banana 3 drop-in note
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.035),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 14,
                                  color: Colors.white.withValues(alpha: 0.50),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Custom Nano Banana 3 avatars drop into assets/images/avatar_01..10.png.',
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 11,
                                      height: 1.38,
                                      color:
                                          Colors.white.withValues(alpha: 0.52),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Sticky pinned CTA footer (>= 16dp bottom clearance)
                  Container(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPad),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withValues(alpha: 0.07),
                          width: 1.0,
                        ),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: Material(
                        color: AppColors.emerald.withValues(alpha: 0.18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: AppColors.emerald.withValues(alpha: 0.45),
                            width: 1.0,
                          ),
                        ),
                        child: InkWell(
                          onTap: _isSaving ? null : _save,
                          borderRadius: BorderRadius.circular(14),
                          child: Center(
                            child: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.textPrimary,
                                    ),
                                  )
                                : const Text(
                                    'Save Profile',
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' hide GlassCard;
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/vault_haptics.dart';
import '../../../domain/models/models.dart';
import '../../../state/vault_state.dart';
import '../../widgets/ambient_glow_orbs.dart';
import '../../widgets/floating_plus_morph.dart';
import '../../widgets/glass_card.dart';

enum _SplitFilter { active, settled, all }

class SplitScreen extends StatefulWidget {
  final VaultState vaultState;

  const SplitScreen({
    super.key,
    required this.vaultState,
  });

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  final FloatingPlusMorphController _morphController =
      FloatingPlusMorphController();
  SplitEntry? _editingEntry;
  _SplitFilter _filter = _SplitFilter.active;

  static LiquidGlassSettings get _headerGlassSettings => LiquidGlassSettings(
        glassColor: AppColors.isLight
            ? const Color(0x14FFFFFF)
            : const Color(0x0AFFFFFF),
        thickness: 24,
        blur: 1.5,
        chromaticAberration: 0.015,
        saturation: AppColors.isLight ? 1.25 : 1.6,
        lightIntensity: AppColors.isLight ? 0.25 : 0.15,
        ambientStrength: AppColors.isLight ? 0.22 : 0.2,
      );

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showToast({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 11.5,
                        color: AppColors.ink(0.62),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.sheetSurface,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.ink(0.14), width: 1.0),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Aggregates net balance per friend across all unsettled splits.
  /// Positive = they owe you; Negative = you owe them.
  Map<String, int> _computePersonBalances(List<SplitEntry> entries) {
    final balances = <String, int>{};
    for (final entry in entries) {
      if (entry.paidByMe) {
        for (final s in entry.shares) {
          if (!s.isSettled) {
            balances[s.personName] = (balances[s.personName] ?? 0) + s.amountCents;
          }
        }
      } else {
        final payer = entry.payerName.trim().isNotEmpty
            ? entry.payerName.trim()
            : 'Friend';
        final unsettled = entry.unsettledCents;
        if (unsettled > 0) {
          balances[payer] = (balances[payer] ?? 0) - unsettled;
        }
      }
    }
    return balances;
  }

  Future<void> _copySummary(SplitEntry entry) async {
    VaultHaptics.light();
    final buf = StringBuffer()
      ..writeln('${entry.title} — ${CurrencyFormatter.formatCents(entry.totalCents)}')
      ..writeln(
        entry.paidByMe
            ? 'Paid by me'
            : 'Paid by ${entry.payerName.isNotEmpty ? entry.payerName : "Friend"}',
      );
    for (final s in entry.shares) {
      final status = s.isSettled ? ' (Settled)' : ' (Pending)';
      buf.writeln('• ${s.personName}: ${CurrencyFormatter.formatCents(s.amountCents)}$status');
    }
    await Clipboard.setData(ClipboardData(text: buf.toString().trim()));
    if (!mounted) return;
    _showToast(
      icon: Icons.copy_rounded,
      iconColor: AppColors.emerald,
      title: 'Summary Copied',
      subtitle: 'Ready to paste into WhatsApp or SMS.',
    );
  }

  void _openSettleSheet({
    required SplitEntry entry,
    SplitShare? singleShare,
  }) {
    VaultHaptics.light();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.sheetBackdrop,
      builder: (_) => _SettleSheet(
        vaultState: widget.vaultState,
        entry: entry,
        singleShare: singleShare,
        onSettled: (msg) {
          _showToast(
            icon: Icons.check_circle_rounded,
            iconColor: AppColors.emerald,
            title: msg,
          );
        },
      ),
    );
  }

  void _openSplitForm({SplitEntry? existing}) {
    VaultHaptics.light();
    setState(() => _editingEntry = existing);
    _morphController.open();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const AmbientGlowOrbs(),
          SafeArea(
            bottom: false,
            child: AnimatedBuilder(
              animation: widget.vaultState,
              builder: (context, _) {
                final entries = widget.vaultState.splitEntries;
                final personBalances = _computePersonBalances(entries);

                int owedToMe = 0;
                int iOwe = 0;
                for (final val in personBalances.values) {
                  if (val > 0) {
                    owedToMe += val;
                  } else if (val < 0) {
                    iOwe += -val;
                  }
                }
                final net = owedToMe - iOwe;

                final activeCount = entries.where((e) => !e.isFullySettled).length;
                final settledCount = entries.length - activeCount;

                final filtered = entries.where((e) {
                  switch (_filter) {
                    case _SplitFilter.active:
                      return !e.isFullySettled;
                    case _SplitFilter.settled:
                      return e.isFullySettled;
                    case _SplitFilter.all:
                      return true;
                  }
                }).toList()
                  ..sort((a, b) => b.dateMs.compareTo(a.dateMs));

                final sortedPeople = personBalances.entries.toList()
                  ..sort((a, b) => b.value.abs().compareTo(a.value.abs()));

                return Stack(
                  children: [
                    Column(
                      children: [
                        // Pinned Header (exact Accounts screen style)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                          child: Row(
                            children: [
                              AdaptiveLiquidGlassLayer(
                                settings: _headerGlassSettings,
                                quality: GlassQuality.premium,
                                child: GlassButton.custom(
                                  onTap: () {
                                    VaultHaptics.light();
                                    Navigator.of(context).pop();
                                  },
                                  width: 40,
                                  height: 40,
                                  shape: const LiquidOval(),
                                  settings: _headerGlassSettings,
                                  quality: GlassQuality.premium,
                                  ambientBaseLight: 0.0,
                                  glowRadius: 0.0,
                                  glowOpacity: 0.0,
                                  child: Center(
                                    child: Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      color: AppColors.textPrimary,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Split & IOUs',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    color: AppColors.textPrimary,
                                    fontFamily: 'PlusJakartaSans',
                                  ),
                                ),
                              ),
                              AdaptiveLiquidGlassLayer(
                                settings: _headerGlassSettings,
                                quality: GlassQuality.premium,
                                child: AdaptiveGlass.grouped(
                                  shape: const LiquidRoundedRectangle(
                                    borderRadius: 16,
                                  ),
                                  quality: GlassQuality.premium,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      '$activeCount open ${activeCount == 1 ? 'split' : 'splits'}',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'PlusJakartaSans',
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Expanded(
                          child: ClipRect(
                            key: _viewportKey,
                            child: ScrollViewportBoundary(
                              controller: _scrollController,
                              viewportKey: _viewportKey,
                              child: ListView(
                                controller: _scrollController,
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  108,
                                ),
                            children: [
                              // Hero Net Balance Card
                              GlassCard(
                                borderRadius: 24,
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      net > 0
                                          ? 'NET OWED TO YOU'
                                          : (net < 0
                                              ? 'NET YOU OWE'
                                              : 'ALL SETTLED UP'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.2,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      net == 0
                                          ? CurrencyFormatter.formatCents(0)
                                          : '${net > 0 ? '+' : '-'}${CurrencyFormatter.formatCents(net.abs())}',
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1.0,
                                        color: net > 0
                                            ? AppColors.emerald
                                            : (net < 0
                                                ? AppColors.coralText
                                                : AppColors.textPrimary),
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _SplitStatBox(
                                            label: 'OWED TO YOU',
                                            value: CurrencyFormatter.formatCents(
                                              owedToMe,
                                            ),
                                            color: AppColors.emerald,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _SplitStatBox(
                                            label: 'YOU OWE',
                                            value: CurrencyFormatter.formatCents(iOwe),
                                            color: AppColors.coralText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              // People Balances Strip
                              if (sortedPeople.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text(
                                  'PEOPLE',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  child: Row(
                                    children: sortedPeople.map((p) {
                                      final owed = p.value > 0;
                                      final c = owed
                                          ? AppColors.emerald
                                          : AppColors.coralText;
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 10),
                                        child: GlassCard(
                                          borderRadius: 16,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 13,
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 30,
                                                height: 30,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: c.withValues(alpha: 0.14),
                                                  border: Border.all(
                                                    color: c.withValues(
                                                      alpha: 0.35,
                                                    ),
                                                  ),
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  p.key.isNotEmpty
                                                      ? p.key[0].toUpperCase()
                                                      : '?',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: c,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 9),
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    p.key,
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${owed ? 'owes' : 'you owe'} ${CurrencyFormatter.formatCents(p.value.abs())}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: c,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 14),

                              // Filter Pills
                              Row(
                                children: [
                                  _SplitFilterPill(
                                    label: 'Active ($activeCount)',
                                    selected: _filter == _SplitFilter.active,
                                    onTap: () => setState(
                                      () => _filter = _SplitFilter.active,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _SplitFilterPill(
                                    label: 'Settled ($settledCount)',
                                    selected: _filter == _SplitFilter.settled,
                                    onTap: () => setState(
                                      () => _filter = _SplitFilter.settled,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _SplitFilterPill(
                                    label: 'All (${entries.length})',
                                    selected: _filter == _SplitFilter.all,
                                    onTap: () => setState(
                                      () => _filter = _SplitFilter.all,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              if (filtered.isEmpty)
                                _buildEmpty(entries.isEmpty)
                              else
                                ...filtered.map(
                                  (entry) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _SplitEntryCard(
                                      entry: entry,
                                      onEdit: () =>
                                          _openSplitForm(existing: entry),
                                      onCopy: () => _copySummary(entry),
                                      onSettleShare: (share) =>
                                          _openSettleSheet(
                                        entry: entry,
                                        singleShare: share,
                                      ),
                                      onSettleAll: () => _openSettleSheet(
                                        entry: entry,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                      ],
                    ),
                    // Single Floating Bottom-Right '+' Droplet (exact Accounts screen style)
                    FloatingPlusMorph(
                      controller: _morphController,
                      onFabTap: () => _openSplitForm(),
                      cardHeight: 520.0,
                      cardBuilder: (close) => _SplitFormSheet(
                        key: ValueKey(_editingEntry?.id ?? 'new_split'),
                        vaultState: widget.vaultState,
                        existing: _editingEntry,
                        isEmbedded: true,
                        onClose: close,
                        onSaved: (isNew, entry) {
                          _showToast(
                            icon: Icons.call_split_rounded,
                            iconColor: AppColors.emerald,
                            title: isNew
                                ? 'Added "${entry.title}"'
                                : 'Updated "${entry.title}"',
                            subtitle:
                                '${CurrencyFormatter.formatCents(entry.totalCents)} split with ${entry.shares.length} ${entry.shares.length == 1 ? 'person' : 'people'}',
                          );
                        },
                        onDeleted: (entry) {
                          _showToast(
                            icon: Icons.delete_outline_rounded,
                            iconColor: AppColors.coralText,
                            title: 'Deleted "${entry.title}"',
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(bool noSplitsAtAll) {
    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.ink(0.06),
              border: Border.all(color: AppColors.ink(0.12)),
            ),
            child: Icon(
              Icons.call_split_rounded,
              size: 24,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            noSplitsAtAll ? 'No shared bills yet' : 'Nothing here',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            noSplitsAtAll
                ? 'Split dinners, trips, or rent equally (penny-exact) or with custom amounts. Tap + in the bottom-right to start.'
                : 'No splits match this filter right now.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitEntryCard extends StatelessWidget {
  final SplitEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onCopy;
  final ValueChanged<SplitShare> onSettleShare;
  final VoidCallback onSettleAll;

  const _SplitEntryCard({
    required this.entry,
    required this.onEdit,
    required this.onCopy,
    required this.onSettleShare,
    required this.onSettleAll,
  });

  static final DateFormat _dateFmt = DateFormat('MMM d');

  @override
  Widget build(BuildContext context) {
    final settled = entry.isFullySettled;
    final dateStr =
        _dateFmt.format(DateTime.fromMillisecondsSinceEpoch(entry.dateMs));
    final accent = settled
        ? AppColors.textMuted
        : (entry.paidByMe ? AppColors.emerald : AppColors.coralText);

    return GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.paidByMe ? 'You paid' : '${entry.payerName.isNotEmpty ? entry.payerName : "Friend"} paid'} · $dateStr · ${entry.settledCount}/${entry.shares.length} settled',
                      style: TextStyle(
                        fontSize: 11.8,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatCents(entry.totalCents),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    settled
                        ? 'Settled'
                        : '${CurrencyFormatter.formatCents(entry.unsettledCents)} pending',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Individual shares chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: entry.shares.map((s) {
              return GestureDetector(
                onTap: s.isSettled ? null : () => onSettleShare(s),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: s.isSettled
                        ? AppColors.ink(0.05)
                        : accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: s.isSettled
                          ? AppColors.ink(0.10)
                          : accent.withValues(alpha: 0.35),
                      width: 0.85,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        s.isSettled
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 13,
                        color: s.isSettled ? AppColors.textMuted : accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${s.personName} · ${CurrencyFormatter.formatCents(s.amountCents)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          decoration: s.isSettled
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: s.isSettled
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!settled) ...[
                Expanded(
                  child: Material(
                    color: accent.withValues(alpha: 0.14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: accent.withValues(alpha: 0.38),
                        width: 0.9,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onSettleAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.5),
                        child: Center(
                          child: Text(
                            'Settle Remaining',
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              _SmallIconBtn(
                icon: Icons.copy_rounded,
                onTap: onCopy,
              ),
              const SizedBox(width: 8),
              _SmallIconBtn(
                icon: Icons.edit_outlined,
                onTap: onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettleSheet extends StatefulWidget {
  final VaultState vaultState;
  final SplitEntry entry;
  final SplitShare? singleShare;
  final ValueChanged<String> onSettled;

  const _SettleSheet({
    required this.vaultState,
    required this.entry,
    this.singleShare,
    required this.onSettled,
  });

  @override
  State<_SettleSheet> createState() => _SettleSheetState();
}

class _SettleSheetState extends State<_SettleSheet> {
  bool _recordTx = true;
  late String? _accountId;

  @override
  void initState() {
    super.initState();
    final accs = widget.vaultState.accounts;
    _accountId = (widget.entry.accountId != null &&
            accs.any((a) => a.id == widget.entry.accountId))
        ? widget.entry.accountId
        : (accs.isNotEmpty ? accs.first.id : null);
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;
    final amount = widget.singleShare?.amountCents ?? widget.entry.unsettledCents;
    final targetLabel = widget.singleShare != null
        ? widget.singleShare!.personName
        : 'all remaining shares';
    final accounts = widget.vaultState.accounts;

    return _FrostedGlassModalShell(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          (bottomSafe > 16 ? bottomSafe : 16) + 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.ink(0.24),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Settle ${CurrencyFormatter.formatCents(amount)}',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.entry.paidByMe
                  ? 'Mark $targetLabel as paid back for "${widget.entry.title}".'
                  : 'Mark that you paid $targetLabel for "${widget.entry.title}".',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            if (accounts.isNotEmpty) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.pillFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.ink(0.10)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Record in Ledger',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            widget.entry.paidByMe
                                ? 'Logs as Income reimbursement'
                                : 'Logs as Expense repayment',
                            style: TextStyle(
                              fontSize: 11.2,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _recordTx,
                      activeTrackColor:
                          AppColors.emerald.withValues(alpha: 0.45),
                      activeThumbColor: AppColors.emerald,
                      onChanged: (v) => setState(() => _recordTx = v),
                    ),
                  ],
                ),
              ),
              if (_recordTx) ...[
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: accounts.map((a) {
                      final sel = _accountId == a.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _accountId = a.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppColors.emerald.withValues(alpha: 0.16)
                                  : AppColors.pillFill,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: sel
                                    ? AppColors.emerald.withValues(alpha: 0.48)
                                    : AppColors.ink(0.10),
                              ),
                            ),
                            child: Text(
                              a.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight:
                                    sel ? FontWeight.w700 : FontWeight.w500,
                                color: sel
                                    ? AppColors.emerald
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: BorderSide(color: AppColors.ink(0.16)),
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      VaultHaptics.medium();
                      if (widget.singleShare != null) {
                        await widget.vaultState.settleSplitShare(
                          splitId: widget.entry.id,
                          personName: widget.singleShare!.personName,
                          recordTransaction: _recordTx && accounts.isNotEmpty,
                          accountId: _accountId,
                        );
                      } else {
                        await widget.vaultState.settleAllSplitShares(
                          splitId: widget.entry.id,
                          recordTransaction: _recordTx && accounts.isNotEmpty,
                          accountId: _accountId,
                        );
                      }
                      if (!mounted) return;
                      Navigator.of(context).pop();
                      widget.onSettled(
                        widget.singleShare != null
                            ? '${widget.singleShare!.personName} settled!'
                            : 'Bill fully settled!',
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Confirm Settle',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SplitFormSheet extends StatefulWidget {
  final VaultState vaultState;
  final SplitEntry? existing;
  final bool isEmbedded;
  final VoidCallback? onClose;
  final void Function(bool isNew, SplitEntry entry) onSaved;
  final void Function(SplitEntry entry) onDeleted;

  const _SplitFormSheet({
    super.key,
    required this.vaultState,
    this.existing,
    this.isEmbedded = false,
    this.onClose,
    required this.onSaved,
    required this.onDeleted,
  });

  @override
  State<_SplitFormSheet> createState() => _SplitFormSheetState();
}

class _SplitFormSheetState extends State<_SplitFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _totalCtrl;
  late final TextEditingController _payerCtrl;
  late final TextEditingController _personAddCtrl;
  late bool _paidByMe;
  bool _equalSplit = true;
  late final List<String> _people;
  late final Map<String, TextEditingController> _customCtrls = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _titleCtrl = TextEditingController(text: ex?.title ?? '');
    _totalCtrl = TextEditingController(
      text: ex != null ? (ex.totalCents / 100.0).toStringAsFixed(2) : '',
    );
    _payerCtrl = TextEditingController(text: ex?.payerName ?? '');
    _personAddCtrl = TextEditingController();
    _paidByMe = ex?.paidByMe ?? true;
    _people = ex != null
        ? ex.shares.map((s) => s.personName).toList()
        : <String>[];
    if (ex != null) {
      for (final s in ex.shares) {
        _customCtrls[s.personName] = TextEditingController(
          text: (s.amountCents / 100.0).toStringAsFixed(2),
        );
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _totalCtrl.dispose();
    _payerCtrl.dispose();
    _personAddCtrl.dispose();
    for (final c in _customCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _addPerson() {
    final name = _personAddCtrl.text.trim();
    if (name.isEmpty) return;
    if (_people.any((p) => p.toLowerCase() == name.toLowerCase())) {
      _personAddCtrl.clear();
      return;
    }
    setState(() {
      _people.add(name);
      _customCtrls[name] = TextEditingController();
      _personAddCtrl.clear();
      _error = null;
    });
  }

  int get _totalCents {
    final raw = double.tryParse(_totalCtrl.text.trim().replaceAll(',', ''));
    if (raw == null || raw <= 0) return 0;
    return (raw * 100).round();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final total = _totalCents;
    if (title.isEmpty) {
      setState(() => _error = 'Enter a bill name (e.g., Dinner, Goa Trip).');
      return;
    }
    if (total <= 0) {
      setState(() => _error = 'Enter a valid total bill amount.');
      return;
    }
    if (_paidByMe && _people.isEmpty) {
      setState(() => _error = 'Add at least 1 person to split with.');
      return;
    }
    if (!_paidByMe && _payerCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter who paid the bill.');
      return;
    }

    final existingByName = {
      for (final s in widget.existing?.shares ?? const <SplitShare>[])
        s.personName: s,
    };

    final shares = <SplitShare>[];
    if (_paidByMe) {
      if (_equalSplit) {
        final dist = SplitEntry.distributeEqual(total, _people.length + 1);
        for (int i = 0; i < _people.length; i++) {
          final p = _people[i];
          final prev = existingByName[p];
          shares.add(
            SplitShare(
              personName: p,
              amountCents: dist[i + 1], // index 0 is "You"
              isSettled: prev?.isSettled ?? false,
              settledAtMs: prev?.settledAtMs,
            ),
          );
        }
      } else {
        for (final p in _people) {
          final raw = double.tryParse(
            (_customCtrls[p]?.text ?? '').trim().replaceAll(',', ''),
          );
          if (raw == null || raw <= 0) {
            setState(() => _error = 'Enter a valid share amount for $p.');
            return;
          }
          final prev = existingByName[p];
          shares.add(
            SplitShare(
              personName: p,
              amountCents: (raw * 100).round(),
              isSettled: prev?.isSettled ?? false,
              settledAtMs: prev?.settledAtMs,
            ),
          );
        }
      }
    } else {
      // Someone else paid -> single share representing what YOU owe them
      final payer = _payerCtrl.text.trim();
      final splitCount = _people.isEmpty ? 2 : (_people.length + 1);
      final myAmount = _equalSplit
          ? SplitEntry.distributeEqual(total, splitCount).first
          : (((double.tryParse((_customCtrls['__me__']?.text ?? '').trim()) ??
                      0) *
                  100)
              .round());
      if (myAmount <= 0) {
        setState(() => _error = 'Enter your share amount owed to $payer.');
        return;
      }
      final prev = widget.existing?.shares.firstOrNull;
      shares.add(
        SplitShare(
          personName: 'You → $payer',
          amountCents: myAmount,
          isSettled: prev?.isSettled ?? false,
          settledAtMs: prev?.settledAtMs,
        ),
      );
    }

    final isNew = widget.existing == null;
    final entry = SplitEntry(
      id: widget.existing?.id ??
          'spl_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      totalCents: total,
      paidByMe: _paidByMe,
      payerName: _paidByMe ? '' : _payerCtrl.text.trim(),
      dateMs: widget.existing?.dateMs ?? DateTime.now().millisecondsSinceEpoch,
      category: widget.existing?.category ?? 'Dining',
      shares: shares,
    );

    VaultHaptics.medium();
    if (isNew) {
      await widget.vaultState.addSplitEntry(entry);
    } else {
      await widget.vaultState.updateSplitEntry(entry);
    }
    if (!mounted) return;
    if (widget.isEmbedded) {
      widget.onClose?.call();
    } else {
      Navigator.of(context).pop();
    }
    widget.onSaved(isNew, entry);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;
    final total = _totalCents;
    final previewPerPerson = (_paidByMe && _equalSplit && _people.isNotEmpty && total > 0)
        ? SplitEntry.distributeEqual(total, _people.length + 1).first
        : 0;

    final innerContent = Padding(
      padding: EdgeInsets.only(bottom: widget.isEmbedded ? 0 : bottomInset),
      child: Column(
        mainAxisSize: widget.isEmbedded ? MainAxisSize.max : MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.ink(0.24),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
                child: Row(
                  children: [
                    Text(
                      widget.existing == null ? 'Split a Bill' : 'Edit Split',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (widget.existing != null)
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.coralText,
                          size: 21,
                        ),
                        onPressed: () async {
                          final ex = widget.existing!;
                          await widget.vaultState.deleteSplitEntry(ex.id);
                          if (!mounted) return;
                          if (widget.isEmbedded) {
                            widget.onClose?.call();
                          } else {
                            Navigator.of(context).pop();
                          }
                          widget.onDeleted(ex);
                        },
                      ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Paid by Me / Someone else switch
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.pillFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.ink(0.10)),
                        ),
                        child: Row(
                          children: [
                            for (final mine in [true, false])
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() {
                                    _paidByMe = mine;
                                    if (!mine) {
                                      _customCtrls.putIfAbsent(
                                        '__me__',
                                        () => TextEditingController(),
                                      );
                                    }
                                  }),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 9),
                                    decoration: BoxDecoration(
                                      color: _paidByMe == mine
                                          ? AppColors.pillSelected
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      mine ? 'I paid' : 'Someone else paid',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: _paidByMe == mine
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _paidByMe == mine
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FormInput(
                        controller: _titleCtrl,
                        label: 'DESCRIPTION',
                        hint: 'e.g. Friday Dinner, Trip Cab',
                      ),
                      const SizedBox(height: 12),
                      _FormInput(
                        controller: _totalCtrl,
                        label: 'TOTAL BILL (${CurrencyFormatter.currencySymbol})',
                        hint: '0.00',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      if (!_paidByMe) ...[
                        const SizedBox(height: 12),
                        _FormInput(
                          controller: _payerCtrl,
                          label: 'PAID BY',
                          hint: 'Friend\'s name',
                        ),
                      ],
                      const SizedBox(height: 14),
                      // Equal / Custom toggle
                      Row(
                        children: [
                          Text(
                            'SPLIT MODE',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const Spacer(),
                          _TinyToggle(
                            label: 'Equal',
                            selected: _equalSplit,
                            onTap: () => setState(() => _equalSplit = true),
                          ),
                          const SizedBox(width: 6),
                          _TinyToggle(
                            label: 'Custom',
                            selected: !_equalSplit,
                            onTap: () {
                              setState(() {
                                _equalSplit = false;
                                if (!_paidByMe) {
                                  _customCtrls.putIfAbsent(
                                    '__me__',
                                    () => TextEditingController(),
                                  );
                                }
                              });
                            },
                          ),
                        ],
                      ),
                      if (_paidByMe) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _personAddCtrl,
                                onSubmitted: (_) => _addPerson(),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Add person (e.g. Alice)',
                                  hintStyle:
                                      TextStyle(color: AppColors.textMuted),
                                  filled: true,
                                  fillColor: AppColors.pillFill,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 11,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(13),
                                    borderSide:
                                        BorderSide(color: AppColors.ink(0.11)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(13),
                                    borderSide:
                                        BorderSide(color: AppColors.ink(0.11)),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _addPerson,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.ink(0.12),
                                foregroundColor: AppColors.textPrimary,
                                elevation: 0,
                                minimumSize: const Size(52, 46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: const Icon(Icons.add_rounded, size: 20),
                            ),
                          ],
                        ),
                        if (_people.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          if (_equalSplit)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _people.map((p) {
                                return Chip(
                                  label: Text(
                                    previewPerPerson > 0
                                        ? '$p · ${CurrencyFormatter.formatCents(previewPerPerson)}'
                                        : p,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  backgroundColor: AppColors.pillFill,
                                  side: BorderSide(color: AppColors.ink(0.12)),
                                  deleteIcon: Icon(
                                    Icons.close_rounded,
                                    size: 15,
                                    color: AppColors.textSecondary,
                                  ),
                                  onDeleted: () {
                                    setState(() {
                                      _people.remove(p);
                                      _customCtrls.remove(p)?.dispose();
                                    });
                                  },
                                );
                              }).toList(),
                            )
                          else
                            Column(
                              children: _people.map((p) {
                                final ctrl = _customCtrls.putIfAbsent(
                                  p,
                                  () => TextEditingController(),
                                );
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          p,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 112,
                                        child: TextField(
                                          controller: ctrl,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                          decoration: InputDecoration(
                                            prefixText:
                                                '${CurrencyFormatter.currencySymbol} ',
                                            hintText: '0.00',
                                            filled: true,
                                            fillColor: AppColors.pillFill,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 9,
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              borderSide: BorderSide(
                                                color: AppColors.ink(0.11),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ] else if (!_equalSplit) ...[
                        const SizedBox(height: 10),
                        _FormInput(
                          controller: _customCtrls.putIfAbsent(
                            '__me__',
                            () => TextEditingController(),
                          ),
                          label:
                              'YOUR SHARE (${CurrencyFormatter.currencySymbol})',
                          hint: '0.00',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.coralText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  widget.isEmbedded
                      ? 16
                      : (bottomSafe > 16 ? bottomSafe : 16) + 6,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      widget.existing == null ? 'Save Split' : 'Update Split',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

    if (widget.isEmbedded) return innerContent;
    return _FrostedGlassModalShell(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: innerContent,
      ),
    );
  }
}

/// Shared frosted liquid glass bottom-sheet shell matching Ledgr's DESIGN.md.
class _FrostedGlassModalShell extends StatelessWidget {
  final Widget child;
  const _FrostedGlassModalShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.isLight
                ? const Color(0xDCF7F6F3)
                : const Color(0xDC11141B),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: AppColors.ink(0.16), width: 1.0),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SplitCircleBtn extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;

  const _SplitCircleBtn({
    required this.icon,
    this.iconSize = 16,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pillFill,
      shape: CircleBorder(
        side: BorderSide(color: AppColors.glassBorderLight, width: 1.0),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Icon(icon, size: iconSize, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _SplitStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SplitStatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SplitFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        VaultHaptics.selection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink(0.14) : AppColors.pillFill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.ink(0.36) : AppColors.ink(0.10),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SmallIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _SmallIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pillFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: BorderSide(color: AppColors.ink(0.11), width: 0.8),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 17, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _TinyToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TinyToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.emerald.withValues(alpha: 0.16)
              : AppColors.pillFill,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? AppColors.emerald.withValues(alpha: 0.48)
                : AppColors.ink(0.10),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.emerald : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _FormInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  const _FormInput({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          cursorColor: AppColors.emerald,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 13.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
            ),
            filled: true,
            fillColor: AppColors.pillFill,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.ink(0.11)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.ink(0.11)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.emerald, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

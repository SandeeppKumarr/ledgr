import 'domain/models/models.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/analytics/analytics_screen.dart';
import 'presentation/screens/budgets/budgets_screen.dart';
import 'presentation/screens/budgets/widgets/add_budget_sheet.dart';
import 'presentation/screens/ledger/ledger_screen.dart';
import 'presentation/screens/transactions/log_expense_sheet.dart';
import 'presentation/screens/transactions/log_income_sheet.dart';
import 'presentation/screens/transactions/log_transfer_sheet.dart';
import 'presentation/screens/transactions/widgets/transaction_receipt_sheet.dart';
import 'presentation/screens/overview/overview_screen.dart';
import 'presentation/screens/overview/widgets/add_account_sheet.dart';
import 'presentation/screens/overview/widgets/delete_confirm_sheet.dart';
import 'presentation/screens/overview/widgets/export_vault_sheet.dart';
import 'presentation/widgets/ledgr_drawer.dart';
import 'state/vault_state.dart';

enum MorphCardMode {
  accountForm,
  budgetForm,
  confirmDelete,
  receipt,
  exportVault,
  logExpense,
  logIncome,
  logTransfer,
}

class ConfirmDeleteConfig {
  final String title;
  final String message;
  final String confirmLabel;
  final double cardHeight;
  final Future<void> Function() onConfirm;

  const ConfirmDeleteConfig({
    required this.title,
    required this.message,
    this.confirmLabel = 'Delete',
    this.cardHeight = 168.0,
    required this.onConfirm,
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Pre-warms liquid glass fragment shaders in parallel without monitor auto-degrading
  await LiquidGlassWidgets.initialize(enablePerformanceMonitor: false);

  final vaultState = VaultState();
  await vaultState.initialize();

  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
          vaultState.isLightMode ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness:
          vaultState.isLightMode ? Brightness.dark : Brightness.light,
    ),
  );

  runApp(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: false, // Prevents degrading to minimal on drag/hold
      brightnessResolver: Theme.maybeBrightnessOf,
      theme: const GlassThemeData(
        dark: GlassThemeVariant(
          glowColors: GlassGlowColors(
            primary: Colors.transparent,
            pressLight: Colors.transparent,
            glowOpacity: 0.0,
          ),
        ),
        light: GlassThemeVariant(
          glowColors: GlassGlowColors(
            primary: Colors.transparent,
            pressLight: Colors.transparent,
            glowOpacity: 0.0,
          ),
        ),
      ),
      child: LedgrApp(vaultState: vaultState),
    ),
  );
}

class LedgrApp extends StatelessWidget {
  final VaultState vaultState;

  const LedgrApp({super.key, required this.vaultState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: vaultState,
      builder: (context, _) {
        final isLight = vaultState.isLightMode;
        AppColors.isLight = isLight;
        return MaterialApp(
          title: 'Ledgr',
          debugShowCheckedModeBanner: false,
          theme: isLight ? AppTheme.lightTheme : AppTheme.darkTheme,
          home: KeyedSubtree(
            key: ValueKey<bool>(isLight),
            child: MainShell(vaultState: vaultState),
          ),
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  final VaultState vaultState;

  const MainShell({super.key, required this.vaultState});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late AnimationController _dialController;
  late AnimationController _morphController;
  late AnimationController _heightTransitionController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _transferAnim;
  late Animation<double> _incomeAnim;
  late Animation<double> _expenseAnim;
  late Animation<double> _morphAnimation;
  bool _isDialOpen = false;
  bool _isNavbarMorphed = false;
  MorphCardMode _morphCardMode = MorphCardMode.accountForm;
  ConfirmDeleteConfig? _deleteConfig;
  Account? _editingAccount;
  Budget? _editingBudget;
  String? _prefillBudgetCategory;
  Transaction? _editingTransaction;
  Transaction? _receiptTransaction;
  Transaction? _returnToReceiptTx;
  double _fromTransitionHeight = 386.0;
  bool _isLedgerSelectionMode = false;
  final Set<int> _visitedTabs = {0};
  final ValueNotifier<int> _clearLedgerSelectionSignal = ValueNotifier<int>(0);
  bool _isDragging = false;
  double _dragHeight = 396.0;
  double _dragTouchOffsetFromTop = 0.0;

  double get _currentCardTargetHeight {
    final screenH = MediaQuery.of(context).size.height;
    final maxAllowed = screenH - 72.0;
    switch (_morphCardMode) {
      case MorphCardMode.confirmDelete:
        return _deleteConfig?.cardHeight ?? 168.0;
      case MorphCardMode.receipt:
        final hasNote = _receiptTransaction?.notes.isNotEmpty ?? false;
        return math.min(hasNote ? 380.0 : 354.0, maxAllowed);
      case MorphCardMode.accountForm:
        return math.min(396.0, maxAllowed);
      case MorphCardMode.exportVault:
        return math.min(268.0, maxAllowed);
      case MorphCardMode.budgetForm:
        return math.min(314.0, maxAllowed);
      case MorphCardMode.logExpense:
      case MorphCardMode.logIncome:
        return math.min(512.0, maxAllowed);
      case MorphCardMode.logTransfer:
        return math.min(474.0, maxAllowed);
    }
  }

  @override
  void initState() {
    super.initState();

    _dialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
      reverseDuration: const Duration(milliseconds: 320),
    );

    _morphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
      reverseDuration: const Duration(milliseconds: 800),
    );

    _morphController.addStatusListener((status) {
      if (status == AnimationStatus.dismissed ||
          (status == AnimationStatus.completed && _morphController.value <= 0.001)) {
        if (mounted) {
          setState(() {
            _isNavbarMorphed = false;
            _isDragging = false;
          });
        }
      }
    });

    _morphAnimation = _morphController;
    _heightTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: 1.0,
    );

    // Rotates '+' into '×' (45 degrees = 0.125 turns)
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(
        parent: _dialController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInOutCubic,
      ),
    );

    _transferAnim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.0, 0.70, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.0, 0.60, curve: Curves.easeInCubic),
    );

    _incomeAnim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.15, 0.85, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.15, 0.75, curve: Curves.easeInCubic),
    );

    _expenseAnim = CurvedAnimation(
      parent: _dialController,
      curve: const Interval(0.30, 1.0, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.30, 1.0, curve: Curves.easeInCubic),
    );
  }

  @override
  void dispose() {
    _dialController.dispose();
    _morphController.dispose();
    _heightTransitionController.dispose();
    _clearLedgerSelectionSignal.dispose();
    super.dispose();
  }

  void _openAddAccountSheet({Account? account}) {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.accountForm;
    _dragHeight = math.min(432.0, MediaQuery.of(context).size.height - 72.0);
    setState(() {
      _editingAccount = account;
      _deleteConfig = null;
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _openExportMorph() {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.exportVault;
    _dragHeight = 268.0;
    setState(() {
      _editingAccount = null;
      _editingBudget = null;
      _receiptTransaction = null;
      _returnToReceiptTx = null;
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _openDeleteConfirmation({
    required String title,
    required String message,
    double cardHeight = 168.0,
    required Future<void> Function() onConfirm,
  }) {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.confirmDelete;
    _dragHeight = cardHeight;
    setState(() {
      _deleteConfig = ConfirmDeleteConfig(
        title: title,
        message: message,
        cardHeight: cardHeight,
        onConfirm: onConfirm,
      );
      _editingAccount = null;
      _receiptTransaction = null;
          _returnToReceiptTx = null;
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _openDeleteAccountConfirmation(Account account) {
    final txCount = widget.vaultState.countTransactionsForAccount(account.id);
    _openDeleteConfirmation(
      title: 'Delete "${account.name}"?',
      message:
          '${account.name} has $txCount ${txCount == 1 ? 'transaction' : 'transactions'}. They\'ll stay in your history, marked Archived.',
      onConfirm: () async {
        HapticFeedback.heavyImpact();
        await widget.vaultState.removeAccount(account.id);
      },
    );
  }

  void _openDeleteTransactionConfirmation(Transaction tx) {
    final payeeOrCat = tx.payee.isNotEmpty ? tx.payee : tx.category;
    final amountStr = (tx.amountCents / 100.0).toStringAsFixed(2);
    _openDeleteConfirmation(
      title: 'Delete Transaction?',
      message:
          'Are you sure you want to delete this \$$amountStr transaction for "$payeeOrCat"? This will revert its effect on your balance.',
      cardHeight: 182.0,
      onConfirm: () async {
        HapticFeedback.heavyImpact();
        await widget.vaultState.deleteTx(tx.id);
      },
    );
  }

  void _openDeleteMultipleTransactionsConfirmation(
    List<String> ids,
    VoidCallback onCleared,
  ) {
    final count = ids.length;
    _openDeleteConfirmation(
      title: 'Delete $count ${count == 1 ? 'transaction' : 'transactions'}?',
      message:
          'This will remove $count selected ${count == 1 ? 'transaction' : 'transactions'} and update your account balances.',
      cardHeight: 176.0,
      onConfirm: () async {
        HapticFeedback.heavyImpact();
        final idSet = ids.toSet();
        final removedItems = (widget.vaultState.summary?.recentTransactions ?? const <Transaction>[])
            .where((tx) => idSet.contains(tx.id))
            .toList();
        await widget.vaultState.deleteTransactions(ids);
        onCleared();
        if (!mounted || removedItems.isEmpty) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.sheetSurface,
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 96),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: AppColors.ink(0.14),
                  width: 0.9,
                ),
              ),
              duration: const Duration(seconds: 4),
              content: Text(
                'Deleted ${removedItems.length} ${removedItems.length == 1 ? 'entry' : 'entries'}',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              action: SnackBarAction(
                label: 'UNDO',
                textColor: AppColors.emerald,
                onPressed: () {
                  widget.vaultState.restoreTransactions(removedItems);
                },
              ),
            ),
          );
      },
    );
  }

  void _switchMorphedMode({
    required MorphCardMode mode,
    Transaction? editingTx,
    Transaction? receiptTx,
    ConfirmDeleteConfig? deleteConfig,
    Transaction? returnToReceiptTx,
  }) {
    final fromH = _currentCardTargetHeight;
    setState(() {
      _fromTransitionHeight = fromH;
      _morphCardMode = mode;
      _editingTransaction = editingTx;
      _receiptTransaction = receiptTx;
      _deleteConfig = deleteConfig;
      _returnToReceiptTx = returnToReceiptTx;
    });
    _heightTransitionController.forward(from: 0.0);
  }

  void _onFormSavedOrClose() {
    if (_returnToReceiptTx != null) {
      final targetId = _returnToReceiptTx!.id;
      final txs = widget.vaultState.summary?.recentTransactions ?? [];
      Transaction updated = _returnToReceiptTx!;
      for (final t in txs) {
        if (t.id == targetId) {
          updated = t;
          break;
        }
      }
      _switchMorphedMode(
        mode: MorphCardMode.receipt,
        receiptTx: updated,
        returnToReceiptTx: null,
      );
      return;
    }
    _closeNavbarMorph();
  }

  void _onDeleteCancelled() {
    if (_returnToReceiptTx != null) {
      final tx = _returnToReceiptTx!;
      _switchMorphedMode(
        mode: MorphCardMode.receipt,
        receiptTx: tx,
        returnToReceiptTx: null,
      );
      return;
    }
    _closeNavbarMorph();
  }

  void _openReceiptSheet(Transaction tx) {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.receipt;
    final screenH = MediaQuery.of(context).size.height;
    final hasNote = tx.notes.isNotEmpty;
    _dragHeight = math.min(hasNote ? 380.0 : 354.0, screenH - 72.0);
    _returnToReceiptTx = null;
    _heightTransitionController.value = 1.0;
    setState(() {
      _receiptTransaction = tx;
      _editingTransaction = null;
      _editingAccount = null;
      _deleteConfig = null;
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _closeNavbarMorph() {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    _isDragging = false;
    _morphController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 800),
      curve: Curves.linear,
    ).orCancel.then((_) {
      if (mounted) {
        setState(() {
          _isNavbarMorphed = false;
          _editingAccount = null;
          _editingTransaction = null;
          _receiptTransaction = null;
          _returnToReceiptTx = null;
          _deleteConfig = null;
          _morphCardMode = MorphCardMode.accountForm;
        });
      }
    }).catchError((_) {});
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_morphController.isAnimating) {
      _morphController.stop();
    }
    final screenH = MediaQuery.of(context).size.height;
    final cardBottomY = screenH - 20.0;
    final targetHeight = _currentCardTargetHeight;

    final currentH = _isDragging
        ? _dragHeight
        : lerpDouble(
            64.0,
            targetHeight,
            ((_morphController.value - 0.53) / 0.47).clamp(0.0, 1.0),
          )!;
    final currentTopY = cardBottomY - currentH;

    _dragTouchOffsetFromTop = event.position.dy - currentTopY;
    _dragHeight = currentH;
    setState(() => _isDragging = true);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_isDragging) return;

    final screenH = MediaQuery.of(context).size.height;
    final cardBottomY = screenH - 20.0;
    final targetHeight = _currentCardTargetHeight;

    final desiredTopY = event.position.dy - _dragTouchOffsetFromTop;
    final newHeight = (cardBottomY - desiredTopY).clamp(64.0, targetHeight);

    // If dragged all the way down to the resting navbar height:
    // Smoothly and slowly unmerge the droplets (Phase 1) over a dedicated 650ms timeline
    if (newHeight <= 68.0) {
      _isDragging = false;
      _morphController.value = 0.52;
      HapticFeedback.lightImpact();
      FocusScope.of(context).unfocus();
      _morphController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 416),
        curve: Curves.linear,
      ).orCancel.then((_) {
        if (mounted) {
          setState(() {
            _isNavbarMorphed = false;
            _editingAccount = null;
            _editingTransaction = null;
          _receiptTransaction = null;
          _returnToReceiptTx = null;
            _deleteConfig = null;
            _morphCardMode = MorphCardMode.accountForm;
          });
        }
      }).catchError((_) {});
      return;
    }

    final hProgress = ((newHeight - 64.0) / (targetHeight - 64.0)).clamp(0.0, 1.0);
    _morphController.value = 0.53 + (hProgress * 0.47);
    setState(() {
      _dragHeight = newHeight;
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!_isDragging) return;
    _finishDrag(event.position.dy);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (!_isDragging) return;
    _finishDrag(event.position.dy);
  }

  void _finishDrag(double currentY) {
    final targetHeight = _currentCardTargetHeight;
    final hProgress =
        ((_dragHeight - 64.0) / (targetHeight - 64.0)).clamp(0.0, 1.0);

    setState(() => _isDragging = false);

    _morphController.value = 0.53 + (hProgress * 0.47);

    // Single clear 50% threshold (no overlapping 40px rule):
    // If dragged below halfway (< 50% height) -> smoothly finish close animation
    // If released in the top half (>= 50% height) -> smoothly return back to top
    if (hProgress < 0.50) {
      HapticFeedback.lightImpact();
      FocusScope.of(context).unfocus();
      final remainingMs =
          (_morphController.value * 800).round().clamp(100, 800);
      _morphController.animateTo(
        0.0,
        duration: Duration(milliseconds: remainingMs),
        curve: Curves.linear,
      ).orCancel.then((_) {
        if (mounted) {
          setState(() {
            _isNavbarMorphed = false;
            _editingAccount = null;
            _editingTransaction = null;
          _receiptTransaction = null;
          _returnToReceiptTx = null;
            _deleteConfig = null;
            _morphCardMode = MorphCardMode.accountForm;
          });
        }
      }).catchError((_) {});
    } else {
      final remainingMs =
          ((1.0 - _morphController.value) * 850).round().clamp(100, 850);
      _morphController.animateTo(
        1.0,
        duration: Duration(milliseconds: remainingMs),
        curve: Curves.linear,
      ).orCancel.catchError((_) {});
    }
  }

  Widget _buildMorphNavbarTabs(int selectedIndex, double opacity) {
    if (opacity <= 0.001) return const SizedBox.shrink();

    // Exact tab alignment mapping for 4 items (-1.0, -1/3, 1/3, 1.0)
    final alignX = switch (selectedIndex) {
      0 => -1.0,
      1 => -1.0 / 3.0,
      2 => 1.0 / 3.0,
      _ => 1.0,
    };

    return Opacity(
      opacity: opacity,
      child: SizedBox(
        height: 64.0,
        child: Stack(
          children: [
            // Exact AnimatedGlassIndicator matching GlassTabBar.bottom
            AnimatedGlassIndicator(
              velocity: 0.0,
              itemCount: 4,
              alignment: Alignment(alignX, 0),
              thickness: 0.0,
              quality: GlassQuality.premium,
              indicatorColor: const Color(0x38FFFFFF),
              isBackgroundIndicator: false,
              paintBackground: true,
              paintGlass: false,
              innerBlur: 0.0,
              padding: const EdgeInsets.all(4),
              borderRadius: 28.0,
            ),

            // Tab items with exact 4px padding and FittedBox centering
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(child: _buildMorphTabItem(0, Icons.grid_view_rounded, 'Overview', selectedIndex == 0)),
                  Expanded(child: _buildMorphTabItem(1, Icons.receipt_long_rounded, 'Ledger', selectedIndex == 1)),
                  Expanded(child: _buildMorphTabItem(2, Icons.insights_rounded, 'Analytics', selectedIndex == 2)),
                  Expanded(child: _buildMorphTabItem(3, Icons.tune_rounded, 'Budgets', selectedIndex == 3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMorphTabItem(int index, IconData icon, String label, bool isSelected) {
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 21.0,
              color: isSelected
                  ? (AppColors.isLight ? AppColors.textPrimary : Colors.white)
                  : (AppColors.isLight
                      ? const Color(0xFF6B655B)
                      : const Color(0xFF8E93A2)),
            ),
            const SizedBox(height: 3.0),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? (AppColors.isLight ? AppColors.textPrimary : Colors.white)
                    : (AppColors.isLight
                        ? const Color(0xFF6B655B)
                        : const Color(0xFF8E93A2)),
                fontFamily: 'PlusJakartaSans',
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleDial() {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    } else {
      _openDial();
    }
  }

  void _onExtraButtonPressed() {
    HapticFeedback.lightImpact();
    if (widget.vaultState.currentTabIndex == 3) {
      _openAddBudgetSheet();
    } else {
      _toggleDial();
    }
  }

  void _openAddBudgetSheet({Budget? budget, String? initialCategory}) {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.budgetForm;
    final screenH = MediaQuery.of(context).size.height;
    _dragHeight = math.min(314.0, screenH - 72.0);
    setState(() {
      _editingAccount = null;
      _editingBudget = budget;
      _prefillBudgetCategory = initialCategory;
      _editingTransaction = null;
      _receiptTransaction = null;
      _returnToReceiptTx = null;
      _deleteConfig = null;
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _openDial() {
    setState(() => _isDialOpen = true);
    _dialController.forward();
  }

  void _closeDial() {
    _dialController.reverse().then((_) {
      if (mounted) {
        setState(() => _isDialOpen = false);
      }
    });
  }

  void _openLogExpenseSheet({Transaction? transaction}) {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.logExpense;
    _editingTransaction = transaction;
    _editingAccount = null;
    _deleteConfig = null;
    final screenH = MediaQuery.of(context).size.height;
    _dragHeight = math.min(512.0, screenH - 72.0);
    setState(() {
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _openLogIncomeSheet({Transaction? transaction}) {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.logIncome;
    _editingTransaction = transaction;
    _editingAccount = null;
    _deleteConfig = null;
    final screenH = MediaQuery.of(context).size.height;
    _dragHeight = math.min(512.0, screenH - 72.0);
    setState(() {
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _openLogTransferSheet({Transaction? transaction}) {
    HapticFeedback.lightImpact();
    if (_isDialOpen) {
      _closeDial();
    }
    _isDragging = false;
    _morphCardMode = MorphCardMode.logTransfer;
    _editingTransaction = transaction;
    _editingAccount = null;
    _deleteConfig = null;
    final screenH = MediaQuery.of(context).size.height;
    _dragHeight = math.min(474.0, screenH - 72.0);
    setState(() {
      _isNavbarMorphed = true;
    });
    _morphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 850),
      curve: Curves.linear,
    );
  }

  void _onPillTap(String action) {
    HapticFeedback.mediumImpact();
    _closeDial();
    switch (action.toUpperCase()) {
      case 'INCOME':
        _openLogIncomeSheet();
        break;
      case 'TRANSFER':
        _openLogTransferSheet();
        break;
      case 'EXPENSE':
      default:
        _openLogExpenseSheet();
        break;
    }
  }

  void _onEditTransaction(Transaction tx) {
    switch (tx.txType.toUpperCase()) {
      case 'INCOME':
        _openLogIncomeSheet(transaction: tx);
        break;
      case 'TRANSFER':
        _openLogTransferSheet(transaction: tx);
        break;
      case 'EXPENSE':
      default:
        _openLogExpenseSheet(transaction: tx);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.vaultState,
      builder: (context, _) {
        if (widget.vaultState.isLoading) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.cyan),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Loading your finances...',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final currentTab = widget.vaultState.currentTabIndex;
        final bottomInset = MediaQuery.of(context).padding.bottom;
        const barHeight = 64.0;
        const verticalPadding = 20.0;
        final pillsBottomOffset = bottomInset + verticalPadding + barHeight + 22.0;

        return PopScope(
          canPop: !_isNavbarMorphed && !_isDialOpen && !_isLedgerSelectionMode,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_isNavbarMorphed) {
              if (_returnToReceiptTx != null) {
                _onDeleteCancelled();
              } else {
                _closeNavbarMorph();
              }
            } else if (_isDialOpen) {
              _closeDial();
            } else if (_isLedgerSelectionMode) {
              _clearLedgerSelectionSignal.value++;
            }
          },
          child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.background,
          drawerEnableOpenDragGesture: !_isNavbarMorphed && !_isDialOpen,
          drawer: LedgrDrawer(
            vaultState: widget.vaultState,
            onClose: () => _scaffoldKey.currentState?.closeDrawer(),
          ),
          body: Stack(
            children: [
              // 1. Screens IndexedStack (lazy on-demand tab loading + TickerMode + RepaintBoundary)
              Builder(
                builder: (context) {
                  _visitedTabs.add(currentTab);
                  if (widget.vaultState.loadFailed) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.coralText,
                              size: 36,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Could not read your vault',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Your existing file was kept safe and was not overwritten.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 18),
                            ElevatedButton(
                              onPressed: () => widget.vaultState.initialize(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.ink(0.12),
                                foregroundColor: AppColors.textPrimary,
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return IndexedStack(
                index: currentTab,
                children: [
                  RepaintBoundary(
                    child: TickerMode(
                      enabled: currentTab == 0,
                      child: OverviewScreen(
                        vaultState: widget.vaultState,
                        onLogEntryPressed: () => _openLogExpenseSheet(),
                        onAddAccountPressed: () => _openAddAccountSheet(),
                        onEditAccountPressed: (acc) => _openAddAccountSheet(account: acc),
                        onDeleteAccountPressed: (acc) => _openDeleteAccountConfirmation(acc),
                        onTapTransactionPressed: (tx) => _openReceiptSheet(tx),
                        onEditTransactionPressed: (tx) => _onEditTransaction(tx),
                        onDeleteTransactionPressed: (tx) => _openDeleteTransactionConfirmation(tx),
                        onNavigateTab: (index) => widget.vaultState.switchTab(index),
                        onExportPressed: _openExportMorph,
                        onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
                        onAvatarPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: TickerMode(
                      enabled: currentTab == 1,
                      child: _visitedTabs.contains(1)
                          ? LedgerScreen(
                              vaultState: widget.vaultState,
                              onLogEntryPressed: () => _openLogExpenseSheet(),
                              onTapTransactionPressed: (tx) => _openReceiptSheet(tx),
                              onEditTransactionPressed: (tx) => _onEditTransaction(tx),
                              onDeleteTransactionPressed: (tx) => _openDeleteTransactionConfirmation(tx),
                              onDeleteMultiplePressed: _openDeleteMultipleTransactionsConfirmation,
                              onSelectionModeChanged: (active) {
                                if (_isLedgerSelectionMode != active) {
                                  setState(() => _isLedgerSelectionMode = active);
                                }
                              },
                              clearSelectionSignal: _clearLedgerSelectionSignal,
                              onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
                              onAvatarPressed: () => _scaffoldKey.currentState?.openDrawer(),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  RepaintBoundary(
                    child: TickerMode(
                      enabled: currentTab == 2,
                      child: _visitedTabs.contains(2)
                          ? AnalyticsScreen(
                              vaultState: widget.vaultState,
                              onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
                              onAvatarPressed: () => _scaffoldKey.currentState?.openDrawer(),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  RepaintBoundary(
                    child: TickerMode(
                      enabled: currentTab == 3,
                      child: _visitedTabs.contains(3)
                          ? BudgetsScreen(
                              vaultState: widget.vaultState,
                              onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
                              onAvatarPressed: () => _scaffoldKey.currentState?.openDrawer(),
                              onEditBudget: (b) => _openAddBudgetSheet(budget: b),
                              onAddBudgetForCategory: (cat) =>
                                  _openAddBudgetSheet(initialCategory: cat),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              );
                },
              ),

              // 1b. Non-intrusive save-failure retry warning banner
              ValueListenableBuilder<bool>(
                valueListenable: widget.vaultState.saveFailed,
                builder: (context, failed, _) {
                  if (!failed) return const SizedBox.shrink();
                  return Positioned(
                    top: MediaQuery.of(context).padding.top + 8,
                    left: 16,
                    right: 16,
                    child: Material(
                      color: const Color(0xEE1A1216),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: AppColors.coralText.withOpacity(0.45),
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: AppColors.coralText, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Changes could not be saved to disk.',
                                style: TextStyle(color: AppColors.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w500),
                              ),
                            ),
                            TextButton(
                              onPressed: () => widget.vaultState.retrySave(),
                              child: Text('Retry', style: TextStyle(color: AppColors.coralText, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // 2. Full-Screen Tap-to-Dismiss Scrim (Crystal clear, NO blur)
              if (_isDialOpen)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: _closeDial,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      color: Colors.transparent,
                    ),
                  ),
                ),

              // 3. Staggered Speed Dial Liquid Glass Pills (Right-aligned, strictly above bar)
              if (_isDialOpen)
                Positioned(
                  right: 16.0,
                  bottom: pillsBottomOffset,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSpeedDialPill(
                        label: 'Expense',
                        animation: _expenseAnim,
                        onTap: () => _onPillTap('EXPENSE'),
                      ),
                      const SizedBox(height: 12),
                      _buildSpeedDialPill(
                        label: 'Income',
                        animation: _incomeAnim,
                        onTap: () => _onPillTap('INCOME'),
                      ),
                      const SizedBox(height: 12),
                      _buildSpeedDialPill(
                        label: 'Transfer',
                        animation: _transferAnim,
                        onTap: () => _onPillTap('TRANSFER'),
                      ),
                    ],
                  ),
                ),

              // 4. Resting Official Liquid Glass Tab Bar (Shown when NOT morphing)
              AnimatedBuilder(
                animation: _morphAnimation,
                builder: (context, child) {
                  final morph = _morphAnimation.value;
                  if (morph >= 0.001) return const SizedBox.shrink();
                  return Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: RepaintBoundary(
                      child: GlassTabBar.bottom(
                      selectedIndex: currentTab,
                      onTabSelected: (index) {
                        if (_isDialOpen) _closeDial();
                        widget.vaultState.switchTab(index);
                      },
                      horizontalPadding: 16,
                      verticalPadding: verticalPadding,
                      barHeight: barHeight,
                      spacing: 10,
                      // Liquid glass settings: identical sheer liquid refraction in both Dark & Light Mode
                      settings: LiquidGlassSettings(
                        glassColor: AppColors.isLight
                            ? const Color(0x12FFFFFF)
                            : const Color(0x0AFFFFFF),
                        thickness: 24,
                        blur: 1.5,
                        chromaticAberration: 0.015,
                        saturation: AppColors.isLight ? 1.25 : 1.6,
                        lightIntensity: AppColors.isLight ? 0.28 : 0.15,
                        ambientStrength: AppColors.isLight ? 0.25 : 0.2,
                      ),
                      // Active indicator pill
                      indicatorColor: AppColors.isLight
                          ? const Color(0x45FFFFFF)
                          : const Color(0x38FFFFFF),
                      indicatorSettings: LiquidGlassSettings(
                        glassColor: AppColors.isLight
                            ? const Color(0x40FFFFFF)
                            : const Color(0x40FFFFFF),
                        thickness: 24,
                        blur: 2.0,
                        chromaticAberration: 0.01,
                        lightIntensity: AppColors.isLight ? 0.42 : 0.40,
                        ambientStrength: AppColors.isLight ? 0.35 : 0.35,
                      ),
                      // Lock quality to premium so it never degrades to minimal during drag/hold
                      quality: GlassQuality.premium,
                      backgroundQuality: GlassQuality.premium,
                      selectedIconColor:
                          AppColors.isLight ? AppColors.textPrimary : Colors.white,
                      unselectedIconColor: AppColors.isLight
                          ? const Color(0xFF6B655B)
                          : const Color(0xFF8E93A2),
                      selectedLabelColor:
                          AppColors.isLight ? AppColors.textPrimary : Colors.white,
                      unselectedLabelColor: AppColors.isLight
                          ? const Color(0xFF6B655B)
                          : const Color(0xFF8E93A2),
                      labelFontSize: 9.5,
                      iconSize: 21.0,
                      iconLabelSpacing: 3.0,
                      selectedLabelStyle: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'PlusJakartaSans',
                        letterSpacing: -0.2,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'PlusJakartaSans',
                        letterSpacing: -0.2,
                      ),
                      // Detached circular liquid glass FAB with rotating '+' to '×' (or Budget action on Budgets tab)
                      extraButton: GlassTabBarExtraButton(
                        icon: AnimatedBuilder(
                          animation: _rotationAnimation,
                          builder: (context, _) {
                            final angle = currentTab == 3 ? 0.0 : (_rotationAnimation.value * 2 * math.pi);
                            return Transform.rotate(
                              angle: angle,
                              child: Icon(
                                Icons.add_rounded,
                                color: AppColors.isLight
                                    ? AppColors.textPrimary
                                    : Colors.white,
                                size: 28,
                              ),
                            );
                          },
                        ),
                        label: 'Add',
                        size: 64,
                        placement: GlassExtraButtonPlacement.right,
                        onTap: _onExtraButtonPressed,
                      ),
                      tabs: const [
                        GlassTab(
                          icon: Icon(Icons.grid_view_rounded),
                          label: 'Overview',
                        ),
                        GlassTab(
                          icon: Icon(Icons.receipt_long_rounded),
                          label: 'Ledger',
                        ),
                        GlassTab(
                          icon: Icon(Icons.insights_rounded),
                          label: 'Analytics',
                        ),
                        GlassTab(
                          icon: Icon(Icons.tune_rounded),
                          label: 'Budgets',
                        ),
                      ],
                    ),
                    ),
                  );
                },
              ),

              // 5. Morphing Navbar & Plus Button (Liquid Droplet Merging & Upward Expansion)
              if (_isNavbarMorphed || _morphAnimation.value > 0.001 || _isDragging) ...[
                // Translucent full-screen dim scrim
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _morphAnimation,
                    builder: (context, _) {
                      if (_morphAnimation.value <= 0.001 || !_isNavbarMorphed) {
                        return const SizedBox.shrink();
                      }
                      final progress = _isDragging
                          ? ((_dragHeight - 64.0) / (346.0 - 64.0)).clamp(0.0, 1.0)
                          : ((_morphAnimation.value - 0.53) / 0.47).clamp(0.0, 1.0);
                      final alpha = (progress * 0.55).clamp(0.0, 0.55);

                      return GestureDetector(
                        onTap: _closeNavbarMorph,
                        behavior: HitTestBehavior.opaque,
                        child: AppColors.isLight
                            ? ClipRect(
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 1.8 * progress,
                                    sigmaY: 1.8 * progress,
                                  ),
                                  child: Container(
                                    color: const Color(0xFFF3F2EE).withValues(
                                      alpha: progress * 0.28,
                                    ),
                                  ),
                                ),
                              )
                            : Container(
                                color: Colors.black.withValues(alpha: alpha),
                              ),
                      );
                    },
                  ),
                ),

                // Animated Choreography: Droplet Coalescence & Expansion
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _morphAnimation,
                      _heightTransitionController,
                    ]),
                    builder: (context, _) {
                      const currentBottom = 20.0; // Strictly matches GlassTabBar.bottom resting position
                      final rawTargetHeight = _currentCardTargetHeight;
                      final transitionT = Curves.easeOutCubic.transform(
                        _heightTransitionController.value,
                      );
                      final targetHeight = lerpDouble(
                        _fromTransitionHeight,
                        rawTargetHeight,
                        transitionT,
                      )!;

                      final morph = _isDragging
                          ? (0.53 + (((_dragHeight - 64.0) / (targetHeight - 64.0)).clamp(0.0, 1.0) * 0.47))
                          : _morphAnimation.value;

                      if (morph <= 0.001) return const SizedBox.shrink();

                      // Phase 1: 0.00 to 0.52 -> Droplet merge / separate (exact user specification)
                      final phase1 = const Interval(0.0, 0.52, curve: Curves.easeInOutCubic).transform(morph);
                      final currentRight = lerpDouble(90.0, 16.0, phase1)!;
                      final attraction = math.sin(phase1 * math.pi);
                      final fabRight = 16.0 + (attraction * 8.0);
                      final fabScaleX = 1.0 + (attraction * 0.16);
                      final fabScaleY = 1.0 - (attraction * 0.10);
                      final plusAngle = phase1 * 0.35;
                      final plusOpacity = (1.0 - phase1 * 2.5).clamp(0.0, 1.0);
                      final fabOpacity = (1.0 - (phase1 - 0.65) / 0.35).clamp(0.0, 1.0);
                      final navIconsOpacity = (1.0 - (morph / 0.44)).clamp(0.0, 1.0);

                      // Phase 2: 0.53 to 1.00 -> Card expand / close (exact user specification)
                      final phase2Raw = ((morph - 0.53) / 0.47).clamp(0.0, 1.0);
                      final phase2 = Curves.easeInOutCubic.transform(phase2Raw);
                      final currentHeight = _isDragging ? _dragHeight : lerpDouble(64.0, targetHeight, phase2)!;
                      // Static corner radius during expansion prevents continuous SDF geometry invalidation
                      final currentRadius = morph < 0.53 ? 32.0 : 24.0;

                      // Dynamic blend: active during Phase 1 droplet merge, ramps down to 0 in Phase 2
                      // to free the GPU from expensive metaball calculations during the expansion
                      final dynamicBlend = phase1 * (1.0 - phase2Raw) * 28.0;

                      return AdaptiveLiquidGlassLayer(
                        settings: LiquidGlassSettings(
                          glassColor: AppColors.isLight
                              ? const Color(0x14FFFFFF)
                              : const Color(0x0AFFFFFF),
                          thickness: 24,
                          blur: 1.5,
                          chromaticAberration: 0.015,
                          saturation: AppColors.isLight ? 1.25 : 1.6,
                          lightIntensity: AppColors.isLight ? 0.28 : 0.15,
                          ambientStrength: AppColors.isLight ? 0.25 : 0.2,
                        ),
                        quality: GlassQuality.premium,
                        blendAmount: dynamicBlend, // Smooth dynamic blend from 0 to 28 (zero resting snap!)
                        clipExpansion: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // 1. The '+' Circular FAB Droplet (Stretches, bridges, and merges)
                            if (fabOpacity > 0.001)
                              Positioned(
                                right: fabRight,
                                bottom: currentBottom,
                                width: 64,
                                height: 64,
                                child: Opacity(
                                  opacity: fabOpacity,
                                  child: Transform.scale(
                                    scaleX: fabScaleX,
                                    scaleY: fabScaleY,
                                    alignment: Alignment.center,
                                    child: AdaptiveGlass.grouped(
                                      shape: const LiquidOval(),
                                      quality: GlassQuality.premium,
                                      child: Center(
                                        child: Opacity(
                                          opacity: plusOpacity,
                                          child: Transform.rotate(
                                            angle: plusAngle,
                                            child: Icon(
                                              Icons.add_rounded,
                                              color: AppColors.isLight
                                                  ? AppColors.textPrimary
                                                  : Colors.white,
                                              size: 28,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            // 2. The Main Navbar Droplet (Expands rightward, merges with FAB, then expands upward into sheet)
                            Positioned(
                              left: 16.0,
                              right: currentRight,
                              bottom: currentBottom,
                              height: currentHeight,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(currentRadius),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: (AppColors.isLight ? 0.14 : 0.40) *
                                            phase2,
                                      ),
                                      blurRadius: 24.0,
                                      offset: Offset(0, 6.0 * phase2),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(currentRadius),
                                  child: Stack(
                                    children: [
                                      // The Liquid Glass Background of the Card (Grouped with '+' FAB droplet)
                                      Positioned.fill(
                                        child: AdaptiveGlass.grouped(
                                          shape: LiquidRoundedRectangle(borderRadius: currentRadius),
                                          quality: GlassQuality.premium,
                                          child: const SizedBox.expand(),
                                        ),
                                      ),

                                      // Resting navbar tabs with active indicator and labels (fades out during Phase 1)
                                      if (navIconsOpacity > 0.001)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          top: 0,
                                          height: 64.0,
                                          child: _buildMorphNavbarTabs(currentTab, navIconsOpacity),
                                        ),

                                      // Card Content (sibling on top of glass; avoids nested backdrop pass distortion)
                                      if (morph > 0.52 || _isDragging)
                                        Positioned(
                                          top: 0,
                                          left: 0,
                                          right: 0,
                                          height: targetHeight,
                                          child: ClipRect(
                                            child: OverflowBox(
                                              minHeight: 0,
                                              maxHeight: math.max(_fromTransitionHeight, rawTargetHeight),
                                              alignment: Alignment.topCenter,
                                              child: AnimatedSwitcher(
                                                  duration: const Duration(milliseconds: 220),
                                                  switchInCurve: Curves.easeOutCubic,
                                                  switchOutCurve: Curves.easeInCubic,
                                                  layoutBuilder: (currentChild, previousChildren) {
                                                    return Stack(
                                                      alignment: Alignment.topCenter,
                                                      children: [
                                                        ...previousChildren,
                                                        if (currentChild != null) currentChild,
                                                      ],
                                                    );
                                                  },
                                                child: _buildMorphedCardContent(),
                                              ),
                                            ),
                                          ),
                                        ),

                                      // Dedicated top handle drag overlay (raw pointer capture: never lost, never cancelled)
                                      Positioned(
                                        left: 0,
                                        right: 0,
                                        top: 0,
                                        height: 64.0,
                                        child: Listener(
                                          behavior: HitTestBehavior.translucent,
                                          onPointerDown: _onPointerDown,
                                          onPointerMove: _onPointerMove,
                                          onPointerUp: _onPointerUp,
                                          onPointerCancel: _onPointerCancel,
                                          child: const SizedBox.expand(),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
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
      },
    );
  }

  // Speed Dial Liquid Glass Pill (Matching navbar fluid glass design)
  Widget _buildMorphedCardContent() {
    switch (_morphCardMode) {
      case MorphCardMode.receipt:
        final tx = _receiptTransaction;
        if (tx == null) return const SizedBox.shrink();
        final allTxs = List<Transaction>.from(
          widget.vaultState.summary?.recentTransactions ?? [],
        )..sort((a, b) => a.timestampMs.compareTo(b.timestampMs));
        final seqIdx = allTxs.indexWhere((t) => t.id == tx.id);
        final seqNum = seqIdx >= 0 ? seqIdx + 1 : 1;
        return TransactionReceiptSheet(
          key: ValueKey('receipt_${tx.id}_${tx.amountCents}_${tx.timestampMs}'),
          transaction: tx,
          account: widget.vaultState.findAccountById(tx.accountId),
          toAccount: widget.vaultState.findAccountById(tx.toAccountId),
          sequenceNumber: seqNum,
          onEdit: () {
            HapticFeedback.lightImpact();
            final editMode = switch (tx.txType.toUpperCase()) {
              'INCOME' => MorphCardMode.logIncome,
              'TRANSFER' => MorphCardMode.logTransfer,
              _ => MorphCardMode.logExpense,
            };
            _switchMorphedMode(
              mode: editMode,
              editingTx: tx,
              returnToReceiptTx: tx,
            );
          },
          onDelete: () {
            HapticFeedback.lightImpact();
            final payeeOrCat = tx.payee.isNotEmpty ? tx.payee : tx.category;
            final amountStr = (tx.amountCents / 100.0).toStringAsFixed(2);
            _switchMorphedMode(
              mode: MorphCardMode.confirmDelete,
              returnToReceiptTx: tx,
              deleteConfig: ConfirmDeleteConfig(
                title: 'Delete Transaction?',
                message:
                    'Are you sure you want to delete this \$$amountStr transaction for "$payeeOrCat"? This will revert its effect on your balance.',
                cardHeight: 182.0,
                onConfirm: () async {
                  HapticFeedback.heavyImpact();
                  await widget.vaultState.deleteTx(tx.id);
                },
              ),
            );
          },
        );
      case MorphCardMode.confirmDelete:
        if (_deleteConfig == null) return const SizedBox.shrink();
        return SizedBox(
          key: ValueKey(_deleteConfig!.title),
          height: _deleteConfig!.cardHeight,
          child: DeleteConfirmSheet(
            title: _deleteConfig!.title,
            message: _deleteConfig!.message,
            confirmLabel: _deleteConfig!.confirmLabel,
            onCancel: _onDeleteCancelled,
            onConfirm: () async {
              final fn = _deleteConfig!.onConfirm;
              _returnToReceiptTx = null;
              _closeNavbarMorph();
              await fn();
            },
          ),
        );
      case MorphCardMode.logExpense:
        return LogExpenseSheet(
          key: ValueKey(_editingTransaction?.id ?? 'add_expense'),
          vaultState: widget.vaultState,
          onClose: _onFormSavedOrClose,
          isEmbedded: true,
          transaction: _editingTransaction,
        );
      case MorphCardMode.logIncome:
        return LogIncomeSheet(
          key: ValueKey(_editingTransaction?.id ?? 'add_income'),
          vaultState: widget.vaultState,
          onClose: _onFormSavedOrClose,
          isEmbedded: true,
          transaction: _editingTransaction,
        );
      case MorphCardMode.logTransfer:
        return LogTransferSheet(
          key: ValueKey(_editingTransaction?.id ?? 'add_transfer'),
          vaultState: widget.vaultState,
          onClose: _onFormSavedOrClose,
          isEmbedded: true,
          transaction: _editingTransaction,
        );
      case MorphCardMode.exportVault:
        return ExportVaultSheet(
          key: const ValueKey('export_vault'),
          vaultState: widget.vaultState,
          onClose: _closeNavbarMorph,
          onToast: ({
            required IconData icon,
            required Color iconColor,
            required String title,
            required String subtitle,
          }) {
            if (!mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.sheetSurface,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: AppColors.ink(0.14), width: 1),
                  ),
                  content: Row(
                    children: [
                      Icon(icon, color: iconColor, size: 19),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: AppColors.ink(0.65),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
          },
        );
      case MorphCardMode.accountForm:
        return AddAccountSheet(
          key: ValueKey(_editingAccount?.id ?? 'add_account'),
          vaultState: widget.vaultState,
          onClose: _closeNavbarMorph,
          isEmbedded: true,
          initialAccount: _editingAccount,
        );
      case MorphCardMode.budgetForm:
        final editingBudget = _editingBudget;
        return AddBudgetSheet(
          key: ValueKey(
            editingBudget?.id ?? _prefillBudgetCategory ?? 'add_budget',
          ),
          vaultState: widget.vaultState,
          isEmbedded: true,
          initialBudget: editingBudget,
          initialCategory: _prefillBudgetCategory,
          onClose: _closeNavbarMorph,
          onSave: (name, cat, limit) => widget.vaultState.updateBudget(
            name: name,
            category: cat,
            limitCents: limit,
          ),
          onDelete: editingBudget == null
              ? null
              : () {
                  final label = editingBudget.name.trim().isNotEmpty
                      ? editingBudget.name.trim()
                      : editingBudget.category;
                  _switchMorphedMode(
                    mode: MorphCardMode.confirmDelete,
                    deleteConfig: ConfirmDeleteConfig(
                      title: 'Delete "$label"?',
                      message:
                          'This removes the budget limit. Past transactions stay untouched.',
                      cardHeight: 176.0,
                      onConfirm: () async {
                        HapticFeedback.heavyImpact();
                        await widget.vaultState.removeBudget(editingBudget.id);
                      },
                    ),
                  );
                },
        );
    }
  }

  Widget _buildSpeedDialPill({
    required String label,
    required Animation<double> animation,
    required VoidCallback onTap,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final val = animation.value;
        if (val <= 0.001) return const SizedBox.shrink();

        return Opacity(
          opacity: val.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 24 * (1.0 - val)),
            child: Transform.scale(
              scale: 0.85 + (val * 0.15),
              alignment: Alignment.centerRight,
              child: GlassButton.custom(
                onTap: onTap,
                width: 118,
                height: 44,
                shape: const LiquidRoundedRectangle(borderRadius: 22.0),
                ambientBaseLight: 0.0,
                glowRadius: 0.0,
                glowOpacity: 0.0,
                settings: LiquidGlassSettings(
                  glassColor: AppColors.isLight
                      ? const Color(0x12FFFFFF)
                      : const Color(0x06FFFFFF),
                  thickness: 20,
                  blur: 1.5,
                  chromaticAberration: 0.012,
                  saturation: AppColors.isLight ? 1.2 : 1.3,
                  lightIntensity: AppColors.isLight ? 0.24 : 0.12,
                  ambientStrength: AppColors.isLight ? 0.22 : 0.15,
                  shadowElevation: 6.0,
                ),
                quality: GlassQuality.premium,
                useOwnLayer: true,
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: AppColors.isLight
                          ? AppColors.textPrimary
                          : Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'PlusJakartaSans',
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

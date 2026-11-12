import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/analytics/analytics_screen.dart';
import 'presentation/screens/budgets/budgets_screen.dart';
import 'presentation/screens/ledger/ledger_screen.dart';
import 'presentation/screens/log_transaction/log_transaction_sheet.dart';
import 'presentation/screens/overview/overview_screen.dart';
import 'presentation/widgets/liquid_bottom_bar.dart';
import 'state/vault_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final vaultState = VaultState();
  await vaultState.initialize();

  runApp(LedgrApp(vaultState: vaultState));
}

class LedgrApp extends StatelessWidget {
  final VaultState vaultState;

  const LedgrApp({super.key, required this.vaultState});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ledgr',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: MainShell(vaultState: vaultState),
    );
  }
}

class MainShell extends StatefulWidget {
  final VaultState vaultState;

  const MainShell({super.key, required this.vaultState});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  void _openLogSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LogTransactionSheet(vaultState: widget.vaultState),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.vaultState,
      builder: (context, _) {
        if (widget.vaultState.isLoading) {
          return const Scaffold(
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
                    'Opening Rust Encrypted SQLite Vault...',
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

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              IndexedStack(
                index: currentTab,
                children: [
                  OverviewScreen(
                    vaultState: widget.vaultState,
                    onLogEntryPressed: _openLogSheet,
                    onNavigateTab: (index) => widget.vaultState.switchTab(index),
                  ),
                  LedgerScreen(
                    vaultState: widget.vaultState,
                    onLogEntryPressed: _openLogSheet,
                  ),
                  BudgetsScreen(
                    vaultState: widget.vaultState,
                  ),
                  AnalyticsScreen(
                    vaultState: widget.vaultState,
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LiquidBottomBar(
                  currentIndex: currentTab,
                  onTabSelected: (index) => widget.vaultState.switchTab(index),
                  onLogPressed: _openLogSheet,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

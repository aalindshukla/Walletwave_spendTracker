import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense.dart';
import '../services/sms_service.dart';
import '../services/database_service.dart';
import '../services/vendor_learning_service.dart';
import '../services/notification_service.dart';
import '../widgets/expense_popup.dart';
import '../widgets/add_expense_dialog.dart';
import '../widgets/glassmorphic_card.dart';
import '../widgets/animated_spending_ring.dart';
import '../widgets/category_chip.dart';
import 'history_screen.dart';
import 'analytics_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  double monthlySpending = 0.0;
  double monthlyBudget = 50000.0;
  int monthlyTransactions = 0;
  Map<String, double> categorySpending = {};
  List<Expense> recentExpenses = [];
  bool isLoading = true;
  int _currentIndex = 0;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _loadBudget();
    _loadDashboard();
    _initializeSmsService();
  }

  Future<void> _loadBudget() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      monthlyBudget = prefs.getDouble('monthly_budget') ?? 50000.0;
    });
  }

  Future<void> _loadDashboard() async {
    try {
      final now = DateTime.now();
      final spending = await DatabaseService.instance.getMonthlySpending(now.year, now.month);
      final total = await DatabaseService.instance.getMonthlyTotal(now.year, now.month);
      final txnCount = await DatabaseService.instance.getMonthlyTransactionCount(now.year, now.month);
      final recent = await DatabaseService.instance.getRecentExpenses(limit: 5);

      setState(() {
        categorySpending = spending;
        monthlySpending = total;
        monthlyTransactions = txnCount;
        recentExpenses = recent;
        isLoading = false;
      });
      _fadeController.forward();
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _fadeController.forward();
    }
  }

  void _initializeSmsService() async {
    if (kIsWeb) return;

    try {
      final hasPermission = await SmsService.instance.checkPermission();
      if (hasPermission) {
        SmsService.instance.startListening(_handleDebitDetected);
      } else {
        final granted = await SmsService.instance.requestPermission();
        if (granted) {
          SmsService.instance.startListening(_handleDebitDetected);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('SMS permission needed for auto-detection'),
              backgroundColor: const Color(0xFF1A1F36),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      }
    } catch (_) {}
  }

  void _handleDebitDetected(SmsParseResult result) async {
    // Check if vendor is known
    if (result.vendor != null && result.vendor!.isNotEmpty) {
      final autoCategory =
          await VendorLearningService.instance.autoCategorize(result.vendor);

      if (autoCategory != null) {
        // Auto-categorize! Save directly and notify.
        await _saveExpense(
          result.amount,
          autoCategory,
          result.message,
          null,
          result.vendor,
        );

        // Show notification instead of popup
        try {
          await NotificationService.instance.showAutoCategorizationNotification(
            vendor: result.vendor!,
            amount: result.amount,
            category: autoCategory,
          );
        } catch (_) {}

        // Show in-app toast
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Color(0xFF4ECDC4), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '₹${NumberFormat('#,##,###').format(result.amount)} at ${result.vendor} → $autoCategory',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF1A1F36),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 3),
            ),
          );
          _loadDashboard();
        }
        return;
      }
    }

    // Unknown vendor — show categorization popup
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        builder: (ctx) => ExpensePopup(
          amount: result.amount,
          bankMessage: result.message,
          vendor: result.vendor,
          onCategorySelected: (category, description, rememberVendor) async {
            await _saveExpense(
              result.amount,
              category,
              result.message,
              description,
              result.vendor,
            );

            // Learn vendor mapping if user opted in
            if (rememberVendor && result.vendor != null && result.vendor!.isNotEmpty) {
              await VendorLearningService.instance.learnMapping(
                result.vendor!,
                category,
              );
            }

            if (!ctx.mounted) return;
            Navigator.of(ctx).pop();
            _loadDashboard();
          },
        ),
      );
    }
  }

  Future<void> _saveExpense(
    double amount,
    String category,
    String bankMessage,
    String? description,
    String? vendor,
  ) async {
    await DatabaseService.instance.insertExpense(
      Expense(
        amount: amount,
        category: category,
        date: DateTime.now(),
        bankMessage: bankMessage,
        description: description,
        vendor: vendor,
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    try {
      if (!kIsWeb) SmsService.instance.stopListening();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildHomeBody(),
      const AnalyticsScreen(),
      const HistoryScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      body: screens[_currentIndex],
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF12162B),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.05)),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF6C63FF),
        unselectedItemColor: Colors.white.withOpacity(0.3),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_rounded),
            label: 'Analytics',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
      );
    }

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF6C63FF),
          backgroundColor: const Color(0xFF1A1F36),
          onRefresh: _loadDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAppBar(),
                const SizedBox(height: 24),
                _buildSpendingCard(),
                const SizedBox(height: 20),
                _buildQuickActions(),
                const SizedBox(height: 24),
                _buildTopCategories(),
                const SizedBox(height: 24),
                _buildRecentTransactions(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good Morning'
        : now.hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Aalind',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            DateFormat('MMM yyyy').format(now),
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSpendingCard() {
    return GlassmorphicCard(
      gradientColors: const [Color(0xFF6C63FF), Color(0xFF4ECDC4)],
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Spending',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '₹${NumberFormat('#,##,###').format(monthlySpending)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildMiniStat(
                      Icons.receipt_long_rounded,
                      '$monthlyTransactions',
                      'transactions',
                    ),
                    const SizedBox(width: 20),
                    _buildMiniStat(
                      Icons.calculate_rounded,
                      monthlyTransactions > 0
                          ? '₹${NumberFormat('#,##,###').format(monthlySpending / monthlyTransactions)}'
                          : '₹0',
                      'avg/txn',
                    ),
                  ],
                ),
              ],
            ),
          ),
          AnimatedSpendingRing(
            spent: monthlySpending,
            budget: monthlyBudget,
            size: 120,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String value, String label) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.white.withOpacity(0.4)),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.35),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            'Add Expense',
            Icons.add_rounded,
            const [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
            () {
              showDialog(
                context: context,
                barrierColor: Colors.black54,
                builder: (ctx) => AddExpenseDialog(
                  onExpenseAdded: _loadDashboard,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionButton(
            'Scan SMS',
            Icons.sms_rounded,
            const [Color(0xFF6C63FF), Color(0xFF4ECDC4)],
            () async {
              if (kIsWeb) return;
              try {
                await SmsService.instance.checkRecentMessages();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Scanning recent messages...'),
                      backgroundColor: const Color(0xFF1A1F36),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
              } catch (_) {}
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    List<Color> gradient,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopCategories() {
    if (categorySpending.isEmpty) {
      return _buildEmptyState('No spending data yet', Icons.pie_chart_rounded);
    }

    final sorted = categorySpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(4).toList();
    final maxValue = top.first.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Top Categories',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _currentIndex = 1),
              child: Text(
                'See All →',
                style: TextStyle(
                  color: const Color(0xFF6C63FF).withOpacity(0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...top.map((entry) {
          final percentage = monthlySpending > 0
              ? (entry.value / monthlySpending * 100)
              : 0.0;
          final barWidth = maxValue > 0 ? (entry.value / maxValue) : 0.0;
          final color = AppCategories.getColor(entry.key);
          final icon = AppCategories.getIcon(entry.key);

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassmorphicCard(
              padding: const EdgeInsets.all(14),
              opacity: 0.05,
              borderRadius: 14,
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: color, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${NumberFormat('#,##,###').format(entry.value)}',
                            style: TextStyle(
                              color: color,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${percentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: barWidth),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          backgroundColor: Colors.white.withOpacity(0.05),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                          minHeight: 5,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRecentTransactions() {
    if (recentExpenses.isEmpty) {
      return _buildEmptyState('No recent transactions', Icons.receipt_long_rounded);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Transactions',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _currentIndex = 2),
              child: Text(
                'See All →',
                style: TextStyle(
                  color: const Color(0xFF6C63FF).withOpacity(0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...recentExpenses.map((expense) {
          final color = AppCategories.getColor(expense.category);
          final icon = AppCategories.getIcon(expense.category);

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.vendor ?? expense.category,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${expense.category} • ${_formatTime(expense.date)}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.35),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '-₹${NumberFormat('#,##,###').format(expense.amount)}',
                  style: const TextStyle(
                    color: Color(0xFFFF6B6B),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return GlassmorphicCard(
      opacity: 0.04,
      padding: const EdgeInsets.all(30),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 40, color: Colors.white.withOpacity(0.15)),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                color: Colors.white.withOpacity(0.3),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM dd').format(date);
  }
}

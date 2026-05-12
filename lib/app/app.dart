import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/injection.dart';
import '../features/core_data/domain/models/transaction.dart';
import '../features/core_data/domain/repositories/transaction_repository.dart';
import '../features/core_data/domain/repositories/account_repository.dart';
import '../features/core_data/domain/repositories/category_repository.dart';
import '../features/core_data/domain/repositories/budget_repository.dart';
import '../features/recording/domain/services/recording_service.dart';
import '../features/recording/data/nlp/nlp_engine.dart';
import '../features/recording/presentation/bloc/recording_bloc.dart';
import '../features/recording/presentation/pages/quick_record_page.dart';
import '../features/recording/presentation/pages/manual_record_page.dart';
import '../features/recording/presentation/pages/record_list_page.dart';
import '../features/audit/domain/engines/audit_engine.dart';
import '../features/audit/domain/services/audit_service.dart';
import '../features/audit/presentation/bloc/audit_bloc.dart';
import '../features/audit/presentation/pages/audit_queue_page.dart';
import '../features/reports/domain/engines/report_engine.dart';
import '../features/reports/domain/services/report_service.dart';
import '../features/reports/presentation/bloc/report_bloc.dart';
import '../features/reports/presentation/pages/report_overview_page.dart';
import '../features/accounts_budget/domain/managers/account_manager.dart';
import '../features/accounts_budget/domain/managers/budget_manager.dart';
import '../features/accounts_budget/presentation/bloc/account_budget_bloc.dart';
import '../features/accounts_budget/presentation/pages/account_list_page.dart';

class LedgerlyApp extends StatelessWidget {
  const LedgerlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ledgerly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 1,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const MainPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;
  double _todayIncome = 0;
  double _todayExpense = 0;
  List<dynamic> _recentTransactions = [];
  List<dynamic> _categories = [];
  final _accountPageKey = GlobalKey<State>();

  String _txTitle(dynamic tx) {
    if (tx.merchant != null && tx.merchant!.isNotEmpty) return tx.merchant!;
    if (tx.note != null && tx.note!.isNotEmpty) return tx.note!;
    final cat = _categories.where((c) => c.id == tx.categoryId).firstOrNull;
    if (cat != null) return '${cat.icon} ${cat.name}';
    return '记账';
  }

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    final txRepo = getIt<TransactionRepository>();
    final catRepo = getIt<CategoryRepository>();
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final allTransactions = await txRepo.getAll(
      startDate: startOfDay,
      endDate: endOfDay,
    );

    double income = 0;
    double expense = 0;
    for (final tx in allTransactions) {
      if (tx.type == TransactionType.income) {
        income += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        expense += tx.amount;
      }
    }

    final recent = await txRepo.getAll(limit: 10);
    final cats = await catRepo.getAll();

    if (mounted) {
      setState(() {
        _todayIncome = income;
        _todayExpense = expense;
        _recentTransactions = recent;
        _categories = cats;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomePage(),
          _buildReportPage(),
          _buildAuditPage(),
          _buildAccountPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          // 切换到首页时刷新数据
          if (index == 0) _loadHomeData();
          // 切换到账户页时刷新账户数据
          if (index == 3) {
            // 触发账户页刷新
            final state = _accountPageKey.currentState;
            if (state != null) {
              (state as dynamic).refresh();
            }
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: '报表',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: '审核',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: '账户',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'home_fab',
        onPressed: () => _showQuickRecord(context),
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildHomePage() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ledgerly'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('设置页面开发中...')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 今日概览卡片
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '今日概览',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem('收入', '¥${_todayIncome.toStringAsFixed(2)}', Colors.green),
                      _buildStatItem('支出', '¥${_todayExpense.toStringAsFixed(2)}', Colors.red),
                      _buildStatItem('结余', '¥${(_todayIncome - _todayExpense).toStringAsFixed(2)}', Colors.blue),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 快捷操作
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '快捷操作',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildQuickAction(
                        Icons.edit_note,
                        '快捷记账',
                        () => _showQuickRecord(context),
                      ),
                      _buildQuickAction(
                        Icons.list_alt,
                        '手动记账',
                        () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ManualRecordPage(userId: 'local-user'),
                            ),
                          ).then((_) => _loadHomeData());
                        },
                      ),
                      _buildQuickAction(
                        Icons.receipt_long,
                        '审核队列',
                        () => setState(() => _currentIndex = 2),
                      ),
                      _buildQuickAction(
                        Icons.pie_chart,
                        '查看报表',
                        () => setState(() => _currentIndex = 1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 最近交易
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '最近交易',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const RecordListPage()),
                          ).then((_) => _loadHomeData());
                        },
                        child: const Text('查看全部'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_recentTransactions.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(Icons.receipt_long, size: 48, color: Colors.grey),
                            SizedBox(height: 8),
                            Text(
                              '还没有交易记录',
                              style: TextStyle(color: Colors.grey),
                            ),
                            SizedBox(height: 4),
                            Text(
                              '点击 + 开始记账',
                              style: TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...(_recentTransactions.map((tx) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: tx.type == TransactionType.income
                            ? Colors.green.shade100
                            : Colors.red.shade100,
                        child: Icon(
                          tx.type == TransactionType.income
                              ? Icons.arrow_downward
                              : Icons.arrow_upward,
                          color: tx.type == TransactionType.income
                              ? Colors.green
                              : Colors.red,
                          size: 20,
                        ),
                      ),
                      title: Text(_txTitle(tx)),
                      subtitle: Text(
                        '${tx.createdAt.month}/${tx.createdAt.day} ${tx.createdAt.hour.toString().padLeft(2, '0')}:${tx.createdAt.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Text(
                        '${tx.type == TransactionType.income ? '+' : '-'}¥${tx.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: tx.type == TransactionType.income
                              ? Colors.green
                              : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportPage() {
    return BlocProvider(
      create: (context) => ReportBloc(
        ReportService(
          getIt<TransactionRepository>(),
          getIt<CategoryRepository>(),
          getIt<BudgetRepository>(),
          ReportEngine(),
        ),
      ),
      child: const ReportOverviewPage(),
    );
  }

  Widget _buildAuditPage() {
    return BlocProvider(
      create: (context) => AuditBloc(
        AuditService(
          getIt<TransactionRepository>(),
          getIt<AccountRepository>(),
          AuditEngine(),
        ),
      ),
      child: const AuditQueuePage(),
    );
  }

  Widget _buildAccountPage() {
    return BlocProvider(
      create: (context) => AccountBudgetBloc(
        AccountManager(getIt<AccountRepository>(), getIt<TransactionRepository>()),
        BudgetManager(getIt<BudgetRepository>()),
      ),
      child: AccountListPage(key: _accountPageKey, userId: 'local-user'),
    );
  }

  Widget _buildStatItem(String label, String amount, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, size: 32, color: Theme.of(context).primaryColor),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  void _showQuickRecord(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => BlocProvider(
        create: (context) => RecordingBloc(
          RecordingService(
            getIt<TransactionRepository>(),
            getIt<AccountRepository>(),
            getIt<CategoryRepository>(),
            NlpEngine(),
          ),
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.8,
          child: const QuickRecordPage(userId: 'local-user'),
        ),
      ),
    ).then((_) => _loadHomeData());
  }
}

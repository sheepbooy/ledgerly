import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/injection.dart';
import '../features/core_data/domain/repositories/transaction_repository.dart';
import '../features/core_data/domain/repositories/account_repository.dart';
import '../features/core_data/domain/repositories/category_repository.dart';
import '../features/core_data/domain/repositories/budget_repository.dart';
import '../features/recording/domain/services/recording_service.dart';
import '../features/recording/data/nlp/nlp_engine.dart';
import '../features/recording/presentation/bloc/recording_bloc.dart';
import '../features/recording/presentation/pages/quick_record_page.dart';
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
              // TODO: 设置页面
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
                      _buildStatItem('收入', '¥0.00', Colors.green),
                      _buildStatItem('支出', '¥0.00', Colors.red),
                      _buildStatItem('结余', '¥0.00', Colors.blue),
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
                        '记一笔',
                        () => _showQuickRecord(context),
                      ),
                      _buildQuickAction(
                        Icons.mic,
                        '语音记账',
                        () {
                          // TODO: 语音记账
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
                          // TODO: 查看全部
                        },
                        child: const Text('查看全部'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                  ),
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
      child: const AccountListPage(userId: 'local-user'),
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
    );
  }
}

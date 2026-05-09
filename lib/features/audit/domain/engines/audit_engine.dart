import '../../../core_data/domain/models/transaction.dart';

class DuplicateGroup {
  final List<Transaction> transactions;
  final DuplicateType type;

  const DuplicateGroup({
    required this.transactions,
    required this.type,
  });
}

enum DuplicateType {
  exact, // 完全相同（金额、时间、商户）
  similar, // 相似（金额相同，时间接近）
}

class TransferPair {
  final Transaction expense;
  final Transaction income;
  final double confidence;

  const TransferPair({
    required this.expense,
    required this.income,
    required this.confidence,
  });
}

class AuditResult {
  final bool shouldAutoApprove;
  final String? reason;

  const AuditResult({
    required this.shouldAutoApprove,
    this.reason,
  });
}

class AuditEngine {
  // 重复检测时间窗口（分钟）
  static const int _duplicateTimeWindowMinutes = 30;

  // 转账检测时间窗口（分钟）
  static const int _transferTimeWindowMinutes = 10;

  // 金额误差范围（用于相似匹配）
  static const double _amountTolerance = 0.01;

  /// 检测重复记录
  List<DuplicateGroup> detectDuplicates(List<Transaction> transactions) {
    final groups = <DuplicateGroup>[];
    final processed = <String>{};

    for (var i = 0; i < transactions.length; i++) {
      if (processed.contains(transactions[i].id)) continue;

      final current = transactions[i];
      final duplicates = <Transaction>[current];

      for (var j = i + 1; j < transactions.length; j++) {
        if (processed.contains(transactions[j].id)) continue;

        final other = transactions[j];
        final type = _checkDuplicate(current, other);
        if (type != null) {
          duplicates.add(other);
          processed.add(other.id);
        }
      }

      if (duplicates.length > 1) {
        processed.add(current.id);
        groups.add(DuplicateGroup(
          transactions: duplicates,
          type: _getDuplicateType(duplicates),
        ));
      }
    }

    return groups;
  }

  DuplicateType? _checkDuplicate(Transaction a, Transaction b) {
    // 必须金额相同
    if ((a.amount - b.amount).abs() > _amountTolerance) return null;

    // 必须类型相同
    if (a.type != b.type) return null;

    // 时间窗口检查
    final timeDiff = a.createdAt.difference(b.createdAt).abs();
    if (timeDiff.inMinutes > _duplicateTimeWindowMinutes) return null;

    // 完全相同：商户也相同
    if (a.merchant != null && a.merchant == b.merchant) {
      return DuplicateType.exact;
    }

    // 相似：金额相同，时间接近
    return DuplicateType.similar;
  }

  DuplicateType _getDuplicateType(List<Transaction> transactions) {
    final merchants = transactions.where((t) => t.merchant != null).map((t) => t.merchant).toSet();
    return merchants.length == 1 ? DuplicateType.exact : DuplicateType.similar;
  }

  /// 检测缺失记录
  List<Transaction> detectMissing({
    required List<Transaction> manual,
    required List<Transaction> fromNotifications,
  }) {
    final missing = <Transaction>[];

    for (final notification in fromNotifications) {
      // 检查是否有对应的手动记录
      final hasMatch = manual.any((m) =>
          (m.amount - notification.amount).abs() < _amountTolerance &&
          m.createdAt.difference(notification.createdAt).abs().inHours < 24);

      if (!hasMatch) {
        missing.add(notification);
      }
    }

    return missing;
  }

  /// 识别转账
  List<TransferPair> detectTransfers(List<Transaction> transactions) {
    final pairs = <TransferPair>[];
    final processed = <String>{};

    // 找出所有支出和收入
    final expenses = transactions.where((t) => t.type == TransactionType.expense).toList();
    final incomes = transactions.where((t) => t.type == TransactionType.income).toList();

    for (final expense in expenses) {
      if (processed.contains(expense.id)) continue;

      for (final income in incomes) {
        if (processed.contains(income.id)) continue;

        final pair = _checkTransfer(expense, income);
        if (pair != null) {
          pairs.add(pair);
          processed.add(expense.id);
          processed.add(income.id);
          break;
        }
      }
    }

    return pairs;
  }

  TransferPair? _checkTransfer(Transaction expense, Transaction income) {
    // 金额必须相同
    if ((expense.amount - income.amount).abs() > _amountTolerance) return null;

    // 时间窗口检查
    final timeDiff = expense.createdAt.difference(income.createdAt).abs();
    if (timeDiff.inMinutes > _transferTimeWindowMinutes) return null;

    // 必须来自不同账户
    if (expense.accountId == income.accountId) return null;

    // 计算置信度
    double confidence = 0.5; // 基础置信度
    if (timeDiff.inMinutes < 5) confidence += 0.3;
    if (timeDiff.inMinutes < 2) confidence += 0.2;

    return TransferPair(
      expense: expense,
      income: income,
      confidence: confidence.clamp(0.0, 1.0),
    );
  }

  /// 标记异常交易
  List<Transaction> detectAnomalies(List<Transaction> transactions) {
    final anomalies = <Transaction>[];

    if (transactions.isEmpty) return anomalies;

    // 计算平均金额
    final amounts = transactions.map((t) => t.amount).toList();
    final avg = amounts.reduce((a, b) => a + b) / amounts.length;
    final stdDev = _calculateStdDev(amounts, avg);

    for (final tx in transactions) {
      // 金额异常大（超过3个标准差）
      if (tx.amount > avg + 3 * stdDev) {
        anomalies.add(tx);
        continue;
      }

      // 非常规时间（凌晨2-5点）
      final hour = tx.createdAt.hour;
      if (hour >= 2 && hour <= 5) {
        anomalies.add(tx);
        continue;
      }
    }

    return anomalies;
  }

  double _calculateStdDev(List<double> values, double mean) {
    if (values.isEmpty) return 0;
    final sumSquaredDiff = values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b);
    return (sumSquaredDiff / values.length).sqrt();
  }

  /// 应用审核规则
  AuditResult applyRules(Transaction transaction, {double autoApproveThreshold = 50.0}) {
    // 规则1：金额小于阈值自动通过
    if (transaction.amount < autoApproveThreshold) {
      return AuditResult(
        shouldAutoApprove: true,
        reason: '金额小于${autoApproveThreshold}元，自动通过',
      );
    }

    // 规则2：手动记录自动通过
    if (transaction.source == TransactionSource.manual) {
      return const AuditResult(
        shouldAutoApprove: true,
        reason: '手动记录，自动通过',
      );
    }

    // 默认需要审核
    return const AuditResult(
      shouldAutoApprove: false,
      reason: '需要人工审核',
    );
  }
}

extension _DoubleSqrt on double {
  double sqrt() {
    if (this < 0) return 0;
    double guess = this / 2;
    for (var i = 0; i < 10; i++) {
      guess = (guess + this / guess) / 2;
    }
    return guess;
  }
}

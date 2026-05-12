import '../../core_data/domain/models/transaction.dart';

class ParsedNotification {
  final double? amount;
  final String? merchant;
  final TransactionType type;
  final String source;
  final DateTime? time;
  final String rawText;

  const ParsedNotification({
    this.amount,
    this.merchant,
    this.type = TransactionType.expense,
    required this.source,
    this.time,
    required this.rawText,
  });

  bool get isValid => amount != null && amount! > 0;
}

class NotificationParser {
  static final _alipayPatterns = [
    RegExp(r'支付宝.*?支付.*?(\d+\.?\d*)元'),
    RegExp(r'你已成功付款(\d+\.?\d*)元'),
    RegExp(r'向(.+?)付款(\d+\.?\d*)元'),
    RegExp(r'收到(.+?)转账(\d+\.?\d*)元'),
  ];

  static final _wechatPatterns = [
    RegExp(r'微信支付.*?(\d+\.?\d*)元'),
    RegExp(r'你已付款¥(\d+\.?\d*)'),
    RegExp(r'收款.*?(\d+\.?\d*)元'),
  ];

  static final _bankPatterns = [
    RegExp(r'支出.*?人民币(\d+\.?\d*)'),
    RegExp(r'支出.*?(\d+\.?\d*)元'),
    RegExp(r'消费.*?人民币(\d+\.?\d*)'),
    RegExp(r'收入.*?(\d+\.?\d*)元'),
    RegExp(r'转入.*?(\d+\.?\d*)元'),
    RegExp(r'工资.*?(\d+\.?\d*)元'),
  ];

  ParsedNotification parse(String text, String packageName) {
    final source = _identifySource(packageName);

    switch (source) {
      case 'alipay':
        return _parseAlipay(text);
      case 'wechat':
        return _parseWechat(text);
      case 'bank':
        return _parseBank(text);
      default:
        return _parseGeneric(text, source);
    }
  }

  String _identifySource(String packageName) {
    final lower = packageName.toLowerCase();
    if (lower.contains('alipay')) return 'alipay';
    if (lower.contains('wechat') || lower.contains('tencent.mm')) {
      return 'wechat';
    }
    if (_isBankApp(lower)) return 'bank';
    return packageName;
  }

  bool _isBankApp(String packageName) {
    const bankKeywords = ['icbc', 'ccb', 'boc', 'abc', 'cmb', 'citic', 'bank'];
    return bankKeywords.any((k) => packageName.toLowerCase().contains(k));
  }

  ParsedNotification _parseAlipay(String text) {
    for (final pattern in _alipayPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final isIncome = text.contains('收到') || text.contains('转账');
        final amountStr = match.group(match.groupCount);
        final amount = double.tryParse(amountStr ?? '');

        String? merchant;
        if (match.groupCount >= 2) {
          merchant = match.group(1);
        } else {
          merchant = _extractMerchant(text);
        }

        return ParsedNotification(
          amount: amount,
          merchant: merchant,
          type: isIncome ? TransactionType.income : TransactionType.expense,
          source: 'alipay',
          time: DateTime.now(),
          rawText: text,
        );
      }
    }
    return ParsedNotification(source: 'alipay', rawText: text);
  }

  ParsedNotification _parseWechat(String text) {
    for (final pattern in _wechatPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final isIncome = text.contains('收款') || text.contains('收到');
        final amountStr = match.group(1);
        final amount = double.tryParse(amountStr ?? '');

        return ParsedNotification(
          amount: amount,
          merchant: _extractMerchant(text),
          type: isIncome ? TransactionType.income : TransactionType.expense,
          source: 'wechat',
          time: DateTime.now(),
          rawText: text,
        );
      }
    }
    return ParsedNotification(source: 'wechat', rawText: text);
  }

  ParsedNotification _parseBank(String text) {
    for (final pattern in _bankPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final isIncome = text.contains('收入') ||
            text.contains('转入') ||
            text.contains('工资');
        final amountStr = match.group(1);
        final amount = double.tryParse(amountStr ?? '');

        return ParsedNotification(
          amount: amount,
          merchant: _extractMerchant(text),
          type: isIncome ? TransactionType.income : TransactionType.expense,
          source: 'bank',
          time: DateTime.now(),
          rawText: text,
        );
      }
    }
    return ParsedNotification(source: 'bank', rawText: text);
  }

  ParsedNotification _parseGeneric(String text, String source) {
    final amountPattern = RegExp(r'(\d+\.?\d*)元');
    final match = amountPattern.firstMatch(text);
    if (match != null) {
      final amount = double.tryParse(match.group(1) ?? '');
      final isIncome = text.contains('收入') || text.contains('收到');
      return ParsedNotification(
        amount: amount,
        merchant: _extractMerchant(text),
        type: isIncome ? TransactionType.income : TransactionType.expense,
        source: source,
        time: DateTime.now(),
        rawText: text,
      );
    }
    return ParsedNotification(source: source, rawText: text);
  }

  String? _extractMerchant(String text) {
    final patterns = [
      RegExp(r'在(.+?)消费'),
      RegExp(r'向(.+?)付'),
      RegExp(r'(.+?)商户'),
      RegExp(r'收到(.+?)的'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final merchant = match.group(1)?.trim();
        if (merchant != null && merchant.length <= 20) return merchant;
      }
    }
    return null;
  }
}

import '../../../core_data/domain/models/transaction.dart';

class ParseResult {
  final double? amount;
  final String? categoryId;
  final String? accountId;
  final DateTime? time;
  final TransactionType type;
  final String? merchant;
  final String? note;
  final double confidence;

  const ParseResult({
    this.amount,
    this.categoryId,
    this.accountId,
    this.time,
    this.type = TransactionType.expense,
    this.merchant,
    this.note,
    this.confidence = 0.0,
  });
}

class NlpPreference {
  final String keyword;
  final String categoryId;
  final String? accountId;
  final int hitCount;

  const NlpPreference({
    required this.keyword,
    required this.categoryId,
    this.accountId,
    this.hitCount = 1,
  });
}

class NlpEngine {
  final List<NlpPreference> _userPreferences;

  NlpEngine({List<NlpPreference> userPreferences = const []})
      : _userPreferences = userPreferences;

  // 金额匹配模式
  static final _amountPatterns = [
    RegExp(r'(\d+\.?\d*)\s*[元块钱圆]'),
    RegExp(r'[¥￥]\s*(\d+\.?\d*)'),
    RegExp(r'(\d+\.?\d*)'),
  ];

  // 收入关键词
  static final _incomeKeywords = [
    '收入', '工资', '薪水', '奖金', '红包', '退款', '返现', '收益', '进账',
  ];

  // 分类关键词映射
  static final Map<String, List<String>> _categoryKeywords = {
    '餐饮': ['吃饭', '午饭', '晚饭', '早餐', '外卖', '餐厅', '饭店', '食堂', '快餐', '火锅', '烧烤', '奶茶', '咖啡', '星巴克', '麦当劳', '肯德基'],
    '交通': ['打车', '滴滴', '地铁', '公交', '出租', '加油', '停车', '高铁', '火车', '飞机', '机票'],
    '购物': ['淘宝', '京东', '拼多多', '超市', '商场', '买', '购物'],
    '居家': ['房租', '水电', '物业', '网费', '话费', '燃气'],
    '娱乐': ['电影', '游戏', 'KTV', '酒吧', '旅游', '酒店'],
    '医疗': ['医院', '药店', '体检', '挂号'],
    '教育': ['课程', '培训', '书籍', '学费'],
    '人情': ['红包', '礼物', '请客', '份子钱'],
  };

  // 支付方式关键词
  static final Map<String, String> _paymentKeywords = {
    '支付宝': 'alipay',
    '微信': 'wechat',
    '花呗': 'alipay',
    '信用卡': 'credit',
    '银行卡': 'bank',
    '现金': 'cash',
  };

  // 时间关键词
  static final Map<String, int> _timeKeywords = {
    '今天': 0,
    '昨天': -1,
    '前天': -2,
    '明天': 1,
    '后天': 2,
  };

  /// 解析自然语言输入
  ParseResult parse(String input) {
    if (input.trim().isEmpty) {
      return const ParseResult();
    }

    double? amount;
    String? categoryId;
    String? accountId;
    DateTime? time;
    TransactionType type = TransactionType.expense;
    String? merchant;
    double confidence = 0.0;

    // 1. 解析金额
    amount = extractAmount(input);
    if (amount != null) confidence += 0.3;

    // 2. 解析类型（收入/支出）
    if (_isIncome(input)) {
      type = TransactionType.income;
      confidence += 0.2;
    } else {
      confidence += 0.1;
    }

    // 3. 解析分类
    categoryId = extractCategory(input);
    if (categoryId != null) confidence += 0.2;

    // 4. 解析支付方式/账户
    accountId = extractAccount(input);
    if (accountId != null) confidence += 0.1;

    // 5. 解析时间
    time = extractTime(input);
    if (time != null) confidence += 0.1;

    // 6. 提取商户/备注
    merchant = _extractMerchant(input);
    if (merchant != null) confidence += 0.1;

    return ParseResult(
      amount: amount,
      categoryId: categoryId,
      accountId: accountId,
      time: time ?? DateTime.now(),
      type: type,
      merchant: merchant,
      note: input,
      confidence: confidence.clamp(0.0, 1.0),
    );
  }

  /// 提取金额
  double? extractAmount(String text) {
    for (final pattern in _amountPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final amountStr = match.group(1);
        if (amountStr != null) {
          final amount = double.tryParse(amountStr);
          if (amount != null && amount > 0) {
            return amount;
          }
        }
      }
    }
    return null;
  }

  /// 提取分类（优先使用用户偏好）
  String? extractCategory(String text) {
    final lowerText = text.toLowerCase();

    // 优先检查用户学习的偏好（按 hitCount 降序）
    if (_userPreferences.isNotEmpty) {
      final sorted = List<NlpPreference>.from(_userPreferences)
        ..sort((a, b) => b.hitCount.compareTo(a.hitCount));
      for (final pref in sorted) {
        if (lowerText.contains(pref.keyword.toLowerCase())) {
          return pref.categoryId;
        }
      }
    }

    // 回退到内置关键词
    for (final entry in _categoryKeywords.entries) {
      for (final keyword in entry.value) {
        if (lowerText.contains(keyword)) {
          return entry.key;
        }
      }
    }
    return null;
  }

  /// 提取账户
  String? extractAccount(String text) {
    for (final entry in _paymentKeywords.entries) {
      if (text.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  /// 提取时间
  DateTime? extractTime(String text) {
    for (final entry in _timeKeywords.entries) {
      if (text.contains(entry.key)) {
        return DateTime.now().add(Duration(days: entry.value));
      }
    }

    // 匹配"上周X"、"这周X"
    final weekDayPattern = RegExp(r'(上|这|本)?周([一二三四五六日天])');
    final weekMatch = weekDayPattern.firstMatch(text);
    if (weekMatch != null) {
      final weekPrefix = weekMatch.group(1);
      final dayStr = weekMatch.group(2);
      final dayMap = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '日': 7, '天': 7};
      final targetDay = dayMap[dayStr] ?? 1;
      final now = DateTime.now();
      final currentDay = now.weekday;
      int diff = targetDay - currentDay;
      if (weekPrefix == '上') diff -= 7;
      return now.add(Duration(days: diff));
    }

    // 匹配"X月X日"
    final datePattern = RegExp(r'(\d{1,2})月(\d{1,2})[日号]?');
    final dateMatch = datePattern.firstMatch(text);
    if (dateMatch != null) {
      final month = int.tryParse(dateMatch.group(1) ?? '');
      final day = int.tryParse(dateMatch.group(2) ?? '');
      if (month != null && day != null) {
        final now = DateTime.now();
        return DateTime(now.year, month, day);
      }
    }

    return null;
  }

  /// 判断是否为收入
  bool _isIncome(String text) {
    return _incomeKeywords.any((keyword) => text.contains(keyword));
  }

  /// 提取商户名称
  String? _extractMerchant(String text) {
    // 匹配"在XXX"、"XXX的"
    final patterns = [
      RegExp(r'在(.{2,10}?)(?:花|付|消费|吃|买)'),
      RegExp(r'(.{2,10}?)(?:支出|消费|花费)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        return match.group(1);
      }
    }
    return null;
  }

  /// 根据历史记录推荐分类
  List<String> recommendCategory(String description) {
    final results = <String>[];
    final lowerDesc = description.toLowerCase();

    for (final entry in _categoryKeywords.entries) {
      for (final keyword in entry.value) {
        if (lowerDesc.contains(keyword)) {
          results.add(entry.key);
          break;
        }
      }
    }

    return results;
  }

  /// 学习用户偏好（返回需要保存的关键词和分类）
  (String keyword, String category)? learnPreference(
      String originalInput, String correctedCategory) {
    // 提取关键词（简单实现：取第一个有意义的词）
    final words = originalInput.split(RegExp(r'[\s,，.。!！?？]+'));
    for (final word in words) {
      if (word.length >= 2 && !_isNumber(word)) {
        return (word, correctedCategory);
      }
    }
    return null;
  }

  bool _isNumber(String s) {
    return double.tryParse(s) != null;
  }
}

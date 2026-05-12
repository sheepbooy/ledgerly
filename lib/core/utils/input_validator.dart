class InputValidator {
  static const double maxAmount = 99999999.99;
  static const double minAmount = 0.01;

  static String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '请输入金额';
    }

    final amount = double.tryParse(value.trim());
    if (amount == null) return '请输入有效的数字';
    if (amount < minAmount) return '金额不能小于$minAmount';
    if (amount > maxAmount) return '金额不能超过$maxAmount';

    final parts = value.trim().split('.');
    if (parts.length == 2 && parts[1].length > 2) {
      return '最多保留两位小数';
    }

    return null;
  }

  static String? validateRequired(String? value, {String fieldName = '此字段'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName不能为空';
    }
    return null;
  }

  static String? validateMaxLength(String? value, int maxLength,
      {String fieldName = '内容'}) {
    if (value != null && value.length > maxLength) {
      return '$fieldName不能超过$maxLength个字符';
    }
    return null;
  }

  static String? validateDate(String? value) {
    if (value == null || value.trim().isEmpty) return '请选择日期';

    final date = DateTime.tryParse(value.trim());
    if (date == null) return '日期格式无效';

    if (date.isAfter(DateTime.now().add(const Duration(days: 1)))) {
      return '日期不能是未来';
    }

    if (date.isBefore(DateTime(2000))) {
      return '日期不能早于2000年';
    }

    return null;
  }

  static String? validateUuid(String? value) {
    if (value == null || value.trim().isEmpty) return 'ID不能为空';

    final uuidPattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false,
    );

    if (!uuidPattern.hasMatch(value.trim())) {
      return 'ID格式无效';
    }

    return null;
  }

  static String? validateCategoryName(String? value) {
    final required = validateRequired(value, fieldName: '分类名称');
    if (required != null) return required;

    final maxLen = validateMaxLength(value, 10, fieldName: '分类名称');
    if (maxLen != null) return maxLen;

    return null;
  }

  static String? validateAccountName(String? value) {
    final required = validateRequired(value, fieldName: '账户名称');
    if (required != null) return required;

    final maxLen = validateMaxLength(value, 20, fieldName: '账户名称');
    if (maxLen != null) return maxLen;

    return null;
  }

  static String? validateNote(String? value) {
    return validateMaxLength(value, 200, fieldName: '备注');
  }

  static String? validateMerchant(String? value) {
    return validateMaxLength(value, 50, fieldName: '商户名');
  }
}

import '../../../core_data/domain/models/budget.dart';
import '../../../core_data/domain/repositories/budget_repository.dart';

class BudgetTemplate {
  final String id;
  final String name;
  final double totalBudget;
  final Map<String, double> categoryBudgets;

  const BudgetTemplate({
    required this.id,
    required this.name,
    required this.totalBudget,
    required this.categoryBudgets,
  });
}

class BudgetTemplateService {
  final BudgetRepository _budgetRepo;
  final List<BudgetTemplate> _templates = [];

  BudgetTemplateService(this._budgetRepo);

  List<BudgetTemplate> get templates => List.unmodifiable(_templates);

  void addTemplate(BudgetTemplate template) {
    _templates.add(template);
  }

  void removeTemplate(String templateId) {
    _templates.removeWhere((t) => t.id == templateId);
  }

  BudgetTemplate? getTemplate(String templateId) {
    return _templates.where((t) => t.id == templateId).firstOrNull;
  }

  Future<void> applyTemplate(BudgetTemplate template, String month) async {
    final now = DateTime.now();

    // Create or update total budget
    final existing = await _budgetRepo.getByMonthAndCategory(month, null);
    if (existing != null) {
      await _budgetRepo.update(existing.copyWith(
        amount: template.totalBudget,
        updatedAt: now,
      ));
    } else {
      await _budgetRepo.create(Budget(
        id: '${month}_total',
        userId: 'local-user',
        month: month,
        categoryId: null,
        amount: template.totalBudget,
        createdAt: now,
        updatedAt: now,
      ));
    }

    // Create or update category budgets
    for (final entry in template.categoryBudgets.entries) {
      final catExisting =
          await _budgetRepo.getByMonthAndCategory(month, entry.key);
      if (catExisting != null) {
        await _budgetRepo.update(catExisting.copyWith(
          amount: entry.value,
          updatedAt: now,
        ));
      } else {
        await _budgetRepo.create(Budget(
          id: '${month}_${entry.key}',
          userId: 'local-user',
          month: month,
          categoryId: entry.key,
          amount: entry.value,
          createdAt: now,
          updatedAt: now,
        ));
      }
    }
  }

  BudgetTemplate createFromCurrentMonth(
    String templateName,
    String templateId,
    List<Budget> currentBudgets,
  ) {
    double totalBudget = 0;
    final categoryBudgets = <String, double>{};

    for (final budget in currentBudgets) {
      if (budget.categoryId == null) {
        totalBudget = budget.amount;
      } else {
        categoryBudgets[budget.categoryId!] = budget.amount;
      }
    }

    final template = BudgetTemplate(
      id: templateId,
      name: templateName,
      totalBudget: totalBudget,
      categoryBudgets: categoryBudgets,
    );

    _templates.add(template);
    return template;
  }
}

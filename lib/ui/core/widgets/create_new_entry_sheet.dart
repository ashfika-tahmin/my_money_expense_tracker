import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';

import '../../features/budgets/views/budgets_view.dart';
import '../../features/categories/views/categories_view.dart';
import '../theme/app_theme.dart';
import 'add_transaction_sheet.dart';
import 'app_snackbar.dart';

import 'package:expense_tracker/domain/models/category.dart';

class CreateNewEntrySheet extends StatelessWidget {
  const CreateNewEntrySheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Create New Entry'.tr(context),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.softSurfaceOf(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'New'.tr(context),
                    style: TextStyle(
                      color: AppTheme.accentOf(context),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close,
                    color: AppTheme.textSecondary(context),
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.softSurfaceOf(context),
                  ),
                ),
              ],
            ),
            Text(
              'What would you like to record?'.tr(context),
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),

            // Option 1: Add Expense
            _buildOptionCard(
              context,
              icon: Icons.arrow_upward,
              iconBg: const Color(0xFFFFEBEE),
              iconColor: AppTheme.expenseColor,
              title: 'Add Expense'.tr(context),
              badge: '-৳',
              badgeColor: const Color(0xFFFFEBEE),
              badgeTextColor: AppTheme.expenseColor,
              subtitle: 'Log daily spending & bills'.tr(context),
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const AddTransactionSheet(
                    initialType: TransactionType.expense,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // Option 2: Add Income
            _buildOptionCard(
              context,
              icon: Icons.arrow_downward,
              iconBg: const Color(0xFFE8F5E9),
              iconColor: AppTheme.incomeColor,
              title: 'Add Income'.tr(context),
              badge: '+৳',
              badgeColor: const Color(0xFFE8F5E9),
              badgeTextColor: AppTheme.incomeColor,
              subtitle: 'Record salary, sales, or returns'.tr(context),
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const AddTransactionSheet(
                    initialType: TransactionType.income,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // Option 3: Transfer / Other
            _buildOptionCard(
              context,
              icon: Icons.swap_horiz,
              iconBg: const Color(0xFFECEFF1),
              iconColor: AppTheme.otherColor,
              title: 'Transfer / Other'.tr(context),
              badge: '⇄',
              badgeColor: const Color(0xFFECEFF1),
              badgeTextColor: AppTheme.otherColor,
              subtitle: 'Between wallets or bank accounts'.tr(context),
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const AddTransactionSheet(
                    initialType: TransactionType.other,
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            Text(
              'SMART SHORTCUTS'.tr(context),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.textSecondary(context),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildShortcutCard(
                    context,
                    icon: Icons.local_offer_outlined,
                    iconColor: Colors.amber.shade700,
                    iconBg: AppTheme.softSurfaceOf(context),
                    title: 'New Category'.tr(context),
                    subtitle: 'Custom tags'.tr(context),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CategoriesView(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildShortcutCard(
                    context,
                    icon: Icons.savings_outlined,
                    iconColor: AppTheme.accentOf(context),
                    iconBg: AppTheme.softSurfaceOf(context),
                    title: 'Budget Goal'.tr(context),
                    subtitle: 'Target Nov'.tr(context),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BudgetsView()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Stack(
                    children: [
                      _buildShortcutCard(
                        context,
                        icon: Icons.camera_alt_outlined,
                        iconColor: Colors.purple,
                        iconBg: AppTheme.softSurfaceOf(context),
                        title: 'Scan Receipt'.tr(context),
                        subtitle: 'or bKash SMS'.tr(context),
                        onTap: () {
                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.pop(context);
                          showAppSnackBar(
                            context,
                            'AI OCR Receipt Scanning coming soon!'.tr(context),
                            tone: AppSnackBarTone.info,
                            icon: Icons.document_scanner_outlined,
                            messenger: messenger,
                          );
                        },
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'AI',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String badge,
    required Color badgeColor,
    required Color badgeTextColor,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderOf(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            color: badgeTextColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppTheme.textSecondary(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildShortcutCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.cardOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderOf(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

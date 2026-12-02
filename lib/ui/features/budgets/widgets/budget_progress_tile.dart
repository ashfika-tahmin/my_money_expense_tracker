import 'package:flutter/material.dart';
import 'package:expense_tracker/l10n/app_localizations.dart';
import '../../../../domain/models/budget.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import 'budget_gauge.dart';

/// A single budget row showing category, spending progress and status.
class BudgetProgressTile extends StatefulWidget {
  const BudgetProgressTile({
    super.key,
    required this.progress,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.embedded = false,
  });

  final BudgetCategoryProgress progress;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  /// Renders as a flat row for sitting inside a shared card (no own
  /// margin/border/shadow — the surrounding card provides them).
  final bool embedded;

  @override
  State<BudgetProgressTile> createState() => _BudgetProgressTileState();
}

class _BudgetProgressTileState extends State<BudgetProgressTile> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;
    final category = progress.category;
    final statusColor = budgetStatusColor(progress.status);

    final iconColor = category?.colorValue != null
        ? Color(category!.colorValue!)
        : AppTheme.accentOf(context);
    final icon = category?.iconCodePoint != null
        ? iconDataFromCodePoint(category!.iconCodePoint!)
        : Icons.savings_outlined;

    final widthFactor = progress.ratio.clamp(0.0, 1.0).toDouble();

    return Container(
      padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        // Flat inside a shared card — the card provides the background.
        color: widget.embedded ? Colors.transparent : AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: progress.isOver
              ? AppTheme.expenseColor.withValues(alpha: 0.35)
              : AppTheme.borderOf(context),
        ),
        boxShadow: widget.embedded
            ? const []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.035),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child:
        InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: widget.embedded
                ? const EdgeInsets.fromLTRB(16, 12, 8, 12)
                : const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Name + spent so far
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              category?.name ?? 'Unknown category'.tr(context),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '৳${formatAmount(progress.spent)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                      if (progress.budget.note != null &&
                          progress.budget.note!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          progress.budget.note!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                      const SizedBox(height: 9),

                      // ── Progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 8,
                          width: double.infinity,
                          color: Colors.grey.shade200,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: widthFactor),
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) {
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),

                      // ── Remaining + percent + status
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              progress.isOver
                                  ? '৳${formatAmount(progress.spent - progress.planned)} '
                                      '${'over limit'.tr(context)}'
                                  : '৳${formatAmount(progress.remaining)} '
                                      '${'left of'.tr(context)} '
                                      '৳${formatAmount(progress.planned)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: progress.isOver
                                    ? AppTheme.expenseColor
                                    : AppTheme.textSecondary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${progress.percentUsed}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          BudgetStatusChip(status: progress.status),
                        ],
                      ),

                      // ── Subcategories Expandable Section
                      if (progress.hasSubcategories) ...[
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () =>
                              setState(() => _isExpanded = !_isExpanded),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: _isExpanded
                                  ? AppTheme.softSurfaceOf(context)
                                  : AppTheme.cardOf(context),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: AppTheme.borderOf(context)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.account_tree_outlined,
                                  size: 14,
                                  color: iconColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${progress.subItems.length} '
                                  '${'Subcategories'.tr(context)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _isExpanded
                                      ? 'Hide breakdown'.tr(context)
                                      : 'View breakdown'.tr(context),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: iconColor,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                AnimatedRotation(
                                  turns: _isExpanded ? 0.5 : 0.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 16,
                                    color: iconColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_isExpanded) ...[
                          const SizedBox(height: 10),
                          _buildSubItemsList(context, progress.subItems, iconColor),
                        ],
                      ],
                    ],
                  ),
                ),

                // ── Overflow menu
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      widget.onEdit?.call();
                    } else {
                      widget.onDelete?.call();
                    }
                  },
                  padding: EdgeInsets.zero,
                  icon:
                      const Icon(Icons.more_vert, size: 20, color: Colors.grey),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 16),
                          const SizedBox(width: 8),
                          Text('Edit'.tr(context)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline,
                              size: 16, color: Colors.red),
                          const SizedBox(width: 8),
                          Text('Delete'.tr(context),
                              style: const TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubItemsList(BuildContext context,
      List<BudgetCategoryProgress> subItems, Color parentColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: AppTheme.softSurfaceOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderOf(context)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < subItems.length; i++) ...[
            if (i > 0)
              Divider(
                  height: 14, thickness: 0.8, color: AppTheme.dividerOf(context)),
            _buildSubItemRow(context, subItems[i], parentColor),
          ],
        ],
      ),
    );
  }

  Widget _buildSubItemRow(
      BuildContext context, BudgetCategoryProgress sub, Color parentColor) {
    final subCat = sub.category;
    final subColor =
        subCat?.colorValue != null ? Color(subCat!.colorValue!) : parentColor;
    final icon = subCat?.iconCodePoint != null
        ? iconDataFromCodePoint(subCat!.iconCodePoint!)
        : Icons.label_outline;
    final statusColor = budgetStatusColor(sub.status);
    final widthFactor = sub.ratio.clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: subColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon, color: subColor, size: 12),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                subCat?.name ?? 'Unknown'.tr(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              sub.planned > 0
                  ? '৳${formatAmount(sub.spent)} / ৳${formatAmount(sub.planned)}'
                  : '৳${formatAmount(sub.spent)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
        if (sub.planned > 0) ...[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Container(
              height: 5,
              width: double.infinity,
              color: Colors.grey.shade200,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: widthFactor,
                child: Container(
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                sub.isOver
                    ? '৳${formatAmount(sub.spent - sub.planned)} '
                        '${'over'.tr(context)}'
                    : '৳${formatAmount(sub.remaining)} ${'left'.tr(context)}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: sub.isOver
                      ? AppTheme.expenseColor
                      : AppTheme.textSecondary(context),
                ),
              ),
              Text(
                '${sub.percentUsed}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

import 'package:expense_tracker/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/category.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_utils.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/glass_add_button.dart';
import '../../../core/widgets/glass_bottom_bar.dart';
import '../../home/view_models/home_view_model.dart';

/// Screen for browsing and managing categories and sub-categories matching reference image.
class CategoriesView extends StatefulWidget {
  const CategoriesView({super.key});

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // ── Compact Curved Top Header Container matching reference image
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 8,
              20,
              14,
            ),
            decoration: const BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Categories'.tr(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                // Pill Tab Bar
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF135029),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    indicator: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    labelColor: AppTheme.primaryDark,
                    unselectedLabelColor: Colors.white,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    tabs: [
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: AppTheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text('Expense'.tr(context)),
                          ],
                        ),
                      ),
                      Tab(text: 'Income'.tr(context)),
                      Tab(text: 'Other'.tr(context)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── TabBarView for Categories list
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _CategoryList(
                  type: TransactionType.expense,
                  onAddSubCategory: (parentId) =>
                      _showAddSheet(context, parentId: parentId),
                ),
                _CategoryList(
                  type: TransactionType.income,
                  onAddSubCategory: (parentId) =>
                      _showAddSheet(context, parentId: parentId),
                ),
                _CategoryList(
                  type: TransactionType.other,
                  onAddSubCategory: (parentId) =>
                      _showAddSheet(context, parentId: parentId),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: const GlassAddButtonLocation(),
      floatingActionButton: GlassAddButton(
        label: 'New Category'.tr(context),
        onPressed: () => _showAddSheet(context),
      ),
    );
  }

  void _showAddSheet(BuildContext context, {String? parentId}) {
    final type = switch (_tabController.index) {
      0 => TransactionType.expense,
      1 => TransactionType.income,
      _ => TransactionType.other,
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          AddCategorySheet(defaultType: type, defaultParentId: parentId),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.type, required this.onAddSubCategory});

  final TransactionType type;
  final ValueChanged<String> onAddSubCategory;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: context.read<HomeViewModel>(),
      builder: (context, _) {
        final vm = context.read<HomeViewModel>();
        final topLevel = vm.categories
            .where((c) => c.type == type && !c.isSubCategory)
            .toList();

        if (topLevel.isEmpty) {
          return Center(
            child: Text(
              'No ${type.label} categories yet'.tr(context),
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: 13.5,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            GlassBottomBar.totalHeight(
                  MediaQuery.viewPaddingOf(context).bottom,
                ) +
                70,
          ),
          itemCount: topLevel.length,
          itemBuilder: (context, i) {
            final cat = topLevel[i];
            final subs = vm.categories
                .where((c) => c.parentId == cat.id)
                .toList();
            return _CategoryCard(
              category: cat,
              subCategories: subs,
              onDelete: () => vm.deleteCategory(cat.id),
              onAddSubCategory: () => onAddSubCategory(cat.id),
            );
          },
        );
      },
    );
  }
}

class _CategoryCard extends StatefulWidget {
  const _CategoryCard({
    required this.category,
    required this.subCategories,
    required this.onDelete,
    required this.onAddSubCategory,
  });

  final Category category;
  final List<Category> subCategories;
  final VoidCallback onDelete;
  final VoidCallback onAddSubCategory;

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final catColor = widget.category.colorValue != null
        ? Color(widget.category.colorValue!)
        : AppTheme.accentOf(context);
    final icon = widget.category.iconCodePoint != null
        ? iconDataFromCodePoint(widget.category.iconCodePoint!)
        : Icons.label;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderOf(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: catColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.softSurfaceOf(context),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Active'.tr(context),
                              style: TextStyle(
                                color: AppTheme.accentOf(context),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.subCategories.length} sub-categories'.tr(
                          context,
                        ),
                        style: TextStyle(
                          color: widget.subCategories.isNotEmpty
                              ? AppTheme.accentOf(context)
                              : AppTheme.textSecondary(context),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFE57373),
                    size: 20,
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text('Delete Category'.tr(context)),
                        content: Text(
                          'This will also delete all sub-categories. Continue?'
                              .tr(context),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text('Cancel'.tr(context)),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            child: Text('Delete'.tr(context)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) widget.onDelete();
                  },
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => setState(() => _isExpanded = !_isExpanded),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppTheme.softSurfaceOf(context),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: AppTheme.textSecondary(context),
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isExpanded) ...[
            if (widget.subCategories.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Text(
                  'No sub-categories'.tr(context),
                  style: TextStyle(
                    color: AppTheme.textSecondary(context),
                    fontSize: 12,
                  ),
                ),
              )
            else
              ...widget.subCategories.map(
                (sub) => Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.keyboard_return_rounded,
                          color: Color(0xFFE57373),
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          sub.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      // Three dots popup menu matching reference image
                      PopupMenuButton<String>(
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.softSurfaceOf(context),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.more_horiz,
                            size: 18,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 6,
                        color: AppTheme.cardOf(context),
                        onSelected: (value) async {
                          if (value == 'edit') {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => AddCategorySheet(
                                defaultType: widget.category.type,
                                defaultParentId: widget.category.id,
                                existing: sub,
                              ),
                            );
                          } else if (value == 'move') {
                            showAppSnackBar(
                              context,
                              'Move Category feature coming soon'.tr(context),
                              tone: AppSnackBarTone.info,
                              icon: Icons.swap_horiz_outlined,
                            );
                          } else if (value == 'delete') {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text('Delete Subcategory'.tr(context)),
                                content: Text(
                                  'Delete "${sub.name}"?'.tr(context),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: Text('Cancel'.tr(context)),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                    ),
                                    child: Text('Delete'.tr(context)),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              if (!context.mounted) return;
                              context.read<HomeViewModel>().deleteCategory(
                                sub.id,
                              );
                            }
                          }
                        },
                        itemBuilder: (ctx) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AppTheme.textPrimary(context),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Edit Subcategory'.tr(context),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'move',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.drive_file_move_outlined,
                                  size: 18,
                                  color: AppTheme.textPrimary(context),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Move Category'.tr(context),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.textPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuDivider(),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Color(0xFFE57373),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Delete Subcategory'.tr(context),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFFE57373),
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
              ),
            // Add sub-category button
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: OutlinedButton.icon(
                onPressed: widget.onAddSubCategory,
                icon: const Icon(Icons.add, size: 14),
                label: Text('Add Sub-Category'.tr(context)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: catColor,
                  side: BorderSide(color: catColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 14,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AddCategorySheet extends StatefulWidget {
  const AddCategorySheet({
    super.key,
    required this.defaultType,
    this.defaultParentId,
    this.existing,
  });

  final TransactionType defaultType;
  final String? defaultParentId;
  final Category? existing;

  @override
  State<AddCategorySheet> createState() => _AddCategorySheetState();
}

class _AddCategorySheetState extends State<AddCategorySheet> {
  final _nameController = TextEditingController();
  late TransactionType _type;
  String? _parentId;

  @override
  void initState() {
    super.initState();
    _type = widget.defaultType;
    _parentId = widget.defaultParentId;
    if (widget.existing != null) {
      _nameController.text = widget.existing!.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<HomeViewModel>();
    final parentOptions = vm.categories
        .where((c) => c.type == _type && !c.isSubCategory)
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardOf(context),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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

                // Header
                Row(
                  children: [
                    Text(
                      widget.existing != null
                          ? 'Edit Subcategory'.tr(context)
                          : _parentId != null
                          ? 'Add Sub-Category'.tr(context)
                          : 'Add Category'.tr(context),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close,
                        color: AppTheme.textSecondary(context),
                        size: 20,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.softSurfaceOf(context),
                        shape: const CircleBorder(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Type selector (only for top-level)
                if (_parentId == null && widget.existing == null) ...[
                  Text(
                    'CATEGORY TYPE'.tr(context),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary(context),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTheme.softSurfaceOf(context),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: TransactionType.values.map((t) {
                        final isSelected = _type == t;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _type = t;
                              _parentId = null;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                t.label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.textSecondary(context),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Parent category dropdown (for sub-categories)
                if (_parentId == null &&
                    parentOptions.isNotEmpty &&
                    widget.existing == null) ...[
                  Text(
                    'PARENT CATEGORY (OPTIONAL)'.tr(context),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary(context),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _parentId,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary(context),
                    ),
                    iconEnabledColor: AppTheme.accentOf(context),
                    iconSize: 22,
                    elevation: 6,
                    dropdownColor: AppTheme.cardOf(context),
                    borderRadius: BorderRadius.circular(16),
                    menuMaxHeight: 300,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.inputFillOf(context),
                      prefixIcon: Icon(
                        Icons.category_outlined,
                        color: AppTheme.accentOf(context),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: AppTheme.borderOf(context),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: AppTheme.borderOf(context),
                        ),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text('Top-level (no parent)'.tr(context)),
                      ),
                      ...parentOptions.map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ),
                    ],
                    onChanged: (v) => setState(() => _parentId = v),
                  ),
                  const SizedBox(height: 16),
                ],

                // Category Name field
                Text(
                  'CATEGORY NAME'.tr(context),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textSecondary(context),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. Groceries, Utilities, Rent'.tr(context),
                    hintStyle: TextStyle(
                      color: AppTheme.textSecondary(context),
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: AppTheme.inputFillOf(context),
                    prefixIcon: Icon(
                      Icons.label_outline,
                      color: AppTheme.accentOf(context),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppTheme.borderOf(context)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppTheme.borderOf(context)),
                    ),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 24),

                // Save button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = _nameController.text.trim();
                      if (name.isEmpty) return;
                      if (widget.existing != null) {
                        final updated = widget.existing!.copyWith(name: name);
                        vm.updateCategory(updated);
                      } else {
                        final cat = Category(
                          id: const Uuid().v4(),
                          name: name,
                          type: _type,
                          parentId: _parentId,
                        );
                        vm.addCategory(cat);
                      }
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      widget.existing != null
                          ? 'Save Changes'.tr(context)
                          : _parentId != null
                          ? 'Save Sub-Category'.tr(context)
                          : 'Save Category'.tr(context),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

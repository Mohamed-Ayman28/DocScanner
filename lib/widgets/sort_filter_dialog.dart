import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../models/sort_filter.dart';

/// PHASE FOUR - WEEK 2: SORT & FILTER DIALOG
/// ===========================================
/// UI widget for sort and filter options.
/// Allows users to customize document list display.
///
/// Features:
/// • Multiple sort criteria
/// • Format filtering (formatted vs plain)
/// • Ascending/descending toggle
/// • Apply/Cancel actions

/// Dialog for sorting and filtering documents
class SortFilterDialog extends StatefulWidget {
  final SortCriteria initialSortCriteria;
  final bool initialAscending;
  final bool initialShowFormatted;
  final bool initialShowPlainText;
  final Function(SortCriteria, bool, bool, bool) onApply;

  const SortFilterDialog({
    Key? key,
    required this.initialSortCriteria,
    required this.initialAscending,
    required this.initialShowFormatted,
    required this.initialShowPlainText,
    required this.onApply,
  }) : super(key: key);

  @override
  State<SortFilterDialog> createState() => _SortFilterDialogState();
}

class _SortFilterDialogState extends State<SortFilterDialog> {
  late SortCriteria _selectedCriteria;
  late bool _ascending;
  late bool _showFormatted;
  late bool _showPlainText;

  @override
  void initState() {
    super.initState();
    _selectedCriteria = widget.initialSortCriteria;
    _ascending = widget.initialAscending;
    _showFormatted = widget.initialShowFormatted;
    _showPlainText = widget.initialShowPlainText;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Sort & Filter',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppConstants.paddingLarge),

              // Sort Section
              _buildSectionTitle(context, 'Sort By'),
              const SizedBox(height: AppConstants.paddingMedium),
              _buildSortOption(
                criterion: SortCriteria.dateModified,
                label: 'Date Modified',
                icon: Icons.access_time,
              ),
              _buildSortOption(
                criterion: SortCriteria.dateCreated,
                label: 'Date Created',
                icon: Icons.calendar_today,
              ),
              _buildSortOption(
                criterion: SortCriteria.title,
                label: 'Title (A-Z)',
                icon: Icons.sort_by_alpha,
              ),
              _buildSortOption(
                criterion: SortCriteria.fileSize,
                label: 'Size',
                icon: Icons.storage,
              ),

              const SizedBox(height: AppConstants.paddingLarge),

              // Sort Order
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardColor,
                  borderRadius: BorderRadius.circular(
                    AppConstants.radiusMedium,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.paddingMedium),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _ascending ? 'Ascending' : 'Descending',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      Switch(
                        value: _ascending,
                        onChanged: (value) {
                          setState(() => _ascending = value);
                        },
                        activeColor: AppColors.primaryColor,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppConstants.paddingLarge),

              // Filter Section
              _buildSectionTitle(context, 'Filter By Type'),
              const SizedBox(height: AppConstants.paddingMedium),
              _buildFilterCheckbox(
                label: 'Formatted Text',
                value: _showFormatted,
                onChanged: (value) {
                  setState(() => _showFormatted = value ?? true);
                },
              ),
              _buildFilterCheckbox(
                label: 'Plain Text',
                value: _showPlainText,
                onChanged: (value) {
                  setState(() => _showPlainText = value ?? true);
                },
              ),

              const SizedBox(height: AppConstants.paddingXLarge),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppConstants.paddingMedium),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        widget.onApply(
                          _selectedCriteria,
                          _ascending,
                          _showFormatted,
                          _showPlainText,
                        );
                        Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build section title
  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.primaryColor,
          ),
    );
  }

  /// Build sort option radio tile
  Widget _buildSortOption({
    required SortCriteria criterion,
    required String label,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.paddingSmall),
      decoration: BoxDecoration(
        color: _selectedCriteria == criterion
            ? AppColors.primaryColor.withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        border: Border.all(
          color: _selectedCriteria == criterion
              ? AppColors.primaryColor
              : Colors.transparent,
        ),
      ),
      child: RadioListTile<SortCriteria>(
        value: criterion,
        groupValue: _selectedCriteria,
        onChanged: (value) {
          if (value != null) {
            setState(() => _selectedCriteria = value);
          }
        },
        title: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryColor),
            const SizedBox(width: AppConstants.paddingMedium),
            Text(label),
          ],
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMedium,
        ),
        activeColor: AppColors.primaryColor,
      ),
    );
  }

  /// Build filter checkbox
  Widget _buildFilterCheckbox({
    required String label,
    required bool value,
    required Function(bool?) onChanged,
  }) {
    return CheckboxListTile(
      title: Text(label),
      value: value,
      onChanged: onChanged,
      activeColor: AppColors.primaryColor,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
    );
  }
}

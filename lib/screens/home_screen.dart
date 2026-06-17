import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/custom_button.dart';
import '../widgets/sort_filter_dialog.dart';
import '../widgets/document_thumbnail_widget.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import '../models/document.dart';
import '../models/sort_filter.dart';
import '../viewmodels/document_viewmodel.dart';
import '../services/onboarding_service.dart';
import 'camera_screen.dart';
import 'document_details_screen.dart';
import 'onboarding_screen.dart';
import 'settings_screen.dart';

/// Home Screen - displays list of saved documents and options to create new scan
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isGridView = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  late DocumentViewModel _viewModel;
  late OnboardingService _onboardingService;

  // PHASE FOUR - WEEK 2 ENHANCEMENTS
  SortCriteria _currentSortCriteria = SortCriteria.dateModified;
  bool _sortAscending = false;
  bool _showFormatted = true;
  bool _showPlainText = true;

  @override
  void initState() {
    super.initState();
    _viewModel = DocumentViewModel();
    _onboardingService = OnboardingService.getInstance();
    _loadDocuments();
    _checkOnboarding();
  }

  /// PHASE FOUR - WEEK 2: Check if onboarding should be shown
  Future<void> _checkOnboarding() async {
    try {
      if (_onboardingService.shouldShowOnboarding()) {
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => OnboardingScreen(
                onCompleted: () {
                  Navigator.of(context).pop();
                },
              ),
            ),
          );
        }
      }
    } catch (e) {
      // Silently ignore onboarding errors
    }
  }

  Future<void> _loadDocuments() async {
    await _viewModel.loadDocuments();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppConstants.appTitle),
        elevation: 0,
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          // PHASE FOUR - WEEK 2: Sort & Filter button
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Sort & Filter',
            onPressed: _showSortFilterDialog,
          ),
          // View mode toggle
          IconButton(
            icon: Icon(_isGridView ? Icons.list : Icons.grid_3x3),
            tooltip: _isGridView ? 'Switch to List' : 'Switch to Grid',
            onPressed: () {
              setState(() => _isGridView = !_isGridView);
            },
          ),
          // Refresh
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadDocuments,
          ),
          // Settings
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar - Responsive padding
          Container(
            color: AppColors.cardColor,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Padding(
                  padding: ResponsiveHelper.getResponsivePadding(context),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search documents...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                                _viewModel.searchDocuments('');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMedium,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.paddingMedium,
                        vertical: AppConstants.paddingSmall,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                      _viewModel.searchDocuments(value);
                    },
                  ),
                ),
              ),
            ),
          ),
          // Document list/grid or empty state
          Expanded(
            child: _viewModel.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _viewModel.filteredDocuments.isEmpty
                    ? _buildEmptyState(context, _viewModel)
                    : _buildDocumentsList(context, _viewModel),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startNewScan,
        icon: const Icon(Icons.add),
        label: const Text('New Scan'),
        backgroundColor: AppColors.primaryColor,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, DocumentViewModel viewModel) {
    final iconSize = ResponsiveHelper.getResponsiveIconSize(context) * 3;

    return Center(
      child: Padding(
        padding: ResponsiveHelper.getResponsivePadding(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.document_scanner_outlined,
                size: iconSize,
                color: AppColors.primaryLight.withOpacity(0.3),
              ),
              const SizedBox(height: AppConstants.paddingLarge),
              Text(
                'No documents yet',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppConstants.paddingSmall),
              Text(
                'Tap the "New Scan" button to create your first document',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppConstants.paddingXLarge),
              CustomButton(
                label: 'Start Scanning',
                onPressed: _startNewScan,
                icon: Icons.camera_alt,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentsList(
    BuildContext context,
    DocumentViewModel viewModel,
  ) {
    final documents = viewModel.filteredDocuments;
    final columns = ResponsiveHelper.getGridColumns(context);
    final spacing = ResponsiveHelper.getSpacingMultiplier(context) * 8;

    if (_isGridView) {
      return GridView.builder(
        padding: EdgeInsets.all(spacing),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          childAspectRatio: 0.75,
        ),
        itemCount: documents.length,
        itemBuilder: (context, index) =>
            _buildDocumentCard(context, documents[index], viewModel),
      );
    } else {
      return ListView.builder(
        padding: EdgeInsets.all(spacing),
        itemCount: documents.length,
        itemBuilder: (context, index) => Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: _buildDocumentListItem(context, documents[index], viewModel),
        ),
      );
    }
  }

  Widget _buildDocumentCard(
    BuildContext context,
    Document document,
    DocumentViewModel viewModel,
  ) {
    return GestureDetector(
      onTap: () => _openDocument(context, document),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardColor,
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          border: Border.all(color: AppColors.borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PHASE FOUR - WEEK 2: Use cached thumbnail widget
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppConstants.radiusMedium),
                  topRight: Radius.circular(AppConstants.radiusMedium),
                ),
              ),
              child: document.imagePath != null &&
                      document.imagePath!.isNotEmpty
                  ? DocumentThumbnailWidget(
                      imagePath: document.imagePath!,
                      documentId: document.id,
                      width: double.infinity,
                      height: 120,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(AppConstants.radiusMedium),
                        topRight: Radius.circular(AppConstants.radiusMedium),
                      ),
                    )
                  : const Center(child: Icon(Icons.document_scanner_outlined)),
            ),
            // Document info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.paddingSmall),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: AppConstants.paddingXSmall),
                    Text(
                      DateFormat('MMM dd, yyyy').format(document.lastEditedAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    const Spacer(),
                    // Action buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          onTap: () => viewModel.toggleFavorite(document.id),
                          child: Icon(
                            document.isFavorite
                                ? Icons.favorite
                                : Icons.favorite_outline,
                            color: document.isFavorite
                                ? AppColors.errorColor
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                        ),
                        InkWell(
                          onTap: () =>
                              _showDeleteDialog(context, document, viewModel),
                          child: const Icon(
                            Icons.delete_outline,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentListItem(
    BuildContext context,
    Document document,
    DocumentViewModel viewModel,
  ) {
    return GestureDetector(
      onTap: () => _openDocument(context, document),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardColor,
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          border: Border.all(color: AppColors.borderColor),
        ),
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        child: Row(
          children: [
            // PHASE FOUR - WEEK 2: Use cached thumbnail in list view
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
              ),
              child:
                  document.imagePath != null && document.imagePath!.isNotEmpty
                      ? DocumentThumbnailWidget(
                          imagePath: document.imagePath!,
                          documentId: document.id,
                          width: 60,
                          height: 60,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusSmall,
                          ),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: AppColors.backgroundColor,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusSmall,
                            ),
                          ),
                          child: const Center(
                            child: Icon(Icons.document_scanner_outlined),
                          ),
                        ),
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            // Document info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: AppConstants.paddingXSmall),
                  Text(
                    DateFormat(
                      'MMM dd, yyyy hh:mm a',
                    ).format(document.lastEditedAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            // Actions
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') {
                  _showDeleteDialog(context, document, viewModel);
                } else if (value == 'favorite') {
                  viewModel.toggleFavorite(document.id);
                }
              },
              itemBuilder: (BuildContext context) => [
                PopupMenuItem(
                  value: 'favorite',
                  child: Row(
                    children: [
                      Icon(
                        document.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_outline,
                        color: document.isFavorite
                            ? AppColors.errorColor
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppConstants.paddingMedium),
                      Text(
                        document.isFavorite
                            ? 'Remove favorite'
                            : 'Add favorite',
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: const [
                      Icon(Icons.delete_outline, color: AppColors.errorColor),
                      SizedBox(width: AppConstants.paddingMedium),
                      Text('Delete'),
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

  void _startNewScan() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CameraScreen()),
    ).then((result) {
      if (result != null && mounted) {
        _loadDocuments();
      }
    });
  }

  void _openDocument(BuildContext context, Document document) {
    _viewModel.setCurrentDocument(document);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentDetailsScreen(document: document),
      ),
    ).then((_) {
      // Reload documents after returning from details screen
      _loadDocuments();
    });
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    Document document,
    DocumentViewModel viewModel,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text('Are you sure you want to delete "${document.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              viewModel.deleteDocument(document.id);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.errorColor),
            ),
          ),
        ],
      ),
    );
  }

  /// PHASE FOUR - WEEK 2: Show sort and filter dialog
  void _showSortFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => SortFilterDialog(
        initialSortCriteria: _currentSortCriteria,
        initialAscending: _sortAscending,
        initialShowFormatted: _showFormatted,
        initialShowPlainText: _showPlainText,
        onApply: (criteria, ascending, showFormatted, showPlainText) {
          _applySortFilter(criteria, ascending, showFormatted, showPlainText);
        },
      ),
    );
  }

  /// PHASE FOUR - WEEK 2: Apply sort & filter settings
  void _applySortFilter(
    SortCriteria criteria,
    bool ascending,
    bool showFormatted,
    bool showPlainText,
  ) {
    setState(() {
      _currentSortCriteria = criteria;
      _sortAscending = ascending;
      _showFormatted = showFormatted;
      _showPlainText = showPlainText;
    });

    // Apply combined search, sort, and filter
    _viewModel.applyFilterSortSearch(
      searchQuery: _searchQuery,
      sortCriteria: criteria,
      ascending: ascending,
      showFormatted: showFormatted,
      showPlainText: showPlainText,
    );
  }
}

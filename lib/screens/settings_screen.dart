import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/document_repository.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import '../core/utils/logger.dart';
import '../services/release_info.dart';

/// Settings and About Screen
/// Displays app information, statistics, and configuration options
/// Implemented in Week 6 - MVP completion
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late DocumentRepository _repository;
  Future<Map<String, dynamic>>? _statsFuture;

  static const String _themeKey = 'settings_theme';
  static const String _languageKey = 'settings_language';
  static const String _autoSaveKey = 'settings_autosave_interval';
  static const String _defaultExportKey = 'settings_default_export_format';

  String _theme = 'System';
  String _language = 'English';
  int _autoSaveInterval = 15;
  String _defaultExportFormat = 'PDF';

  @override
  void initState() {
    super.initState();
    _repository = DocumentRepository();
    _statsFuture = _loadStats();
    _loadPreferences();
  }

  Future<Map<String, dynamic>> _loadStats() async {
    try {
      final documentCount = await _repository.getDocumentCount();
      final recentDocs = await _repository.getRecentDocuments(limit: 5);

      return {
        'totalDocuments': documentCount,
        'recentCount': recentDocs.length,
        'success': true,
      };
    } catch (e) {
      logger.e('Error loading stats: $e');
      return {'totalDocuments': 0, 'recentCount': 0, 'success': false};
    }
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;

      setState(() {
        _theme = prefs.getString(_themeKey) ?? 'System';
        _language = prefs.getString(_languageKey) ?? 'English';
        _autoSaveInterval = prefs.getInt(_autoSaveKey) ?? 15;
        _defaultExportFormat = prefs.getString(_defaultExportKey) ?? 'PDF';
      });
    } catch (e) {
      logger.e('Error loading settings: $e');
    }
  }

  Future<void> _saveStringPreference(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  Future<void> _saveIntPreference(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  Future<void> _selectTheme() async {
    final selected = await _showSelectionDialog<String>(
      title: 'Select Theme',
      currentValue: _theme,
      options: const ['System', 'Light', 'Dark'],
    );

    if (selected == null) return;

    setState(() => _theme = selected);
    await _saveStringPreference(_themeKey, selected);
    _showInfo('Theme preference saved');
  }

  Future<void> _selectLanguage() async {
    final selected = await _showSelectionDialog<String>(
      title: 'Select Language',
      currentValue: _language,
      options: const ['English', 'Arabic'],
    );

    if (selected == null) return;

    setState(() => _language = selected);
    await _saveStringPreference(_languageKey, selected);
    _showInfo('Language preference saved');
  }

  Future<void> _selectAutoSaveInterval() async {
    final selected = await _showSelectionDialog<int>(
      title: 'Auto-save Interval (seconds)',
      currentValue: _autoSaveInterval,
      options: const [5, 10, 15, 30, 60],
    );

    if (selected == null) return;

    setState(() => _autoSaveInterval = selected);
    await _saveIntPreference(_autoSaveKey, selected);
    _showInfo('Auto-save interval saved');
  }

  Future<void> _selectDefaultExportFormat() async {
    final selected = await _showSelectionDialog<String>(
      title: 'Default Export Format',
      currentValue: _defaultExportFormat,
      options: const ['PDF', 'DOCX'],
    );

    if (selected == null) return;

    setState(() => _defaultExportFormat = selected);
    await _saveStringPreference(_defaultExportKey, selected);
    _showInfo('Default export format saved');
  }

  Future<void> _clearAllData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will permanently delete all saved documents and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete All',
              style: TextStyle(color: AppColors.errorColor),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _repository.deleteAllDocuments();
      if (!mounted) return;

      setState(() {
        _statsFuture = _loadStats();
      });
      _showInfo('All document data cleared');
    } catch (e) {
      logger.e('Failed to clear data: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to clear data'),
          backgroundColor: AppColors.errorColor,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<T?> _showSelectionDialog<T>({
    required String title,
    required T currentValue,
    required List<T> options,
  }) async {
    return showDialog<T>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 320,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: options.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final option = options[index];
              final isSelected = option == currentValue;

              return ListTile(
                title: Text(option.toString()),
                trailing: isSelected
                    ? const Icon(Icons.check, color: AppColors.primaryColor)
                    : null,
                onTap: () => Navigator.pop(context, option),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showInfo(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final outerPadding = ResponsiveHelper.getResponsivePadding(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), elevation: 0),
      body: SingleChildScrollView(
        padding: outerPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============ APP STATISTICS ============
                FutureBuilder<Map<String, dynamic>>(
                  future: _statsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Container(
                        margin: const EdgeInsets.all(AppConstants.paddingSmall),
                        padding:
                            const EdgeInsets.all(AppConstants.paddingLarge),
                        decoration: BoxDecoration(
                          color: AppColors.cardColor,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusLarge,
                          ),
                          border: Border.all(
                            color: AppColors.borderColor,
                            width: 1,
                          ),
                        ),
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (!snapshot.hasData ||
                        snapshot.data!['success'] == false) {
                      return Container(
                        margin: const EdgeInsets.all(AppConstants.paddingSmall),
                        padding:
                            const EdgeInsets.all(AppConstants.paddingLarge),
                        decoration: BoxDecoration(
                          color: AppColors.errorColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusLarge,
                          ),
                          border:
                              Border.all(color: AppColors.errorColor, width: 1),
                        ),
                        child: Text(
                          'Failed to load statistics',
                          style: TextStyle(color: AppColors.errorColor),
                        ),
                      );
                    }

                    final stats = snapshot.data!;
                    return Container(
                      margin: const EdgeInsets.all(AppConstants.paddingSmall),
                      padding: const EdgeInsets.all(AppConstants.paddingLarge),
                      decoration: BoxDecoration(
                        color: AppColors.cardColor,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusLarge,
                        ),
                        border:
                            Border.all(color: AppColors.borderColor, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Statistics',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppConstants.paddingLarge),
                          _buildStatRow(
                            'Total Documents',
                            '${stats['totalDocuments']}',
                            Icons.document_scanner,
                          ),
                          const SizedBox(height: AppConstants.paddingMedium),
                          _buildStatRow(
                            'Recent Documents',
                            '${stats['recentCount']}',
                            Icons.history,
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // ============ GENERAL SETTINGS ============
                buildSectionHeader(context, 'General'),
                _buildSettingItem('Theme', _theme, Icons.palette, _selectTheme),
                _buildSettingItem(
                  'Language',
                  _language,
                  Icons.language,
                  _selectLanguage,
                ),

                // ============ DOCUMENT SETTINGS ============
                buildSectionHeader(context, 'Documents'),
                _buildSettingItem(
                  'Auto-save Interval',
                  '$_autoSaveInterval seconds',
                  Icons.timer,
                  _selectAutoSaveInterval,
                ),
                _buildSettingItem(
                  'Default Export Format',
                  _defaultExportFormat,
                  Icons.picture_as_pdf,
                  _selectDefaultExportFormat,
                ),
                _buildSettingItem(
                  'Clear All Document Data',
                  'Delete all saved files and metadata',
                  Icons.delete_forever,
                  _clearAllData,
                ),

                // ============ ABOUT ============
                buildSectionHeader(context, 'About'),
                Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingSmall),
                  padding: const EdgeInsets.all(AppConstants.paddingLarge),
                  decoration: BoxDecoration(
                    color: AppColors.cardColor,
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusLarge),
                    border: Border.all(color: AppColors.borderColor, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAboutRow('App Name', AppConstants.appTitle),
                      const SizedBox(height: AppConstants.paddingMedium),
                      _buildAboutRow(
                          'Version', ReleaseInfo.getDisplayVersion()),
                      const SizedBox(height: AppConstants.paddingMedium),
                      _buildAboutRow('Build', ReleaseInfo.buildNumber),
                      const SizedBox(height: AppConstants.paddingMedium),
                      _buildAboutRow('Status', 'Release Candidate'),
                      const SizedBox(height: AppConstants.paddingLarge),
                      Container(
                        padding:
                            const EdgeInsets.all(AppConstants.paddingMedium),
                        decoration: BoxDecoration(
                          color: AppColors.infoLight.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMedium,
                          ),
                        ),
                        child: Text(
                          'DocScanner is a production-ready document scanning and OCR application with rich text editing, PDF/DOCX export, and offline-first storage.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),

                // ============ LEGAL & HELP ============
                buildSectionHeader(context, 'Help & Legal'),
                _buildSettingItem(
                  'Documentation',
                  'View docs',
                  Icons.help_outline,
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Documentation available on GitHub'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                _buildSettingItem(
                  'Privacy Policy',
                  'Read policy',
                  Icons.privacy_tip,
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Privacy policy coming in Phase Two'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                _buildSettingItem(
                  'Terms of Service',
                  'Read terms',
                  Icons.description,
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Terms of service coming in Phase Two'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),

                const SizedBox(height: AppConstants.paddingLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryColor, size: 24),
        const SizedBox(width: AppConstants.paddingMedium),
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildSettingItem(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingSmall,
        vertical: AppConstants.paddingSmall,
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryColor),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
          side: const BorderSide(color: AppColors.borderColor),
        ),
      ),
    );
  }

  Widget _buildAboutRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: AppConstants.fontSizeSmall,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: AppConstants.fontSizeSmall),
          ),
        ),
      ],
    );
  }

  static Widget buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingSmall,
        AppConstants.paddingLarge,
        AppConstants.paddingSmall,
        AppConstants.paddingSmall,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

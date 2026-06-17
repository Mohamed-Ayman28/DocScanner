import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/document.dart';

/// Production-ready Document Templates Service
/// Provides pre-built templates for common document types and custom template creation
class DocumentTemplatesService {
  static final DocumentTemplatesService _instance = DocumentTemplatesService._internal();
  final Logger _logger = Logger();
  
  final Map<String, DocumentTemplate> _builtInTemplates = {};
  final Map<String, DocumentTemplate> _customTemplates = {};
  bool _isInitialized = false;

  factory DocumentTemplatesService() {
    return _instance;
  }

  DocumentTemplatesService._internal();

  /// Initialize templates service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _loadBuiltInTemplates();
      await _loadCustomTemplates();
      _isInitialized = true;
      _logger.i('Document Templates Service initialized');
    } catch (e) {
      _logger.e('Error initializing templates service: $e');
    }
  }

  /// Get all available templates
  List<DocumentTemplate> getAllTemplates() {
    return [..._builtInTemplates.values, ..._customTemplates.values];
  }

  /// Get templates by category
  List<DocumentTemplate> getTemplatesByCategory(TemplateCategory category) {
    return getAllTemplates().where((template) => template.category == category).toList();
  }

  /// Get template by ID
  DocumentTemplate? getTemplate(String templateId) {
    return _builtInTemplates[templateId] ?? _customTemplates[templateId];
  }

  /// Apply template to document
  Document applyTemplate(Document document, String templateId, {Map<String, dynamic>? variables}) {
    final template = getTemplate(templateId);
    if (template == null) {
      throw TemplateException('Template not found: $templateId', 'TEMPLATE_NOT_FOUND');
    }

    return _applyTemplateToDocument(document, template, variables ?? {});
  }

  /// Create document from template
  Document createDocumentFromTemplate(String templateId, {
    Map<String, dynamic>? variables,
    String? customTitle,
  }) {
    final template = getTemplate(templateId);
    if (template == null) {
      throw TemplateException('Template not found: $templateId', 'TEMPLATE_NOT_FOUND');
    }

    final processedContent = _processTemplateContent(template.content, variables ?? {});
    final title = customTitle ?? _processTemplateContent(template.defaultTitle, variables ?? {});

    return Document(
      title: title,
      editedText: processedContent,
      extractedText: processedContent,
      isFormattedContent: template.hasFormatting,
    );
  }

  /// Save custom template
  Future<void> saveCustomTemplate(DocumentTemplate template) async {
    try {
      _customTemplates[template.id] = template;
      await _saveCustomTemplates();
      _logger.i('Custom template saved: ${template.id}');
    } catch (e) {
      _logger.e('Error saving custom template: $e');
      throw TemplateException('Failed to save template: ${e.toString()}', 'SAVE_ERROR');
    }
  }

  /// Create template from document
  Future<DocumentTemplate> createTemplateFromDocument(
    Document document, {
    required String templateName,
    required TemplateCategory category,
    String? description,
    List<String>? tags,
  }) async {
    try {
      final templateId = _generateTemplateId(templateName);
      final content = document.editedText ?? document.extractedText ?? '';
      
      // Extract variables from content (simple implementation)
      final variables = _extractVariablesFromContent(content);
      
      final template = DocumentTemplate(
        id: templateId,
        name: templateName,
        description: description ?? 'Custom template created from document',
        category: category,
        content: _createTemplateContentWithVariables(content, variables),
        defaultTitle: templateName,
        variables: variables,
        tags: tags ?? [],
        hasFormatting: document.isFormattedContent,
        isCustom: true,
        createdAt: DateTime.now(),
      );

      await saveCustomTemplate(template);
      return template;
    } catch (e) {
      _logger.e('Error creating template from document: $e');
      throw TemplateException('Failed to create template: ${e.toString()}', 'CREATION_ERROR');
    }
  }

  /// Delete custom template
  Future<void> deleteCustomTemplate(String templateId) async {
    try {
      if (_customTemplates.containsKey(templateId)) {
        _customTemplates.remove(templateId);
        await _saveCustomTemplates();
        _logger.i('Custom template deleted: $templateId');
      }
    } catch (e) {
      _logger.e('Error deleting custom template: $e');
      throw TemplateException('Failed to delete template: ${e.toString()}', 'DELETE_ERROR');
    }
  }

  /// Load built-in templates
  void _loadBuiltInTemplates() {
    // Business Letter Template
    _builtInTemplates['business_letter'] = DocumentTemplate(
      id: 'business_letter',
      name: 'Business Letter',
      description: 'Professional business correspondence template',
      category: TemplateCategory.business,
      content: '''{{sender_address}}

{{date}}

{{recipient_address}}

Dear {{recipient_name}},

{{letter_body}}

Sincerely,

{{sender_name}}
{{sender_title}}''',
      defaultTitle: 'Business Letter - {{date}}',
      variables: [
        TemplateVariable('sender_address', 'Sender Address', VariableType.multiline),
        TemplateVariable('date', 'Date', VariableType.date, defaultValue: '{{current_date}}'),
        TemplateVariable('recipient_address', 'Recipient Address', VariableType.multiline),
        TemplateVariable('recipient_name', 'Recipient Name', VariableType.text),
        TemplateVariable('letter_body', 'Letter Content', VariableType.multiline),
        TemplateVariable('sender_name', 'Your Name', VariableType.text),
        TemplateVariable('sender_title', 'Your Title', VariableType.text),
      ],
      tags: ['letter', 'business', 'formal'],
    );

    // Invoice Template
    _builtInTemplates['invoice'] = DocumentTemplate(
      id: 'invoice',
      name: 'Invoice',
      description: 'Standard invoice template for billing',
      category: TemplateCategory.business,
      content: '''INVOICE

Invoice #: {{invoice_number}}
Date: {{invoice_date}}
Due Date: {{due_date}}

Bill To:
{{client_address}}

---
DESCRIPTION                    QTY    RATE    AMOUNT
{{line_items}}
---

Subtotal:                              {{subtotal}}
Tax ({{tax_rate}}%):                   {{tax_amount}}
TOTAL:                                 {{total_amount}}

Payment Terms: {{payment_terms}}
Thank you for your business!''',
      defaultTitle: 'Invoice {{invoice_number}}',
      variables: [
        TemplateVariable('invoice_number', 'Invoice Number', VariableType.text),
        TemplateVariable('invoice_date', 'Invoice Date', VariableType.date),
        TemplateVariable('due_date', 'Due Date', VariableType.date),
        TemplateVariable('client_address', 'Client Address', VariableType.multiline),
        TemplateVariable('line_items', 'Line Items', VariableType.multiline),
        TemplateVariable('subtotal', 'Subtotal', VariableType.currency),
        TemplateVariable('tax_rate', 'Tax Rate', VariableType.number),
        TemplateVariable('tax_amount', 'Tax Amount', VariableType.currency),
        TemplateVariable('total_amount', 'Total Amount', VariableType.currency),
        TemplateVariable('payment_terms', 'Payment Terms', VariableType.text),
      ],
      tags: ['invoice', 'billing', 'business'],
    );

    // Report Template
    _builtInTemplates['report'] = DocumentTemplate(
      id: 'report',
      name: 'Report',
      description: 'Professional report template',
      category: TemplateCategory.academic,
      content: '''{{report_title}}

Prepared by: {{author_name}}
Date: {{report_date}}
Department: {{department}}

EXECUTIVE SUMMARY
{{executive_summary}}

1. INTRODUCTION
{{introduction}}

2. METHODOLOGY
{{methodology}}

3. FINDINGS
{{findings}}

4. RECOMMENDATIONS
{{recommendations}}

5. CONCLUSION
{{conclusion}}

---
Report prepared on {{report_date}}''',
      defaultTitle: '{{report_title}}',
      variables: [
        TemplateVariable('report_title', 'Report Title', VariableType.text),
        TemplateVariable('author_name', 'Author Name', VariableType.text),
        TemplateVariable('report_date', 'Report Date', VariableType.date),
        TemplateVariable('department', 'Department', VariableType.text),
        TemplateVariable('executive_summary', 'Executive Summary', VariableType.multiline),
        TemplateVariable('introduction', 'Introduction', VariableType.multiline),
        TemplateVariable('methodology', 'Methodology', VariableType.multiline),
        TemplateVariable('findings', 'Findings', VariableType.multiline),
        TemplateVariable('recommendations', 'Recommendations', VariableType.multiline),
        TemplateVariable('conclusion', 'Conclusion', VariableType.multiline),
      ],
      tags: ['report', 'academic', 'professional'],
    );

    // Meeting Minutes Template
    _builtInTemplates['meeting_minutes'] = DocumentTemplate(
      id: 'meeting_minutes',
      name: 'Meeting Minutes',
      description: 'Template for recording meeting minutes',
      category: TemplateCategory.business,
      content: '''MEETING MINUTES

Meeting: {{meeting_title}}
Date: {{meeting_date}}
Time: {{meeting_time}}
Location: {{location}}
Facilitator: {{facilitator}}

ATTENDEES
{{attendees}}

AGENDA ITEMS
{{agenda_items}}

DISCUSSION POINTS
{{discussion_points}}

ACTION ITEMS
{{action_items}}

NEXT MEETING
Date: {{next_meeting_date}}
Agenda: {{next_meeting_agenda}}

Minutes recorded by: {{recorder_name}}''',
      defaultTitle: 'Meeting Minutes - {{meeting_date}}',
      variables: [
        TemplateVariable('meeting_title', 'Meeting Title', VariableType.text),
        TemplateVariable('meeting_date', 'Meeting Date', VariableType.date),
        TemplateVariable('meeting_time', 'Meeting Time', VariableType.text),
        TemplateVariable('location', 'Location', VariableType.text),
        TemplateVariable('facilitator', 'Facilitator', VariableType.text),
        TemplateVariable('attendees', 'Attendees', VariableType.multiline),
        TemplateVariable('agenda_items', 'Agenda Items', VariableType.multiline),
        TemplateVariable('discussion_points', 'Discussion Points', VariableType.multiline),
        TemplateVariable('action_items', 'Action Items', VariableType.multiline),
        TemplateVariable('next_meeting_date', 'Next Meeting Date', VariableType.date),
        TemplateVariable('next_meeting_agenda', 'Next Meeting Agenda', VariableType.multiline),
        TemplateVariable('recorder_name', 'Recorder Name', VariableType.text),
      ],
      tags: ['meeting', 'minutes', 'business'],
    );

    _logger.i('Loaded ${_builtInTemplates.length} built-in templates');
  }

  /// Load custom templates from storage
  Future<void> _loadCustomTemplates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final customTemplatesJson = prefs.getString('custom_templates');
      
      if (customTemplatesJson != null) {
        final Map<String, dynamic> templatesData = jsonDecode(customTemplatesJson);
        
        for (final entry in templatesData.entries) {
          try {
            final template = DocumentTemplate.fromJson(entry.value);
            _customTemplates[entry.key] = template;
          } catch (e) {
            _logger.w('Failed to load custom template ${entry.key}: $e');
          }
        }
        
        _logger.i('Loaded ${_customTemplates.length} custom templates');
      }
    } catch (e) {
      _logger.e('Error loading custom templates: $e');
    }
  }

  /// Save custom templates to storage
  Future<void> _saveCustomTemplates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final templatesData = <String, Map<String, dynamic>>{};
      
      for (final entry in _customTemplates.entries) {
        templatesData[entry.key] = entry.value.toJson();
      }
      
      await prefs.setString('custom_templates', jsonEncode(templatesData));
    } catch (e) {
      _logger.e('Error saving custom templates: $e');
      throw e;
    }
  }

  /// Apply template to document
  Document _applyTemplateToDocument(Document document, DocumentTemplate template, Map<String, dynamic> variables) {
    final processedContent = _processTemplateContent(template.content, variables);
    final processedTitle = _processTemplateContent(template.defaultTitle, variables);
    
    return document.copyWith(
      title: processedTitle,
      editedText: processedContent,
      isFormattedContent: template.hasFormatting,
    );
  }

  /// Process template content with variables
  String _processTemplateContent(String content, Map<String, dynamic> variables) {
    String processed = content;
    
    // Add current date variable
    variables['current_date'] = DateTime.now().toString().substring(0, 10);
    
    // Replace all variables
    for (final entry in variables.entries) {
      final placeholder = '{{${entry.key}}}';
      processed = processed.replaceAll(placeholder, entry.value.toString());
    }
    
    return processed;
  }

  /// Extract variables from content (simple regex-based implementation)
  List<TemplateVariable> _extractVariablesFromContent(String content) {
    final variablePattern = RegExp(r'\{\{(\w+)\}\}');
    final matches = variablePattern.allMatches(content);
    final variables = <TemplateVariable>[];
    final seenVariables = <String>{};
    
    for (final match in matches) {
      final variableName = match.group(1);
      if (variableName != null && !seenVariables.contains(variableName)) {
        seenVariables.add(variableName);
        variables.add(TemplateVariable(
          variableName,
          _formatVariableName(variableName),
          VariableType.text,
        ));
      }
    }
    
    return variables;
  }

  /// Format variable name for display
  String _formatVariableName(String variableName) {
    return variableName
        .split('_')
        .map((word) => word.isEmpty ? word : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  /// Create template content with variables
  String _createTemplateContentWithVariables(String content, List<TemplateVariable> variables) {
    String templateContent = content;
    
    for (final variable in variables) {
      final placeholder = '{{${variable.key}}}';
      if (!templateContent.contains(placeholder)) {
        // This shouldn't happen with proper extraction, but just in case
        templateContent = templateContent.replaceAll(
          RegExp('\\b${RegExp.escape(variable.displayName)}\\b'),
          placeholder,
        );
      }
    }
    
    return templateContent;
  }

  /// Generate unique template ID
  String _generateTemplateId(String name) {
    final baseId = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    return '${baseId}_$timestamp';
  }
}

/// Document template model
class DocumentTemplate {
  final String id;
  final String name;
  final String description;
  final TemplateCategory category;
  final String content;
  final String defaultTitle;
  final List<TemplateVariable> variables;
  final List<String> tags;
  final bool hasFormatting;
  final bool isCustom;
  final DateTime createdAt;

  const DocumentTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.content,
    required this.defaultTitle,
    this.variables = const [],
    this.tags = const [],
    this.hasFormatting = false,
    this.isCustom = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? const DateTime.fromMillisecondsSinceEpoch(0);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category.index,
      'content': content,
      'defaultTitle': defaultTitle,
      'variables': variables.map((v) => v.toJson()).toList(),
      'tags': tags,
      'hasFormatting': hasFormatting,
      'isCustom': isCustom,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory DocumentTemplate.fromJson(Map<String, dynamic> json) {
    return DocumentTemplate(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      category: TemplateCategory.values[json['category']],
      content: json['content'],
      defaultTitle: json['defaultTitle'],
      variables: (json['variables'] as List? ?? [])
          .map((v) => TemplateVariable.fromJson(v))
          .toList(),
      tags: List<String>.from(json['tags'] ?? []),
      hasFormatting: json['hasFormatting'] ?? false,
      isCustom: json['isCustom'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

/// Template variable definition
class TemplateVariable {
  final String key;
  final String displayName;
  final VariableType type;
  final String? defaultValue;
  final bool isRequired;
  final String? description;

  const TemplateVariable(
    this.key,
    this.displayName,
    this.type, {
    this.defaultValue,
    this.isRequired = false,
    this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'displayName': displayName,
      'type': type.index,
      'defaultValue': defaultValue,
      'isRequired': isRequired,
      'description': description,
    };
  }

  factory TemplateVariable.fromJson(Map<String, dynamic> json) {
    return TemplateVariable(
      json['key'],
      json['displayName'],
      VariableType.values[json['type']],
      defaultValue: json['defaultValue'],
      isRequired: json['isRequired'] ?? false,
      description: json['description'],
    );
  }
}

/// Template categories
enum TemplateCategory {
  business,
  academic,
  legal,
  medical,
  personal,
  other,
}

/// Variable types
enum VariableType {
  text,
  multiline,
  number,
  currency,
  date,
  email,
  url,
}

/// Template exception
class TemplateException implements Exception {
  final String message;
  final String code;

  const TemplateException(this.message, this.code);

  @override
  String toString() => 'TemplateException: $message (Code: $code)';
}
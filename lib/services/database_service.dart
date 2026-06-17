import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import 'package:logger/logger.dart';
import '../models/document.dart';

/// Service for managing local database operations
/// Handles CRUD operations for documents using SQLite
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;
  final Logger _logger = Logger();

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  /// Get database instance (singleton pattern)
  Future<Database> get database async {
    _database ??= await _initializeDatabase();
    return _database!;
  }

  /// Initialize database
  Future<Database> _initializeDatabase() async {
    try {
      final dbPath = await getDatabasesPath();
      final fullPath = path.join(dbPath, 'docscanner.db');

      _logger.i('Opening database at: $fullPath');

      final db = await openDatabase(
        fullPath,
        version: 2,
        onCreate: _createDatabase,
        onUpgrade: _onUpgrade,
      );

      return db;
    } catch (e) {
      _logger.e('Error initializing database: $e');
      rethrow;
    }
  }

  /// Create database tables
  Future<void> _createDatabase(Database db, int version) async {
    try {
      await db.execute('''
        CREATE TABLE documents (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          imagePath TEXT,
          extractedText TEXT,
          editedText TEXT,
          createdAt TEXT NOT NULL,
          lastEditedAt TEXT NOT NULL,
          pdfPath TEXT,
          docxPath TEXT,
          isFavorite INTEGER DEFAULT 0,
          formattedDelta TEXT,
          formattedHtml TEXT,
          isFormattedContent INTEGER DEFAULT 0
        )
      ''');

      // Create indexes for better query performance
      await db.execute('''
        CREATE INDEX idx_documents_createdAt ON documents(createdAt)
      ''');

      await db.execute('''
        CREATE INDEX idx_documents_isFormattedContent ON documents(isFormattedContent)
      ''');

      _logger.i('Database tables created with Phase Two support (v2)');
    } catch (e) {
      _logger.e('Error creating database: $e');
      rethrow;
    }
  }

  /// Handle database migration from v1 to v2
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    try {
      if (oldVersion < 2) {
        _logger.i('Migrating database from v$oldVersion to v$newVersion');

        // Add Phase Two columns for rich text support
        await db.execute(
          'ALTER TABLE documents ADD COLUMN formattedDelta TEXT',
        );
        await db.execute('ALTER TABLE documents ADD COLUMN formattedHtml TEXT');
        await db.execute(
          'ALTER TABLE documents ADD COLUMN isFormattedContent INTEGER DEFAULT 0',
        );

        // Create indexes for new columns
        await db.execute('''
          CREATE INDEX idx_documents_isFormattedContent ON documents(isFormattedContent)
        ''');

        _logger.i('Database migration completed successfully');
      }
    } catch (e) {
      _logger.e('Error during database migration: $e');
      rethrow;
    }
  }

  /// Insert document
  Future<int> insertDocument(Document document) async {
    try {
      final db = await database;
      final result = await db.insert(
        'documents',
        document.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _logger.i('Document inserted: ${document.id}');
      return result;
    } catch (e) {
      _logger.e('Error inserting document: $e');
      rethrow;
    }
  }

  /// Alias for insertDocument (for repository compatibility)
  Future<void> createDocument(Document document) async {
    await insertDocument(document);
  }

  /// Get all documents
  Future<List<Document>> getAllDocuments() async {
    try {
      final db = await database;
      final maps = await db.query('documents', orderBy: 'lastEditedAt DESC');

      final documents = List<Document>.from(
        maps.map((map) => Document.fromJson(map)),
      );

      _logger.i('Retrieved ${documents.length} documents');
      return documents;
    } catch (e) {
      _logger.e('Error getting documents: $e');
      rethrow;
    }
  }

  /// Get document by ID
  Future<Document?> getDocumentById(String id) async {
    try {
      final db = await database;
      final maps = await db.query(
        'documents',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (maps.isEmpty) return null;

      return Document.fromJson(maps.first);
    } catch (e) {
      _logger.e('Error getting document by ID: $e');
      rethrow;
    }
  }

  /// Update document
  Future<int> updateDocument(Document document) async {
    try {
      final db = await database;
      final result = await db.update(
        'documents',
        document.toJson(),
        where: 'id = ?',
        whereArgs: [document.id],
      );
      _logger.i('Document updated: ${document.id}');
      return result;
    } catch (e) {
      _logger.e('Error updating document: $e');
      rethrow;
    }
  }

  /// Delete document
  Future<int> deleteDocument(String id) async {
    try {
      final db = await database;
      final result = await db.delete(
        'documents',
        where: 'id = ?',
        whereArgs: [id],
      );
      _logger.i('Document deleted: $id');
      return result;
    } catch (e) {
      _logger.e('Error deleting document: $e');
      rethrow;
    }
  }

  /// Search documents by title
  Future<List<Document>> searchDocuments(String query) async {
    try {
      final db = await database;
      final maps = await db.query(
        'documents',
        where: 'title LIKE ?',
        whereArgs: ['%$query%'],
        orderBy: 'lastEditedAt DESC',
      );

      final documents = List<Document>.from(
        maps.map((map) => Document.fromJson(map)),
      );

      _logger.i('Search returned ${documents.length} results');
      return documents;
    } catch (e) {
      _logger.e('Error searching documents: $e');
      rethrow;
    }
  }

  /// Get favorite documents
  Future<List<Document>> getFavoriteDocuments() async {
    try {
      final db = await database;
      final maps = await db.query(
        'documents',
        where: 'isFavorite = ?',
        whereArgs: [1],
        orderBy: 'lastEditedAt DESC',
      );

      final documents = List<Document>.from(
        maps.map((map) => Document.fromJson(map)),
      );

      return documents;
    } catch (e) {
      _logger.e('Error getting favorites: $e');
      rethrow;
    }
  }

  /// Get total number of documents
  Future<int> getDocumentCount() async {
    try {
      final db = await database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM documents',
      );
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      _logger.e('Error getting document count: $e');
      rethrow;
    }
  }

  /// Delete all documents (DANGER!)
  Future<void> deleteAllDocuments() async {
    try {
      final db = await database;
      await db.delete('documents');
      _logger.w('All documents deleted');
    } catch (e) {
      _logger.e('Error deleting all documents: $e');
      rethrow;
    }
  }

  /// Get formatted documents (Phase Two)
  Future<List<Document>> getFormattedDocuments() async {
    try {
      final db = await database;
      final maps = await db.query(
        'documents',
        where: 'isFormattedContent = ?',
        whereArgs: [1],
        orderBy: 'lastEditedAt DESC',
      );

      final documents = List<Document>.from(
        maps.map((map) => Document.fromJson(map)),
      );

      _logger.i('Retrieved ${documents.length} formatted documents');
      return documents;
    } catch (e) {
      _logger.e('Error getting formatted documents: $e');
      rethrow;
    }
  }

  /// Get plain text documents (Phase Two)
  Future<List<Document>> getPlainTextDocuments() async {
    try {
      final db = await database;
      final maps = await db.query(
        'documents',
        where: 'isFormattedContent = ?',
        whereArgs: [0],
        orderBy: 'lastEditedAt DESC',
      );

      final documents = List<Document>.from(
        maps.map((map) => Document.fromJson(map)),
      );

      _logger.i('Retrieved ${documents.length} plain text documents');
      return documents;
    } catch (e) {
      _logger.e('Error getting plain text documents: $e');
      rethrow;
    }
  }

  /// Close database
  Future<void> closeDatabase() async {
    try {
      if (_database != null) {
        await _database!.close();
        _database = null;
        _logger.i('Database closed');
      }
    } catch (e) {
      _logger.e('Error closing database: $e');
      rethrow;
    }
  }
}

import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/article.dart';
import '../models/chunk.dart';
import '../models/highlight.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'book_tok.db');

    return await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE articles(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            url TEXT,
            imageUrl TEXT,
            currentChunkIndex INTEGER,
            isFinished INTEGER,
            isArchived INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE chunks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            articleId INTEGER,
            idx INTEGER,
            content TEXT,
            imageUrl TEXT,
            FOREIGN KEY (articleId) REFERENCES articles (id) ON DELETE CASCADE
          )
        ''');
        await _createHighlightsTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createHighlightsTable(db);
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE articles ADD COLUMN isArchived INTEGER DEFAULT 0');
        }
      },
    );
  }

  Future<void> _createHighlightsTable(Database db) async {
    await db.execute('''
      CREATE TABLE highlights(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        articleId INTEGER,
        chunkIdx INTEGER,
        text TEXT,
        note TEXT,
        color INTEGER,
        createdAt TEXT,
        FOREIGN KEY (articleId) REFERENCES articles (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<int> insertArticle(Article article, List<String> chunks) async {
    final db = await database;
    int articleId = await db.insert('articles', article.toMap());

    for (int i = 0; i < chunks.length; i++) {
      final chunk = Chunk(
        articleId: articleId,
        idx: i,
        content: chunks[i],
      );
      await db.insert('chunks', chunk.toMap());
    }
    return articleId;
  }

  Future<List<Article>> getArticles() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('articles');
    return List.generate(maps.length, (i) => Article.fromMap(maps[i]));
  }

  Future<List<Chunk>> getChunks(int articleId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'chunks',
      where: 'articleId = ?',
      whereArgs: [articleId],
      orderBy: 'idx ASC',
    );
    return List.generate(maps.length, (i) => Chunk.fromMap(maps[i]));
  }

  Future<void> updateArticleProgress(int articleId, int chunkIndex, bool isFinished) async {
    final db = await database;
    await db.update(
      'articles',
      {
        'currentChunkIndex': chunkIndex,
        'isFinished': isFinished ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [articleId],
    );
  }

  Future<void> archiveArticle(int articleId, bool isArchived) async {
    final db = await database;
    await db.update(
      'articles',
      {'isArchived': isArchived ? 1 : 0},
      where: 'id = ?',
      whereArgs: [articleId],
    );
  }

  Future<void> deleteArticle(int articleId) async {
    final db = await database;
    await db.delete(
      'articles',
      where: 'id = ?',
      whereArgs: [articleId],
    );
    // Chunks and Highlights will be deleted automatically due to ON DELETE CASCADE
  }

  // Highlights Methods
  Future<int> insertHighlight(Highlight highlight) async {
    final db = await database;
    return await db.insert('highlights', highlight.toMap());
  }

  Future<List<Highlight>> getHighlights(int articleId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'highlights',
      where: 'articleId = ?',
      whereArgs: [articleId],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Highlight.fromMap(maps[i]));
  }

  Future<void> deleteHighlight(int highlightId) async {
    final db = await database;
    await db.delete(
      'highlights',
      where: 'id = ?',
      whereArgs: [highlightId],
    );
  }
}

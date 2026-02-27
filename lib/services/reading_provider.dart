import 'package:flutter/material.dart';
import '../models/article.dart';
import '../models/chunk.dart';
import '../models/highlight.dart';
import 'database_service.dart';
import 'ingestion_service.dart';

class ReadingProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final IngestionService _ingestionService = IngestionService();
  final PageController _verticalController = PageController();

  List<Article> _articles = [];
  List<Article> _archivedArticles = [];
  final Map<int, List<Chunk>> _articleChunks = {};
  final Map<int, List<Highlight>> _articleHighlights = {};
  
  int _currentArticleIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;

  List<Article> get articles => _articles;
  List<Article> get archivedArticles => _archivedArticles;
  Article? get currentArticle => _articles.isNotEmpty && _currentArticleIndex < _articles.length ? _articles[_currentArticleIndex] : null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  PageController get verticalController => _verticalController;

  List<Chunk> getChunksForArticle(int? articleId) {
    if (articleId == null) return [];
    return _articleChunks[articleId] ?? [];
  }

  List<Highlight> getHighlightsForArticle(int? articleId) {
    if (articleId == null) return [];
    return _articleHighlights[articleId] ?? [];
  }

  Future<void> loadArticles() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      final allArticles = await _dbService.getArticles();
      _articles = allArticles.where((a) => !a.isArchived).toList();
      _archivedArticles = allArticles.where((a) => a.isArchived).toList();
      
      _articleChunks.clear();
      _articleHighlights.clear();
      for (var article in allArticles) {
        if (article.id != null) {
          _articleChunks[article.id!] = await _dbService.getChunks(article.id!);
          _articleHighlights[article.id!] = await _dbService.getHighlights(article.id!);
        }
      }
    } catch (e) {
      _errorMessage = "Failed to load articles from storage: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addArticle(String url) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      debugPrint("Starting ingestion for $url");
      final result = await _ingestionService.parseLink(url);
      final article = result['article'] as Article;
      final chunks = result['chunks'] as List<String>;

      debugPrint("Article parsed: ${article.title}. Chunk count: ${chunks.length}");

      final articleId = await _dbService.insertArticle(article, chunks);
      debugPrint("Article saved with ID $articleId");
      
      await loadArticles();
      
      // Navigate to the newly added article
      final index = _articles.indexWhere((a) => a.id == articleId);
      if (index != -1) {
        animateToArticle(index);
      }
    } catch (e) {
      _errorMessage = "Failed to add article: $e";
      debugPrint("Error adding article: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void onArticleChanged(int index) {
    _currentArticleIndex = index;
    notifyListeners();
  }

  void animateToArticle(int index) {
    _currentArticleIndex = index;
    if (_verticalController.hasClients) {
      _verticalController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
    notifyListeners();
  }

  Future<void> jumpToArticleAndChunk(int articleId, int chunkIndex) async {
    final index = _articles.indexWhere((a) => a.id == articleId);
    if (index == -1) return;

    // Update the progress in DB and local state first
    await onChunkChanged(articleId, chunkIndex);
    
    // Then navigate
    animateToArticle(index);
  }

  Future<void> onChunkChanged(int articleId, int chunkIndex) async {
    final articleIdx = _articles.indexWhere((a) => a.id == articleId);
    if (articleIdx == -1) return;
    
    final article = _articles[articleIdx];
    final chunks = _articleChunks[articleId] ?? [];
    final isFinished = chunkIndex == chunks.length - 1;
    
    await _dbService.updateArticleProgress(articleId, chunkIndex, isFinished);
    
    // Update local state without full reload
    _articles[articleIdx] = Article(
      id: article.id,
      title: article.title,
      url: article.url,
      imageUrl: article.imageUrl,
      currentChunkIndex: chunkIndex,
      isFinished: isFinished,
      isArchived: article.isArchived,
    );
    notifyListeners();
  }

  Future<void> archiveArticle(int articleId, bool isArchived) async {
    await _dbService.archiveArticle(articleId, isArchived);
    await loadArticles();
  }

  Future<void> deleteArticle(int articleId) async {
    await _dbService.deleteArticle(articleId);
    _articleChunks.remove(articleId);
    _articleHighlights.remove(articleId);
    if (_currentArticleIndex >= _articles.length - 1 && _currentArticleIndex > 0) {
      _currentArticleIndex--;
    }
    await loadArticles();
  }

  // Highlights management
  Future<void> addHighlight(Highlight highlight) async {
    await _dbService.insertHighlight(highlight);
    if (_articleHighlights.containsKey(highlight.articleId)) {
      _articleHighlights[highlight.articleId] = await _dbService.getHighlights(highlight.articleId);
    } else {
      _articleHighlights[highlight.articleId] = [highlight];
    }
    notifyListeners();
  }

  Future<void> deleteHighlight(int articleId, int highlightId) async {
    await _dbService.deleteHighlight(highlightId);
    _articleHighlights[articleId] = await _dbService.getHighlights(articleId);
    notifyListeners();
  }

  @override
  void dispose() {
    _verticalController.dispose();
    super.dispose();
  }
}

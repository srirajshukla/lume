import 'package:flutter/material.dart';
import '../models/article.dart';
import '../models/chunk.dart';
import 'database_service.dart';
import 'ingestion_service.dart';

class ReadingProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final IngestionService _ingestionService = IngestionService();
  final PageController _verticalController = PageController();

  List<Article> _articles = [];
  final Map<int, List<Chunk>> _articleChunks = {};
  
  int _currentArticleIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;

  List<Article> get articles => _articles;
  Article? get currentArticle => _articles.isNotEmpty && _currentArticleIndex < _articles.length ? _articles[_currentArticleIndex] : null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  PageController get verticalController => _verticalController;

  List<Chunk> getChunksForArticle(int? articleId) {
    if (articleId == null) return [];
    return _articleChunks[articleId] ?? [];
  }

  Future<void> loadArticles() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      _articles = await _dbService.getArticles();
      _articleChunks.clear();
      for (var article in _articles) {
        if (article.id != null) {
          _articleChunks[article.id!] = await _dbService.getChunks(article.id!);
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
    );
    notifyListeners();
  }

  Future<void> deleteArticle(int articleId) async {
    await _dbService.deleteArticle(articleId);
    _articleChunks.remove(articleId);
    if (_currentArticleIndex >= _articles.length - 1 && _currentArticleIndex > 0) {
      _currentArticleIndex--;
    }
    await loadArticles();
  }

  @override
  void dispose() {
    _verticalController.dispose();
    super.dispose();
  }
}

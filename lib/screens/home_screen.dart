import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/reading_provider.dart';
import '../services/theme_provider.dart';
import '../models/article.dart';
import '../models/chunk.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ReadingProvider>(context, listen: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text("Book-Tok"),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: "Settings",
            onPressed: () => _showSettings(context),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: "Add Article",
            onPressed: () => _showAddLinkDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.library_books),
            tooltip: "Library",
            onPressed: () => _showLibrary(context),
          ),
        ],
      ),
      body: Consumer<ReadingProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.articles.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.errorMessage != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(provider.errorMessage!)),
              );
            });
          }

          if (provider.articles.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  "No articles yet.\nTap the + button in the top bar to add a link!",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ),
            );
          }

          return PageView.builder(
            controller: provider.verticalController,
            scrollDirection: Axis.vertical,
            itemCount: provider.articles.length,
            onPageChanged: provider.onArticleChanged,
            itemBuilder: (context, articleIndex) {
              final article = provider.articles[articleIndex];
              return ArticleView(
                key: ValueKey("article_${article.id}"),
                article: article,
              );
            },
          );
        },
      ),
    );
  }

  void _showLibrary(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => const LibrarySheet(),
    );
  }

  void _showSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const SettingsSheet(),
    );
  }

  void _showAddLinkDialog(BuildContext context) {
    final TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Article Link"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: "https://example.com/article",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              final url = controller.text.trim();
              if (url.isNotEmpty) {
                Provider.of<ReadingProvider>(context, listen: false).addArticle(url);
                Navigator.pop(context);
              }
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }
}

class LibrarySheet extends StatelessWidget {
  const LibrarySheet({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ReadingProvider>(context);
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Your Library", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: provider.articles.length,
              itemBuilder: (context, index) {
                final article = provider.articles[index];
                final chunks = provider.getChunksForArticle(article.id);
                final progress = chunks.isEmpty 
                    ? 0.0 
                    : (article.currentChunkIndex + 1) / chunks.length;
                
                return ListTile(
                  leading: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 2,
                        backgroundColor: Colors.grey.shade200,
                      ),
                      Text(
                        "${(progress * 100).toInt()}%",
                        style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  title: Text(article.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(article.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _confirmDelete(context, provider, article),
                  ),
                  onTap: () {
                    provider.animateToArticle(index);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, ReadingProvider provider, Article article) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Article?"),
        content: Text("Are you sure you want to remove '${article.title}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              if (article.id != null) {
                provider.deleteArticle(article.id!);
              }
              Navigator.pop(context);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class ArticleView extends StatefulWidget {
  final Article article;

  const ArticleView({super.key, required this.article});

  @override
  State<ArticleView> createState() => _ArticleViewState();
}

class _ArticleViewState extends State<ArticleView> {
  late PageController _horizontalController;

  @override
  void initState() {
    super.initState();
    _horizontalController = PageController(initialPage: widget.article.currentChunkIndex);
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReadingProvider>(
      builder: (context, provider, child) {
        final chunks = provider.getChunksForArticle(widget.article.id);

        if (chunks.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return PageView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: chunks.length,
          controller: _horizontalController,
          onPageChanged: (chunkIndex) {
            if (widget.article.id != null) {
              provider.onChunkChanged(widget.article.id!, chunkIndex);
            }
          },
          itemBuilder: (context, chunkIndex) {
            final chunk = chunks[chunkIndex];
            return ChunkCard(
              chunk: chunk, 
              title: widget.article.title,
              totalChunks: chunks.length,
            );
          },
        );
      },
    );
  }
}

class ChunkCard extends StatelessWidget {
  final Chunk chunk;
  final String title;
  final int totalChunks;

  const ChunkCard({
    super.key, 
    required this.chunk, 
    required this.title,
    required this.totalChunks,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalChunks > 0 ? (chunk.idx + 1) / totalChunks : 0.0;
    
    return Consumer<ThemeProvider>(
      builder: (context, theme, child) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
          color: theme.isDarkMode ? Colors.black87 : Colors.white,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                    color: theme.isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: HtmlWidget(
                      chunk.content,
                      textStyle: _getSafeGoogleFont(
                        theme.fontFamily,
                        fontSize: theme.fontSize,
                        height: theme.lineHeight,
                        letterSpacing: theme.letterSpacing,
                        color: theme.isDarkMode ? Colors.grey.shade200 : Colors.black87,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Swipe for more",
                      style: TextStyle(
                        fontSize: 12, 
                        color: theme.isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400, 
                        fontStyle: FontStyle.italic
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.isDarkMode ? Colors.grey.shade900 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        "PAGE ${chunk.idx + 1} / $totalChunks",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: theme.isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: theme.isDarkMode ? Colors.grey.shade800 : Colors.grey.shade200,
                    color: Colors.deepPurple.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, theme, child) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Settings", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: theme.resetToDefault,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text("Reset"),
                    style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                  ),
                ],
              ),
              const Divider(),
              SwitchListTile(
                title: const Text("Dark Mode"),
                value: theme.isDarkMode,
                onChanged: theme.toggleDarkMode,
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text("Reader Font", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 45,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: theme.availableFonts.length,
                  itemBuilder: (context, index) {
                    final font = theme.availableFonts[index];
                    final isSelected = theme.fontFamily == font;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(font, style: _getSafeGoogleFont(font, fontSize: 13)),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) theme.setFontFamily(font);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              _buildSlider(
                context, 
                "Font Size: ${theme.fontSize.toInt()}", 
                theme.fontSize, 12, 32, 
                theme.setFontSize
              ),
              _buildSlider(
                context, 
                "Line Spacing: ${theme.lineHeight.toStringAsFixed(1)}", 
                theme.lineHeight, 1.0, 3.0, 
                theme.setLineHeight
              ),
              _buildSlider(
                context, 
                "Letter Spacing: ${theme.letterSpacing.toStringAsFixed(1)}", 
                theme.letterSpacing, -1.0, 3.0, 
                theme.setLetterSpacing
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSlider(BuildContext context, String label, double value, double min, double max, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

TextStyle _getSafeGoogleFont(String fontFamily, {
  double? fontSize,
  double? height,
  double? letterSpacing,
  Color? color,
}) {
  try {
    return GoogleFonts.getFont(
      fontFamily,
      fontSize: fontSize,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  } catch (e) {
    return TextStyle(
      fontFamily: 'serif',
      fontSize: fontSize,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }
}

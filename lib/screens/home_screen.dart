import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/reading_provider.dart';
import '../services/theme_provider.dart';
import '../models/article.dart';
import '../models/chunk.dart';
import '../models/highlight.dart';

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
            icon: const Icon(Icons.sticky_note_2),
            tooltip: "Notes & Highlights",
            onPressed: () => _showHighlights(context),
          ),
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

  void _showHighlights(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const HighlightsSheet(),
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
    return DefaultTabController(
      length: 2,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Text("Your Library", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            const TabBar(
              tabs: [
                Tab(text: "Active"),
                Tab(text: "Archived"),
              ],
              labelColor: Colors.deepPurple,
              indicatorColor: Colors.deepPurple,
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildArticleList(context, provider, provider.articles, false),
                  _buildArticleList(context, provider, provider.archivedArticles, true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleList(BuildContext context, ReadingProvider provider, List<Article> articles, bool isArchive) {
    if (articles.isEmpty) {
      return Center(
        child: Text(
          isArchive ? "No archived articles." : "No active articles.",
          style: const TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      itemCount: articles.length,
      itemBuilder: (context, index) {
        final article = articles[index];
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
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(isArchive ? Icons.unarchive : Icons.archive_outlined),
                tooltip: isArchive ? "Unarchive" : "Archive",
                onPressed: () {
                  if (article.id != null) {
                    provider.archiveArticle(article.id!, !isArchive);
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () => _confirmDelete(context, provider, article),
              ),
            ],
          ),
          onTap: isArchive ? null : () {
            provider.animateToArticle(index);
            Navigator.pop(context);
          },
        );
      },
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

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (details) {
            if (!_horizontalController.hasClients) return;
            
            final width = MediaQuery.of(context).size.width;
            final x = details.globalPosition.dx;
            
            // Left 25% to go back
            if (x < width * 0.25) {
              _horizontalController.previousPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            } 
            // Right 25% to go forward
            else if (x > width * 0.75) {
              _horizontalController.nextPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          },
          child: PageView.builder(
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
              final highlights = provider.getHighlightsForArticle(widget.article.id)
                  .where((h) => h.chunkIdx == chunkIndex).toList();
              
              return ChunkCard(
                chunk: chunk, 
                title: widget.article.title,
                totalChunks: chunks.length,
                highlights: highlights,
              );
            },
          ),
        );
      },
    );
  }
}

class ChunkCard extends StatefulWidget {
  final Chunk chunk;
  final String title;
  final int totalChunks;
  final List<Highlight> highlights;

  const ChunkCard({
    super.key, 
    required this.chunk, 
    required this.title,
    required this.totalChunks,
    required this.highlights,
  });

  @override
  State<ChunkCard> createState() => _ChunkCardState();
}

class _ChunkCardState extends State<ChunkCard> {
  SelectedContent? _selectedContent;

  String _applyHighlights(String html, List<Highlight> highlights) {
    if (highlights.isEmpty) return html;
    
    String processed = html;
    final sortedHighlights = List<Highlight>.from(highlights)
      ..sort((a, b) => b.text.length.compareTo(a.text.length));

    for (var h in sortedHighlights) {
      final colorHex = h.color.toRadixString(16).padLeft(8, '0').substring(2);
      processed = processed.replaceAll(
        h.text, 
        '<span style="background-color: #$colorHex; color: black; border-radius: 4px;">${h.text}</span>'
      );
    }
    return processed;
  }

  void _handleHighlight(BuildContext context, ReadingProvider provider) {
    if (_selectedContent == null || _selectedContent!.plainText.isEmpty) return;
    
    final highlight = Highlight(
      articleId: widget.chunk.articleId,
      chunkIdx: widget.chunk.idx,
      text: _selectedContent!.plainText,
    );
    
    provider.addHighlight(highlight);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Highlighted!"), duration: Duration(seconds: 1)),
    );
  }

  void _handleNote(BuildContext context, ReadingProvider provider) {
    if (_selectedContent == null || _selectedContent!.plainText.isEmpty) return;
    
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Note"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "\"${_selectedContent!.plainText}\"",
              style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(hintText: "Your note..."),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              final highlight = Highlight(
                articleId: widget.chunk.articleId,
                chunkIdx: widget.chunk.idx,
                text: _selectedContent!.plainText,
                note: controller.text.trim(),
              );
              provider.addHighlight(highlight);
              Navigator.pop(context);
            }, 
            child: const Text("Save")
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.totalChunks > 0 ? (widget.chunk.idx + 1) / widget.totalChunks : 0.0;
    final provider = Provider.of<ReadingProvider>(context, listen: false);
    
    return Consumer<ThemeProvider>(
      builder: (context, theme, child) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
          color: theme.isDarkMode ? Colors.black87 : Colors.white,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                          color: theme.isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                        ),
                      ),
                    ),
                    if (widget.highlights.isNotEmpty)
                      Icon(
                        Icons.sticky_note_2_outlined, 
                        size: 16, 
                        color: Colors.amber.withOpacity(0.7)
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SelectionArea(
                    onSelectionChanged: (content) {
                      setState(() {
                        _selectedContent = content;
                      });
                    },
                    contextMenuBuilder: (context, selectableRegionState) {
                      return AdaptiveTextSelectionToolbar.buttonItems(
                        anchors: selectableRegionState.contextMenuAnchors,
                        buttonItems: [
                          ...selectableRegionState.contextMenuButtonItems,
                          ContextMenuButtonItem(
                            label: 'Highlight',
                            onPressed: () {
                              selectableRegionState.hideToolbar();
                              _handleHighlight(context, provider);
                            },
                          ),
                          ContextMenuButtonItem(
                            label: 'Note',
                            onPressed: () {
                              selectableRegionState.hideToolbar();
                              _handleNote(context, provider);
                            },
                          ),
                        ],
                      );
                    },
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: HtmlWidget(
                        _applyHighlights(widget.chunk.content, widget.highlights),
                        textStyle: _getSafeGoogleFont(
                          theme.fontFamily,
                          fontSize: theme.fontSize,
                          height: theme.lineHeight,
                          letterSpacing: theme.letterSpacing,
                          color: theme.isDarkMode ? Colors.grey.shade200 : Colors.black87,
                        ),
                        customStylesBuilder: (element) {
                          switch (element.localName) {
                            case 'h1':
                              return {
                                'font-size': '1.7em',
                                'font-weight': 'bold',
                                'margin': '1.2em 0 0.6em 0',
                                'line-height': '1.2',
                              };
                            case 'h2':
                              return {
                                'font-size': '1.4em',
                                'font-weight': 'bold',
                                'margin': '1.1em 0 0.5em 0',
                                'line-height': '1.2',
                              };
                            case 'h3':
                              return {
                                'font-size': '1.2em',
                                'font-weight': 'bold',
                                'margin': '1.0em 0 0.4em 0',
                                'line-height': '1.2',
                              };
                            case 'p':
                              return {
                                'margin': '0.8em 0',
                              };
                            case 'pre':
                              return {
                                'margin': '1em 0',
                              };
                            case 'code':
                              return {
                                'background-color': theme.isDarkMode ? '#222222' : '#F5F5F5',
                                'padding': '0 2px',
                                'border-radius': '2px',
                                'font-family': 'monospace',
                              };
                            case 'blockquote':
                              return {
                                'margin': '1em 0',
                                'padding-left': '16px',
                                'border-left': '4px solid #673AB7',
                                'font-style': 'italic',
                                'color': theme.isDarkMode ? '#AAAAAA' : '#555555',
                              };
                            case 'li':
                              return {
                                'margin-bottom': '8px',
                              };
                          }

                          if (element.localName == 'span' && element.attributes['style']?.contains('background-color') == true) {
                            return {'padding': '0 2px'};
                          }
                          return null;
                        },
                        customWidgetBuilder: (element) {
                          if (element.localName == 'pre') {
                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 12),
                              padding: const EdgeInsets.all(12),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: theme.isDarkMode ? Colors.grey.shade900 : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: theme.isDarkMode ? Colors.grey.shade800 : Colors.grey.shade300,
                                ),
                              ),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Text(
                                  element.text,
                                  style: _getSafeGoogleFont(
                                    'Inconsolata',
                                    fontSize: theme.fontSize - 2,
                                    color: theme.isDarkMode ? Colors.grey.shade300 : Colors.grey.shade800,
                                  ),
                                ),
                              ),
                            );
                          }
                          return null;
                        },
                        onTapUrl: (url) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Link: $url'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                          return true;
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (widget.chunk.idx == widget.totalChunks - 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Center(
                      child: Column(
                        children: [
                          const Text(
                            "Well read! You've reached the end.",
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              provider.archiveArticle(widget.chunk.articleId, true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Article Archived")),
                              );
                            },
                            icon: const Icon(Icons.archive),
                            label: const Text("Archive Article"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.chunk.idx == widget.totalChunks - 1 ? "Completed" : "Swipe for more",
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
                        "PAGE ${widget.chunk.idx + 1} / ${widget.totalChunks}",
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

class HighlightsSheet extends StatelessWidget {
  const HighlightsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ReadingProvider>(context);
    final article = provider.currentArticle;
    final highlights = provider.getHighlightsForArticle(article?.id);

    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Highlights & Notes", 
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)
          ),
          Text(
            article?.title ?? "",
            style: const TextStyle(fontSize: 14, color: Colors.grey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Divider(),
          if (highlights.isEmpty)
            const Expanded(
              child: Center(
                child: Text("No highlights yet. Select text in the article to add one!"),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: highlights.length,
                itemBuilder: (context, index) {
                  final h = highlights[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text(
                        "\"${h.text}\"",
                        style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 14),
                      ),
                      subtitle: h.note != null && h.note!.isNotEmpty
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                h.note!,
                                style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.w500),
                              ),
                            )
                          : Text("Page ${h.chunkIdx + 1}", style: const TextStyle(fontSize: 12)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () {
                          if (article?.id != null && h.id != null) {
                            provider.deleteHighlight(article!.id!, h.id!);
                          }
                        },
                      ),
                      onTap: () {
                        // TODO: Navigate to the specific chunk
                      },
                    ),
                  );
                },
              ),
            ),
        ],
      ),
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

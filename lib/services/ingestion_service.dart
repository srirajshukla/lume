import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart' as dom;
import 'package:readability/readability.dart' as readability;
import '../models/article.dart';

class IngestionService {
  // Constraints for a typical mobile viewport with 18pt font
  static const int idealChunkSize = 700; 
  static const int hardLimit = 1200;

  Future<Map<String, dynamic>> parseLink(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Failed to load article');
    }

    String title = "Untitled";
    String cleanHtml = "";
    String? imageUrl;

    try {
      final result = await readability.parseAsync(url);
      title = result.title ?? "Untitled";
      cleanHtml = result.content ?? "";
      imageUrl = result.imageUrl;
    } catch (e) {
      final document = html_parser.parse(response.body);
      title = document.head?.querySelector('title')?.text ?? "Untitled";
      cleanHtml = document.querySelector('article')?.innerHtml ?? response.body;
    }

    final article = Article(
      title: title,
      url: url,
      imageUrl: imageUrl,
    );

    final chunks = _smartChunkHtml(cleanHtml);
    
    return {
      'article': article,
      'chunks': chunks,
    };
  }

  List<String> _smartChunkHtml(String htmlContent) {
    if (htmlContent.isEmpty) return [];

    final document = html_parser.parse(htmlContent);
    final List<String> chunks = [];
    String currentBuffer = "";

    // 1. Process top-level block elements
    final elements = document.body?.children ?? [];
    
    for (var element in elements) {
      String elementHtml = element.outerHtml;

      // Case A: If it's a small element (like a single short paragraph), try to group it
      if ((currentBuffer.length + elementHtml.length) <= idealChunkSize) {
        currentBuffer += elementHtml;
        continue;
      }

      // Case B: If the buffer is already significant, flush it first
      if (currentBuffer.length > 300) {
        chunks.add(currentBuffer);
        currentBuffer = "";
      }

      // Case C: Check the new element itself
      if (elementHtml.length <= hardLimit) {
        // Element fits as a whole block, add and flush
        chunks.add(elementHtml);
        currentBuffer = "";
      } else {
        // Case D: Element is a "Giant Paragraph". Split it by sentences.
        final sentences = _splitIntoSentences(element.text);
        final tag = element.localName ?? "p";
        
        String sentenceBuffer = "";
        for (var sentence in sentences) {
          if ((sentenceBuffer.length + sentence.length) > idealChunkSize && sentenceBuffer.isNotEmpty) {
            chunks.add("<$tag>$sentenceBuffer</$tag>");
            sentenceBuffer = "";
          }
          sentenceBuffer += "$sentence ";
          
          if (sentenceBuffer.length >= idealChunkSize) {
            chunks.add("<$tag>$sentenceBuffer</$tag>");
            sentenceBuffer = "";
          }
        }
        if (sentenceBuffer.isNotEmpty) {
          currentBuffer = "<$tag>$sentenceBuffer</$tag>";
        }
      }
    }

    if (currentBuffer.isNotEmpty) {
      chunks.add(currentBuffer);
    }
    
    return chunks;
  }

  List<String> _splitIntoSentences(String text) {
    // Looks for . ! ? followed by space or end of line
    final sentenceRegex = RegExp(r'[^.!?]+[.!?]+(?=\s|$)');
    final matches = sentenceRegex.allMatches(text).map((m) => m.group(0)!.trim()).toList();
    
    if (matches.isEmpty && text.isNotEmpty) {
      // Fallback: split by large word counts if no punctuation found
      return [text];
    }
    return matches;
  }
}

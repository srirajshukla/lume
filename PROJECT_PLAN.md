# Project Lume: Modern Long-Form Reading Experience

## 1. Vision
A mobile application that transforms long-form web articles into a "snackable" reading experience using TikTok-inspired gestures. By chunking content and using dual-axis navigation, users can consume deep content in short, focused bursts.

---

## 2. Core Features

### A. Content Ingestion
*   **Link Import:** Users can paste a web URL (articles, blog posts, etc.).
*   **Reader Mode Extraction:** Extract clean text, titles, and images while stripping ads, sidebars, and trackers.
*   **Smart Chunking:** Automatically divide long articles into small, contiguous chunks (approx. 200–300 words each) to fit comfortably on a single screen.

### B. Dual-Axis Navigation
*   **Horizontal Swipe (Chunk-Level):** Move between segments of the *current* article.
*   **Vertical Scroll (Article-Level):** Move between different articles in the user's queue.
*   **Seamless Transitions:** Snappy, "page-turning" animations for swipes and "scrolling" feel for article changes.

### C. Intelligent Queue & Persistence
*   **State Recovery:** Automatically save the user's progress (Article ID + Chunk Index).
*   **Queue Logic:** If an article is unfinished when the user scrolls away, it remains in the active queue. Finished articles are moved to history.
*   **Local Storage:** Offline-first approach using SQLite to store article content and reading states.

---

## 3. Technical Architecture (Flutter)

*   **UI Framework:** Flutter (for high-performance 60fps gestures).
*   **Navigation:** Nested `PageView` widgets.
*   **Parsing:** `flutter_readability` (Reader Mode) + `html` (DOM manipulation).
*   **Database:** `sqflite` (SQLite for Flutter).
*   **State Management:** `Provider` or `Bloc` for managing the article queue and progress updates.

---

## 4. Implementation Plan

### Phase 1: Project Scaffolding
1.  Initialize Flutter project.
2.  Configure dependencies (`sqflite`, `path`, `http`, `flutter_readability`, `provider`).
3.  Define the `Article` and `Chunk` data models.

### Phase 2: The Ingestion Engine
1.  Implement `LinkParserService`:
    *   Fetch HTML from a URL.
    *   Run Readability algorithm to get clean content.
    *   Logic to split HTML/Text into logical chunks (paragraphs/word count).
2.  Store the resulting chunks in the local SQLite database.

### Phase 3: Core UI Development
1.  **Horizontal Pager:** Create a widget that renders a single chunk with appropriate typography and image handling.
2.  **Vertical Pager:** Create a parent widget that loads "Article Cards."
3.  **Nested Navigation:** Implement the `VerticalPageView` containing `HorizontalPageView` for each article.

### Phase 4: State & Progress Persistence
1.  Implement a `ReadingSessionManager`.
2.  Hook into `onPageChanged` events to update the database with the current `chunk_index`.
3.  Implement "Resume" logic: When an article is loaded, jump directly to the last saved chunk.

### Phase 5: Polish & UX
1.  Add "Article Finished" splash/animation.
2.  Implement a "Library" view to add/delete links.
3.  Theme customization (Dark Mode, Font Size, Line Spacing).

---

## 5. Success Metrics
*   **Zero Latency:** Scrolling between articles should feel instantaneous (pre-loading).
*   **Persistence:** Users should never lose their place, even after an app kill.
*   **Readability:** Content must be perfectly formatted for mobile screens regardless of source.

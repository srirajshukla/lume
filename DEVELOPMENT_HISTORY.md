# Book-Tok: Development History & Architectural Brief

## 1. Project Overview
**Book-Tok** is a "TikTok-inspired" long-form reading application built with Flutter. The core concept is to transform cluttered web articles into a "snackable" mobile experience using dual-axis navigation.

### Core Interaction Model
*   **Vertical Axis (Scroll):** Switch between different articles in the user's library.
*   **Horizontal Axis (Swipe):** Navigate through contiguous chunks (pages) of the current article.

---

## 2. Technical Stack
*   **Framework:** Flutter (Android-first).
*   **State Management:** `Provider` (using `ReadingProvider` for content and `ThemeProvider` for UI settings).
*   **Persistence:** `sqflite` (SQLite) for storing articles, chunks, and reading progress.
*   **Parsing:** `html` package for DOM manipulation and custom "Sentence-Aware" chunking logic.
*   **Typography:** `google_fonts` with a custom `ThemeProvider` for real-time adjustments.

---

## 3. Key Architectural Decisions

### A. The Chunking Algorithm (`IngestionService`)
The most critical logic is how articles are divided. We moved through three iterations:
1.  **Naive HTML Splitting:** Split by top-level tags. This caused `RenderFlex` overflows.
2.  **Word-Level Splitting:** Split strictly by character count. This broke sentences mid-word.
3.  **Sentence-Aware Block Chunking (Current):** 
    *   Iterates through block elements.
    *   If a paragraph is too large for the viewport, it splits at sentence boundaries (`. ! ?`).
    *   Ensures vertical gestures are passed to the parent `PageView` by keeping content within the viewport.

### B. Nested Navigation (`HomeScreen`)
*   The `VerticalPageView` (Articles) contains `ArticleView` widgets.
*   Each `ArticleView` contains a `HorizontalPageView` (Chunks).
*   **State Sync:** `onPageChanged` hooks in both axes update the SQLite database in real-time to persist the `currentChunkIndex`.

### C. Robust Typography (`ThemeProvider`)
*   Supports Font Family, Font Size, Line Height, and Letter Spacing.
*   Implemented `_getSafeGoogleFont` to prevent app crashes if a Google Font fails to load (e.g., when offline), falling back to system `serif`.

---

## 4. Challenges & Resolutions

### JVM/Gradle Compatibility
We encountered "Inconsistent JVM Target" errors during the integration of sharing intents. 
*   **Resolution:** The project is aligned to **Java 17** across all modules. 
*   **DSL Migration:** Migrated `build.gradle.kts` files to the modern `compilerOptions` DSL to satisfy the latest Kotlin Gradle Plugin requirements.

### Share Intent Pivot
An attempt to add `receive_sharing_intent` was made but eventually reverted to prioritize a stable build environment. The app currently supports adding articles via URL input in the UI.

---

## 5. File Structure for Future Reference
*   `lib/models/`: `Article` and `Chunk` data entities.
*   `lib/services/database_service.dart`: SQLite CRUD operations (including `ON DELETE CASCADE` for chunks).
*   `lib/services/ingestion_service.dart`: The "Brain" of the app; handles fetching and smart-pagination.
*   `lib/services/reading_provider.dart`: Orchestrates the article queue and navigation.
*   `lib/services/theme_provider.dart`: Manages persistent UI settings.
*   `lib/screens/home_screen.dart`: The unified UI (Library, Settings, and Reading View).

---

## 6. Current State
The application is feature-complete for a high-fidelity prototype. It supports offline reading, full typography customization, and a seamless "TikTok-style" flow.

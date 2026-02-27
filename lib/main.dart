import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/reading_provider.dart';
import 'services/theme_provider.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set system UI style for a cleaner look
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
  ));

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ReadingProvider()..loadArticles()),
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
      ],
      child: const BookTokApp(),
    ),
  );
}

class BookTokApp extends StatelessWidget {
  const BookTokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Lume',
          theme: themeProvider.isDarkMode 
              ? ThemeData.dark(useMaterial3: true) 
              : ThemeData.light(useMaterial3: true),
          home: const HomeScreen(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

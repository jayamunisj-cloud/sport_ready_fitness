import 'package:flutter/material.dart';

class SportsPageLayout extends StatelessWidget {
  final String title;
  final String imagePath;
  final List<Widget> children;

  const SportsPageLayout({
    super.key,
    required this.title,
    required this.imagePath,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF101D36);
    const blue = Color(0xFF1763D6);
    final theme = Theme.of(context);

    // Apply a consistent blue theme to the page
    return Theme(
      data: theme.copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          brightness: Brightness.light,
        ).copyWith(primary: blue, onPrimary: Colors.white),
      ),
      child: Scaffold(
        backgroundColor: navy,
        appBar: AppBar(
          title: Text(title),
          backgroundColor: navy,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Fill the page body with the supplied background image
            Image.asset(
              imagePath,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            // Darken the background behind the content
            const ColoredBox(color: Color(0x55101D36)),
            SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  // Keep content at a readable width on wider screens
                  constraints: const BoxConstraints(maxWidth: 512),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFD6E3F3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          // Display the widgets supplied by the calling screen
                          children: children,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
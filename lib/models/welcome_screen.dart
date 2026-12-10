import 'package:flutter/material.dart';

import 'account_screens.dart';
import 'main_navigation.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  // Open the requested form and return the submitted profile
  Future<AthleteProfile?> _showAccountForm(
      BuildContext context, {
        required bool createAccount,
      }) {
    return Navigator.of(context).push<AthleteProfile>(
      MaterialPageRoute<AthleteProfile>(
        builder: (pageContext) => AccountFormScreen(
          createAccount: createAccount,
          onSubmit: (profile) {
            Navigator.of(pageContext).pop(profile);
          },
        ),
      ),
    );
  }

  Future<void> openAccountForm(
      BuildContext context, {
        required bool createAccount,
      }) async {
    // Complete registration before opening the sign-in form
    if (createAccount) {
      final createdProfile = await _showAccountForm(
        context,
        createAccount: true,
      );

      if (!context.mounted || createdProfile == null) return;
    }

    final signedInProfile = await _showAccountForm(
      context,
      createAccount: false,
    );

    if (!context.mounted || signedInProfile == null) return;

    // Replace the Welcome screen after a successful sign-in
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => MainNavigation(initialProfile: signedInProfile),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101D36),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Use a solid background if the image cannot load
          Image.asset(
            'assets/images/welcome_runner.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: Color(0xFF101D36),
            ),
          ),
          // Darken the image behind the title and buttons
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0xE6101D36)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'SportReady\nFitness',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      height: 1.05,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: accountButtonStyle(),
                    onPressed: () => openAccountForm(
                      context,
                      createAccount: false,
                    ),
                    child: const Text('Sign In'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white70),
                      minimumSize: const Size.fromHeight(48),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => openAccountForm(
                      context,
                      createAccount: true,
                    ),
                    child: const Text('Create Account'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
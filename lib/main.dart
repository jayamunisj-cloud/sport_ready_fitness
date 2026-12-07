import 'package:flutter/material.dart';

import 'models/welcome_screen.dart';
import 'repositories/training_plan_repository.dart';
import 'repositories/completed_session_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await TrainingPlanRepository().loadPlans();
  await CompletedSessionRepository().loadSessions();

  runApp(const SportReadyApp());
}

class SportReadyApp extends StatelessWidget {
  const SportReadyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SportReady Fitness',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFC2410C),
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const WelcomeScreen(),
      // This is the theme of your application.
      // TRY THIS: Try running your application with "flutter run". You'll see
      // the application has a purple toolbar. Then, without quitting the app,
      // try changing the seedColor in the colorScheme below to Colors.green
      // and then invoke "hot reload" (save your changes or press the "hot
      // reload" button in a Flutter-supported IDE, or press "r" if you used
      // the command line to start the app).
      //
      // Notice that the counter didn't reset back to zero; the application
      // state is not lost during the reload. To reset the state, use hot
      // restart instead.
      //
      // This works for code too, not just values: Most code changes can be
      // tested with just a hot reload.
    );
  }
}


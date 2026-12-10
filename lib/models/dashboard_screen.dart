import 'package:flutter/material.dart';

import 'account_screens.dart';
import 'find_doctor_screen.dart';
import 'session_tracker_screen.dart';
import 'training_history_screen.dart';
import 'training_plan.dart';
import 'training_planner_screen.dart';

const _navy = Color(0xFF101D36);
const _cardText = Color(0xFF334155);

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenProfile;

  const DashboardScreen({super.key, this.onOpenProfile});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Refresh the dashboard after the opened screen closes
  Future<void> openScreen(Widget screen) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );

    if (!mounted) return;
    setState(() {});
  }

  Widget section(String title, Widget content) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          content,
        ],
      ),
    );
  }

  Widget activityCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          child: Column(
            children: [
              Icon(icon, color: profileBlue, size: 20),
              const SizedBox(height: 4),
              Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _cardText,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget quickAction({
    required String title,
    required String detail,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final corners = BorderRadius.circular(18);

    return Expanded(
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x33101D36),
        borderRadius: corners,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFEAF2FF)],
            ),
            borderRadius: corners,
            border: Border.all(color: const Color(0xFFD6E5FA)),
          ),
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 106),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCEAFF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: profileBlue, size: 20),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: profileBlue,
                        size: 17,
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    title,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: _cardText,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final dates = MaterialLocalizations.of(context);

    // Sort unfinished plans by practice date
    final pendingPlans = savedPlans
        .where((plan) => !finishedPlans.contains(plan))
        .toList()
      ..sort((first, second) => first.date.compareTo(second.date));

    final nextPlan = pendingPlans.isEmpty ? null : pendingPlans.first;
    final latestSession =
    completedSessions.isEmpty ? null : completedSessions.last;

    // Show the most recent session in the History shortcut
    final historyDetail = latestSession == null
        ? 'View past sessions'
        : '${latestSession.sport} · '
        '${dates.formatMediumDate(latestSession.completedAt.toLocal())}';

    int sessionCount = 0;
    int drillCount = 0;
    int totalSeconds = 0;

    // Count only sessions completed today in local time
    for (final session in completedSessions) {
      if (!DateUtils.isSameDay(session.completedAt.toLocal(), today)) {
        continue;
      }

      sessionCount++;
      drillCount += session.secondsByDrill.length;

      for (final seconds in session.secondsByDrill.values) {
        totalSeconds += seconds;
      }
    }

    // Format the combined drill time for the activity card
    final timeTrained = totalSeconds < 60
        ? '$totalSeconds sec'
        : '${totalSeconds ~/ 60}m ${totalSeconds % 60}s';

    return Scaffold(
      backgroundColor: _navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/dashboard_sports.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66101D36), Color(0xEB101D36)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'SportReady\nFitness',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              height: 1.3,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: DashboardTile(
                              title: 'Next practice',
                              detail: nextPlan == null
                                  ? 'Tap to plan a practice'
                                  : '${nextPlan.sport}\n'
                                  '${dates.formatFullDate(nextPlan.date.toLocal())}',
                              icon: Icons.event_available_outlined,
                              background: profileBlue,
                              foreground: Colors.white,
                              // Open the next plan or go to the planner to create one.
                              onTap: () => openScreen(
                                nextPlan == null
                                    ? const TrainingPlannerScreen()
                                    : SessionTrackerScreen(plan: nextPlan),
                              ),
                            ),
                          ),
                          section(
                            'Today’s Activity',
                            Row(
                              children: [
                                activityCard(
                                  icon: Icons.sports_score_rounded,
                                  value: '$sessionCount',
                                  label: 'Sessions',
                                ),
                                const SizedBox(width: 8),
                                activityCard(
                                  icon: Icons.check_circle_outline,
                                  value: '$drillCount',
                                  label: 'Drills',
                                ),
                                const SizedBox(width: 8),
                                activityCard(
                                  icon: Icons.timer_outlined,
                                  value: timeTrained,
                                  label: 'Time trained',
                                ),
                              ],
                            ),
                          ),
                          section(
                            'Training overview',
                            Row(
                              children: [
                                activityCard(
                                  icon: Icons.calendar_today_outlined,
                                  value: '${pendingPlans.length}',
                                  label: 'Pending plans',
                                ),
                                const SizedBox(width: 8),
                                activityCard(
                                  icon: Icons.check_circle_outline,
                                  value: '${completedSessions.length}',
                                  label: 'Completed sessions',
                                ),
                              ],
                            ),
                          ),
                          section(
                            'Quick actions',
                            Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    quickAction(
                                      title: 'Training Planner',
                                      detail: 'Plan a practice',
                                      icon: Icons.edit_calendar_outlined,
                                      onTap: () => openScreen(
                                        const TrainingPlannerScreen(),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    quickAction(
                                      title: 'Training History',
                                      detail: historyDetail,
                                      icon: Icons.history,
                                      onTap: () => openScreen(
                                        const TrainingHistoryScreen(),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    quickAction(
                                      title: 'Find a Doctor',
                                      detail: 'Browse profiles',
                                      icon: Icons.medical_services_outlined,
                                      onTap: () => openScreen(
                                        const FindDoctorScreen(),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    quickAction(
                                      title: 'Profile',
                                      detail: 'Open your profile',
                                      icon: Icons.person_outline,
                                      onTap: widget.onOpenProfile,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardTile extends StatelessWidget {
  final String title;
  final String detail;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  const DashboardTile({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.background,
    this.foreground = _navy,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        iconColor: foreground,
        textColor: foreground,
        leading: Icon(icon),
        title: Text(
          title,
          style: TextStyle(
            color: foreground,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          detail,
          style: TextStyle(
            color: foreground,
            fontSize: 17,
          ),
        ),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

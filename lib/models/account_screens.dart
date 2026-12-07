import 'package:flutter/material.dart';

import 'welcome_screen.dart';

const profileBlue = Color(0xFF1763D6);
const profileBackground = Color(0xFFEAF2FF);
const _navy = Color(0xFF101D36);
const _darkBlue = Color(0xFF1046A2);
const _fieldBorder = Color(0xFFC9D8EF);

class AthleteProfile {
  final String firstName;
  final String lastName;
  final String email;
  final String mobile;
  final DateTime? birthDate;

  const AthleteProfile({
    required this.firstName,
    this.lastName = '',
    required this.email,
    this.mobile = '',
    this.birthDate,
  });

  String get fullName => '$firstName $lastName'.trim();
}

ButtonStyle accountButtonStyle() {
  return FilledButton.styleFrom(
    backgroundColor: profileBlue,
    foregroundColor: Colors.white,
    minimumSize: const Size.fromHeight(48),
    shape: const StadiumBorder(),
  );
}

class ProfileScreen extends StatefulWidget {
  final AthleteProfile? initialProfile;

  const ProfileScreen({super.key, this.initialProfile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AthleteProfile? profile;

  @override
  void initState() {
    super.initState();
    profile = widget.initialProfile;
  }

  void showProfile(AthleteProfile details) {
    setState(() {
      profile = details;
    });
  }

  Future<void> editProfile(AthleteProfile details) async {
    final updated = await Navigator.push<AthleteProfile>(
      context,
      MaterialPageRoute<AthleteProfile>(
        builder: (pageContext) => AccountFormScreen(
          createAccount: false,
          existingProfile: details,
          onSubmit: (updated) => Navigator.pop(pageContext, updated),
        ),
      ),
    );

    if (!mounted || updated == null) return;
    showProfile(updated);
  }

  void showPasswordMessage() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change Password'),
        content: const Text(
          'Password changes will be available when account authentication '
              'is connected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = profile;

    if (details == null) {
      return AccountFormScreen(
        createAccount: false,
        onSubmit: showProfile,
      );
    }

    final birthDate = details.birthDate;
    final birthDateText = birthDate == null
        ? 'Not provided'
        : MaterialLocalizations.of(context).formatCompactDate(birthDate);

    return Scaffold(
      backgroundColor: profileBackground,
      appBar: AppBar(
        backgroundColor: profileBackground,
        foregroundColor: profileBlue,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_darkBlue, profileBlue],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.favorite_border, color: Colors.white, size: 30),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Manage your account details',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: CircleAvatar(
                radius: 34,
                backgroundColor: profileBlue,
                child: Icon(
                  Icons.person_outline,
                  color: Colors.white,
                  size: 36,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              details.fullName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'SportReady Fitness Member',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _fieldBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account Information',
                      style: TextStyle(
                        color: profileBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.email_outlined,
                        color: profileBlue,
                      ),
                      title: const Text('Email Address'),
                      subtitle: Text(details.email),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.phone_outlined,
                        color: profileBlue,
                      ),
                      title: const Text('Mobile Number'),
                      subtitle: Text(
                        details.mobile.isEmpty ? 'Not provided' : details.mobile,
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.event_outlined,
                        color: profileBlue,
                      ),
                      title: const Text('Date of Birth'),
                      subtitle: Text(birthDateText),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: profileBlue),
              onPressed: () => editProfile(details),
              child: const Text('Edit Profile'),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: profileBlue),
              onPressed: showPasswordMessage,
              child: const Text('Change Password'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: accountButtonStyle(),
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                      (route) => false,
                );
              },
              child: const Text('Log Out'),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountFormScreen extends StatefulWidget {
  final bool createAccount;
  final AthleteProfile? existingProfile;
  final ValueChanged<AthleteProfile> onSubmit;

  const AccountFormScreen({
    super.key,
    required this.createAccount,
    required this.onSubmit,
    this.existingProfile,
  });

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  final formKey = GlobalKey<FormState>();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final mobileController = TextEditingController();
  final passwordController = TextEditingController();

  DateTime? birthDate;
  bool hidePassword = true;

  @override
  void initState() {
    super.initState();
    final details = widget.existingProfile;
    if (details == null) return;

    firstNameController.text = details.firstName;
    lastNameController.text = details.lastName;
    emailController.text = details.email;
    mobileController.text = details.mobile;
    birthDate = details.birthDate;
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    mobileController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> pickBirthDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final selected = await showDatePicker(
      context: context,
      initialDate: birthDate ?? today,
      firstDate: DateTime(1900),
      lastDate: today,
      initialDatePickerMode: DatePickerMode.year,
      builder: (context, child) {
        final theme = Theme.of(context);

        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: profileBlue,
              onPrimary: Colors.white,
            ),
            datePickerTheme: theme.datePickerTheme.copyWith(
              headerBackgroundColor: profileBackground,
              headerForegroundColor: _darkBlue,
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || selected == null) return;

    setState(() {
      birthDate = selected;
    });
  }

  Future<void> openSignUp() async {
    final details = await Navigator.push<AthleteProfile>(
      context,
      MaterialPageRoute<AthleteProfile>(
        builder: (pageContext) => AccountFormScreen(
          createAccount: true,
          onSubmit: (details) => Navigator.pop(pageContext, details),
        ),
      ),
    );

    if (!mounted || details == null) return;
    widget.onSubmit(details);
  }

  void submit() {
    if (formKey.currentState?.validate() != true) return;

    final hasProfileFields =
        widget.createAccount || widget.existingProfile != null;

    widget.onSubmit(
      AthleteProfile(
        firstName: hasProfileFields ? firstNameController.text.trim() : 'Athlete',
        lastName: lastNameController.text.trim(),
        email: emailController.text.trim(),
        mobile: mobileController.text.trim(),
        birthDate: birthDate,
      ),
    );
  }

  InputDecoration fieldDecoration(String label, {Widget? suffixIcon}) {
    final editing = widget.existingProfile != null;

    return InputDecoration(
      label: ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(label),
        ),
      ),
      labelStyle: const TextStyle(color: Color(0xFF334155)),
      floatingLabelStyle: const TextStyle(
        color: _darkBlue,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
      errorStyle: TextStyle(
        color: editing ? const Color(0xFFB91C1C) : Colors.white,
        backgroundColor: editing ? null : _navy,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: profileBlue, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signUp = widget.createAccount;
    final editing = widget.existingProfile != null;
    final showProfileFields = signUp || editing;
    final selectedDate = birthDate;

    final title = editing
        ? 'Edit Profile'
        : signUp
        ? 'Create Your Account'
        : 'SportReady Fitness';

    final buttonLabel = editing
        ? 'Save Changes'
        : signUp
        ? 'Create Account'
        : 'Sign In';

    return Scaffold(
      extendBodyBehindAppBar: !editing,
      backgroundColor: editing ? profileBackground : _navy,
      appBar: AppBar(
        backgroundColor: editing ? profileBackground : Colors.transparent,
        foregroundColor: editing ? profileBlue : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!editing) ...[
            Image.asset(
              'assets/images/welcome_runner.jpg',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x80101D36), Color(0xE6101D36)],
                ),
              ),
            ),
          ],
          SafeArea(
            top: !editing,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  showProfileFields ? 12.0 : 48.0,
                  20,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: editing ? profileBlue : Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (!editing) ...[
                      const SizedBox(height: 8),
                      Text(
                        signUp
                            ? 'Set up your athlete profile'
                            : 'Sign in to your profile',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (showProfileFields) ...[
                      TextFormField(
                        controller: firstNameController,
                        decoration: fieldDecoration('First Name'),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter your first name.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: lastNameController,
                        decoration: fieldDecoration('Last Name'),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter your last name.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: fieldDecoration('Email Address'),
                      validator: (value) {
                        final email = (value ?? '').trim();
                        final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                        return pattern.hasMatch(email)
                            ? null
                            : 'Enter a valid email address.';
                      },
                    ),
                    if (showProfileFields) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: mobileController,
                        keyboardType: TextInputType.phone,
                        decoration: fieldDecoration('Mobile Number (Optional)'),
                      ),
                      const SizedBox(height: 12),
                      FormField<DateTime>(
                        initialValue: birthDate,
                        validator: (_) => signUp && birthDate == null
                            ? 'Select your date of birth.'
                            : null,
                        builder: (field) => InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () async {
                            await pickBirthDate();
                            if (!mounted || !field.mounted) return;
                            field.didChange(birthDate);
                          },
                          child: InputDecorator(
                            isEmpty: selectedDate == null,
                            decoration: fieldDecoration(
                              'Date of Birth',
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                              ),
                            ).copyWith(errorText: field.errorText),
                            child: Text(
                              selectedDate == null
                                  ? ''
                                  : MaterialLocalizations.of(context)
                                  .formatCompactDate(selectedDate),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (!editing) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordController,
                        obscureText: hidePassword,
                        decoration: fieldDecoration(
                          'Password',
                          suffixIcon: IconButton(
                            tooltip: hidePassword
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(
                              hidePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                hidePassword = !hidePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) => (value ?? '').length < 8
                            ? 'Enter at least 8 characters.'
                            : null,
                      ),
                    ],
                    if (signUp) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        obscureText: hidePassword,
                        decoration: fieldDecoration('Confirm Password'),
                        validator: (value) => value != passwordController.text
                            ? 'Passwords do not match.'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      style: accountButtonStyle(),
                      onPressed: submit,
                      child: Text(buttonLabel),
                    ),
                    if (!editing)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                        onPressed:
                        signUp ? () => Navigator.pop(context) : openSignUp,
                        child: Text(
                          signUp
                              ? 'Already have an account? Sign In'
                              : 'Don’t have an account? Sign Up',
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
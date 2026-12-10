import 'dart:convert';
import 'dart:math';
import 'dart:typed_data' show Uint8List;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite/sqflite.dart';
import '../repositories/completed_session_repository.dart';
import '../repositories/training_plan_repository.dart';
import 'training_account.dart';
import 'training_history_screen.dart';
import 'training_plan.dart';
import 'welcome_screen.dart';

const profileBlue = Color(0xFF1763D6);
const profileBackground = Color(0xFFEAF2FF);
const _navy = Color(0xFF101D36);
const _darkBlue = Color(0xFF1046A2);
const _fieldBorder = Color(0xFFC9D8EF);
const _muted = Color(0xFF475569);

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
    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  );
}

Future<bool> _showAccountPopup(
    BuildContext context,
    String title,
    String message, {
      bool confirm = false,
    }) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: !confirm,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: _darkBlue,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Text(
        message,
        style: const TextStyle(color: _navy, fontSize: 15, height: 1.4),
      ),
      actions: [
        if (confirm)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _darkBlue),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
        FilledButton(
          style: accountButtonStyle().copyWith(
            minimumSize: const WidgetStatePropertyAll(Size(80, 44)),
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('OK'),
        ),
      ],
    ),
  );

  return result == true;
}

InputDecoration _accountField(
    String label, {
      String? hint,
      Widget? suffixIcon,
      bool onPhoto = false,
    }) {
  final corners = BorderRadius.circular(14);

  return InputDecoration(
    labelText: !onPhoto && label.isNotEmpty ? label : null,
    label: onPhoto && label.isNotEmpty
        ? Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label),
    )
        : null,
    floatingLabelBehavior: onPhoto
        ? FloatingLabelBehavior.always
        : FloatingLabelBehavior.auto,
    hintText: hint,
    labelStyle: const TextStyle(color: _muted),
    floatingLabelStyle: const TextStyle(
      color: _darkBlue,
      fontWeight: FontWeight.w700,
    ),
    filled: true,
    fillColor: Colors.white,
    suffixIcon: suffixIcon,
    errorStyle: TextStyle(
      color: onPhoto ? Colors.white : const Color(0xFFB91C1C),
    ),
    errorMaxLines: 2,
    border: OutlineInputBorder(borderRadius: corners),
    enabledBorder: OutlineInputBorder(
      borderRadius: corners,
      borderSide: const BorderSide(color: _fieldBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: corners,
      borderSide: const BorderSide(color: profileBlue, width: 2),
    ),
  );
}

void _clearTrainingAccount() {
  TrainingAccount.end();
  savedPlans.clear();
  finishedPlans.clear();
  completedSessions.clear();
}

class _AccountBackground extends StatelessWidget {
  final Widget child;

  const _AccountBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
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
              colors: [Color(0xB3101D36), Color(0xF2101D36)],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class ProfileScreen extends StatefulWidget {
  final AthleteProfile? initialProfile;
  final VoidCallback? onBack;

  const ProfileScreen({
    super.key,
    this.initialProfile,
    this.onBack,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AthleteProfile? _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialProfile != widget.initialProfile) {
      _profile = widget.initialProfile;
    }
  }

  void _showProfile(AthleteProfile profile) {
    setState(() => _profile = profile);
  }
  //Edit Profile
  Future<void> _editProfile(AthleteProfile profile) async {
    final account = TrainingAccount.current;
    if (account == null) return;

    final updated = await Navigator.of(context).push<AthleteProfile>(
      MaterialPageRoute<AthleteProfile>(
        builder: (pageContext) => AccountFormScreen(
          createAccount: false,
          existingProfile: profile,
          onSubmit: (updated) => Navigator.of(pageContext).pop(updated),
        ),
      ),
    );

    if (!mounted || !account.isCurrent || updated == null) return;
    _showProfile(updated);
  }

  Future<void> _changePassword() async {
    final account = TrainingAccount.current;
    if (account == null) return;

    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const _ChangePasswordScreen(),
      ),
    );

    if (!mounted || !account.isCurrent || changed != true) return;

    await _showAccountPopup(
      context,
      'Password updated',
      'Use your new password the next time you sign in.',
    );
  }
  //My Training Records
  Future<void> _showMyTrainingRecords() async {
    if (TrainingAccount.current == null) return;

    final planCount = TrainingPlanRepository().plans.length;
    final sessionCount = completedSessions.length;

    await _showAccountPopup(
      context,
      'My training records',
      'Saved training plans: $planCount\n'
          'Completed sessions: $sessionCount',
    );
  }
  //Log Out
  void _logOut() {
    _clearTrainingAccount();
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  Widget _profileDetail(IconData icon, String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: profileBlue),
      title: Text(label, style: const TextStyle(color: _navy)),
      subtitle: Text(value, style: const TextStyle(color: _muted)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null || TrainingAccount.current == null) {
      return AccountFormScreen(
        createAccount: false,
        onSubmit: _showProfile,
      );
    }

    final birthDate = profile.birthDate;
    final birthDateText = birthDate == null
        ? 'Not provided'
        : MaterialLocalizations.of(context).formatCompactDate(birthDate);

    final actionStyle = OutlinedButton.styleFrom(
      backgroundColor: profileBackground,
      foregroundColor: _darkBlue,
      side: const BorderSide(color: _fieldBorder),
      minimumSize: const Size.fromHeight(48),
      shape: const StadiumBorder(),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _navy,
        body: _AccountBackground(
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 512),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BackButton(
                        color: Colors.white,
                        onPressed: widget.onBack,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                          colors: [_darkBlue, profileBlue],
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.favorite_border, color: Colors.white),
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
                    Center(
                      child: _ProfilePhoto(
                        key: ObjectKey(TrainingAccount.current),
                        account: TrainingAccount.current,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      profile.fullName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'SportReady Fitness Member',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      margin: EdgeInsets.zero,
                      elevation: 0,
                      color: Colors.white,
                      surfaceTintColor: Colors.transparent,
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
                              //Profile screen
                              'Account Information',
                              style: TextStyle(
                                color: _darkBlue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _profileDetail(
                              Icons.email_outlined,
                              'Email Address',
                              profile.email,
                            ),
                            _profileDetail(
                              Icons.phone_outlined,
                              'Mobile Number',
                              profile.mobile.isEmpty
                                  ? 'Not provided'
                                  : profile.mobile,
                            ),
                            _profileDetail(
                              Icons.event_outlined,
                              'Date of Birth',
                              birthDateText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: actionStyle,
                      onPressed: () => _editProfile(profile),
                      child: const Text('Edit Profile'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: actionStyle,
                      onPressed: _changePassword,
                      child: const Text('Change Password'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: actionStyle,
                      onPressed: _showMyTrainingRecords,
                      icon: const Icon(Icons.history),
                      label: const Text('My training records'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      style: accountButtonStyle(),
                      onPressed: _logOut,
                      child: const Text('Log Out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfilePhoto extends StatefulWidget {
  const _ProfilePhoto({super.key, required this.account});

  final TrainingAccount? account;

  @override
  State<_ProfilePhoto> createState() => _ProfilePhotoState();
}

class _ProfilePhotoState extends State<_ProfilePhoto> {
  final _repository = _LocalAccountRepository();
  Uint8List? _photo;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final account = widget.account;
    try {
      if (account == null || !account.isCurrent) return;
      final photo = await _repository.readProfilePhoto(account.id);
      if (mounted && account.isCurrent) setState(() => _photo = photo);
    } catch (_) {
      if (mounted && account?.isCurrent == true) {
        _showMessage('Could not load your profile photo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choosePhoto() async {
    final account = widget.account;
    if (_busy || account == null || !account.isCurrent) return;
    setState(() => _busy = true);
    //Change Profile Picture
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 85,
      );
      if (image == null || !mounted || !account.isCurrent) return;

      if (await image.length() > 2 * 1024 * 1024) {
        if (mounted && account.isCurrent) {
          _showMessage('Choose a photo smaller than 2 MB.');
        }
        return;
      }
      final bytes = await image.readAsBytes();
      if (!mounted || !account.isCurrent) return;

      await _repository.saveProfilePhoto(account.id, bytes);
      if (mounted && account.isCurrent) setState(() => _photo = bytes);
    } catch (_) {
      if (mounted && account.isCurrent) {
        _showMessage('Could not save your profile photo. Try another image.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: profileBlue,
          foregroundColor: Colors.white,
          child: photo == null
              ? const Icon(Icons.person_outline, size: 36)
              : ClipOval(
            child: Image.memory(
              photo,
              width: 68,
              height: 68,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
              const Icon(Icons.person_outline, size: 36),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: _busy || widget.account == null ? null : _choosePhoto,
          style: TextButton.styleFrom(foregroundColor: Colors.white),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(photo == null ? 'Add profile photo' : 'Change profile photo'),
        ),
      ],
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
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _password = TextEditingController();

  DateTime? _birthDate;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _submitting = false;

  bool get _isActive => mounted && ModalRoute.of(context)?.isCurrent != false;

  @override
  void initState() {
    super.initState();
    final profile = widget.existingProfile;
    if (profile == null) return;

    _firstName.text = profile.firstName;
    _lastName.text = profile.lastName;
    _email.text = profile.email;
    _mobile.text = profile.mobile;
    _birthDate = profile.birthDate;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _mobile.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate(FormFieldState<DateTime> field) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final earliest = DateTime(1900);
    final current = DateUtils.dateOnly(_birthDate ?? today);

    final selected = await showDatePicker(
      context: context,
      initialDate: current.isBefore(earliest) || current.isAfter(today)
          ? today
          : current,
      firstDate: earliest,
      lastDate: today,
      initialDatePickerMode: DatePickerMode.year,
      builder: (dialogContext, child) {
        final theme = Theme.of(dialogContext);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: profileBlue,
              onPrimary: Colors.white,
            ),
            datePickerTheme: theme.datePickerTheme.copyWith(
              backgroundColor: Colors.white,
              headerBackgroundColor: profileBackground,
              headerForegroundColor: _darkBlue,
              surfaceTintColor: Colors.transparent,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || !field.mounted || selected == null) return;
    setState(() => _birthDate = selected);
    field.didChange(selected);
  }

  Future<void> _openSignUp() async {
    final created = await Navigator.of(context).push<AthleteProfile>(
      MaterialPageRoute<AthleteProfile>(
        builder: (pageContext) => AccountFormScreen(
          createAccount: true,
          onSubmit: (profile) => Navigator.of(pageContext).pop(profile),
        ),
      ),
    );

    if (!mounted || created == null) return;
    _formKey.currentState?.reset();
    _email.clear();
    _password.clear();
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final valid = _formKey.currentState?.validate() == true;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    final existing = widget.existingProfile;
    final creatingAccount = widget.createAccount;
    TrainingAccount? startedAccount;

    try {
      if (!valid) {
        await _showAccountPopup(
          context,
          'Check your details',
          'Please correct the highlighted fields and try again.',
        );
        return;
      }

      final email = _email.text.trim().toLowerCase();
      final password = _password.text;

      if (creatingAccount || existing != null) {
        final profile = AthleteProfile(
          firstName: _firstName.text.trim(),
          lastName: _lastName.text.trim(),
          email: email,
          mobile: _mobile.text.trim(),
          birthDate: _birthDate,
        );

        if (existing != null) {
          final confirmed = await _showAccountPopup(
            context,
            'Save profile changes?',
            'Do you want to save your updated profile details?',
            confirm: true,
          );
          if (!_isActive || !confirmed) return;
        }

        final error = existing == null
            ? await _accounts.register(profile, password)
            : await _accounts.updateProfile(existing.email, profile);

        if (!_isActive) return;

        if (error != null) {
          await _showAccountPopup(
            context,
            creatingAccount
                ? 'Could not create account'
                : 'Could not save profile',
            error,
          );
          return;
        }

        if (creatingAccount) {
          await _showAccountPopup(
            context,
            'Account created',
            'Sign in with your email and password to continue.',
          );
        }

        if (!_isActive) return;
        _password.clear();
        widget.onSubmit(profile);
        return;
      }
      // Verify the submitted email and password
      final authenticated = await _accounts.signIn(email, password);
      if (!_isActive) return;
      //// Show feedback and stop if the credentials are invalid
      if (authenticated == null) {
        await _showAccountPopup(
          context,
          'Sign-in failed',
          'Please enter the correct email and the correct password.',
        );
        return;
      }
      // Clear the previous account state and start the new session
      _clearTrainingAccount();
      final account = TrainingAccount.begin(authenticated.accountId);
      startedAccount = account;
      // Load saved plans and completed sessions for this account
      await TrainingPlanRepository().loadPlans();
      if (!account.isCurrent) return;

      await CompletedSessionRepository().loadSessions();
      if (!account.isCurrent) return;

      if (!_isActive) {
        _clearTrainingAccount();
        return;
      }

      final messenger = ScaffoldMessenger.maybeOf(context);
      final profile = authenticated.profile;
      _password.clear();
      // Continue with the authenticated profile
      widget.onSubmit(profile);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!account.isCurrent || messenger == null || !messenger.mounted) {
          return;
        }

        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Welcome, ${profile.firstName}!'),
              backgroundColor: _darkBlue,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
      });
    } catch (_) {
      if (startedAccount != null) {
        if (!startedAccount.isCurrent) return;
        _clearTrainingAccount();
      }

      if (_isActive) {
        await _showAccountPopup(
          context,
          'Could not access your account',
          'Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _textField(
      String label, {
        TextEditingController? controller,
        TextInputType? keyboardType,
        FormFieldValidator<String>? validator,
        bool obscureText = false,
        Widget? suffixIcon,
        bool submitOnEnter = false,
      }) {
    final field = TextFormField(
      controller: controller,
      readOnly: _submitting,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: const TextStyle(color: _navy, fontSize: 16),
      textInputAction:
      submitOnEnter ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: submitOnEnter ? (_) => _submit() : null,
      decoration: _accountField(
        label,
        suffixIcon: suffixIcon,
        onPhoto: widget.existingProfile == null,
      ),
      validator: validator,
    );

    if (!submitOnEnter) return field;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(
          LogicalKeyboardKey.enter,
          includeRepeats: false,
        ): _submit,
        const SingleActivator(
          LogicalKeyboardKey.numpadEnter,
          includeRepeats: false,
        ): _submit,
      },
      child: field,
    );
  }

  @override
  Widget build(BuildContext context) {
    final signUp = widget.createAccount;
    final editing = widget.existingProfile != null;
    final showProfileFields = signUp || editing;
    final birthDate = _birthDate;
    final fieldGap = SizedBox(height: editing ? 12 : 16);

    final form = SafeArea(
      top: !editing,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, editing ? 12 : 60, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                editing
                    ? 'Edit Profile'
                    : signUp
                    ? 'Create Your Account'
                    : 'SportReady Fitness',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: editing ? _darkBlue : Colors.white,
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
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
              const SizedBox(height: 24),
              if (showProfileFields) ...[
                _textField(
                  'First Name',
                  controller: _firstName,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Enter your first name.'
                      : null,
                ),
                fieldGap,
                _textField(
                  'Last Name',
                  controller: _lastName,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Enter your last name.'
                      : null,
                ),
                fieldGap,
              ],
              _textField(
                'Email Address',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                submitOnEnter: !showProfileFields,
                validator: (value) {
                  final email = (value ?? '').trim();
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                      ? null
                      : 'Enter a valid email address.';
                },
              ),
              if (showProfileFields) ...[
                fieldGap,
                _textField(
                  'Mobile Number (Optional)',
                  controller: _mobile,
                  keyboardType: TextInputType.phone,
                ),
                fieldGap,
                FormField<DateTime>(
                  initialValue: birthDate,
                  validator: (value) => signUp && value == null
                      ? 'Select your date of birth.'
                      : null,
                  builder: (field) => InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _submitting ? null : () => _pickBirthDate(field),
                    child: InputDecorator(
                      isEmpty: birthDate == null,
                      decoration: _accountField(
                        'Date of Birth',
                        suffixIcon: const Icon(Icons.calendar_today),
                        onPhoto: !editing,
                      ).copyWith(errorText: field.errorText),
                      child: Text(
                        birthDate == null
                            ? ''
                            : MaterialLocalizations.of(context)
                            .formatCompactDate(birthDate),
                      ),
                    ),
                  ),
                ),
              ],
              if (!editing) ...[
                fieldGap,
                _textField(
                  'Password',
                  controller: _password,
                  obscureText: _hidePassword,
                  submitOnEnter: !signUp,
                  suffixIcon: IconButton(
                    tooltip: _hidePassword ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _hidePassword ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() => _hidePassword = !_hidePassword);
                    },
                  ),
                  validator: (value) {
                    final password = value ?? '';
                    if (password.isEmpty) return 'Enter your password.';
                    if (signUp && password.length < 8) {
                      return 'Enter at least 8 characters.';
                    }
                    return null;
                  },
                ),
              ],
              if (signUp) ...[
                fieldGap,
                _textField(
                  'Confirm Password',
                  obscureText: _hideConfirmPassword,
                  submitOnEnter: true,
                  suffixIcon: IconButton(
                    tooltip: _hideConfirmPassword
                        ? 'Show confirm password'
                        : 'Hide confirm password',
                    icon: Icon(
                      _hideConfirmPassword ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() => _hideConfirmPassword = !_hideConfirmPassword);
                    },
                  ),
                  validator: (value) {
                    if ((value ?? '').isEmpty) return 'Confirm your password.';
                    if (value != _password.text) return 'Passwords do not match.';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                style: accountButtonStyle(),
                onPressed: _submitting ? null : _submit,
                child: Text(
                  _submitting
                      ? 'Please wait…'
                      : editing
                      ? 'Save Changes'
                      : signUp
                      ? 'Create Account'
                      : 'Sign In',
                ),
              ),
              if (!editing)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: _submitting
                      ? null
                      : signUp
                      ? () => Navigator.of(context).maybePop()
                      : _openSignUp,
                  child: Text(
                    signUp
                        ? 'Already have an account? Sign In'
                        : 'Don’t have an account? Sign Up',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      extendBodyBehindAppBar: !editing,
      backgroundColor: editing ? profileBackground : _navy,
      appBar: AppBar(
        backgroundColor: editing ? profileBackground : Colors.transparent,
        foregroundColor: editing ? profileBlue : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: editing ? form : _AccountBackground(child: form),
    );
  }
}

class _ChangePasswordScreen extends StatefulWidget {
  const _ChangePasswordScreen();

  @override
  State<_ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<_ChangePasswordScreen> {
  static const _minimumLength = 12;

  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmation.dispose();
    super.dispose();
  }
  //Change Password
  Future<void> _updatePassword() async {
    if (_saving || _formKey.currentState?.validate() != true) return;

    final current = _currentPassword.text;
    final replacement = _newPassword.text;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      final error = await _accounts.changePassword(current, replacement);
      if (!mounted) return;

      if (error != null) {
        await _showAccountPopup(context, 'Could not update password', error);
        return;
      }

      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      await _showAccountPopup(
        context,
        'Could not update password',
        'Please try again.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required FormFieldValidator<String> validator,
    bool last = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(color: _navy, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: _saving,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          onFieldSubmitted: last ? (_) => _updatePassword() : null,
          validator: validator,
          decoration: _accountField('', hint: hint),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: profileBackground,
        appBar: AppBar(
          backgroundColor: profileBackground,
          foregroundColor: _darkBlue,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Change Password',
                        style: TextStyle(
                          color: _darkBlue,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _passwordField(
                        label: 'Current Password',
                        hint: 'Enter current password',
                        controller: _currentPassword,
                        validator: (value) => (value ?? '').isEmpty
                            ? 'Enter your current password.'
                            : null,
                      ),
                      const SizedBox(height: 18),
                      _passwordField(
                        label: 'New Password',
                        hint: 'Enter new password',
                        controller: _newPassword,
                        validator: (value) {
                          final password = value ?? '';
                          if (password.trim().isEmpty ||
                              password.length < _minimumLength) {
                            return 'Enter at least $_minimumLength characters.';
                          }
                          if (password == _currentPassword.text) {
                            return 'Choose a different password.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      _passwordField(
                        label: 'Confirm New Password',
                        hint: 'Re-enter new password',
                        controller: _confirmation,
                        last: true,
                        validator: (value) {
                          if ((value ?? '').isEmpty) {
                            return 'Confirm your new password.';
                          }
                          if (value != _newPassword.text) {
                            return 'Passwords do not match.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Use a unique password with at least 12 characters.',
                        style: TextStyle(color: _muted),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        style: accountButtonStyle(),
                        onPressed: _saving ? null : _updatePassword,
                        child: Text(_saving ? 'Updating…' : 'Update Password'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: _darkBlue),
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final _accounts = _LocalAccountRepository();

class _LocalAccountRepository {
  static const _table = 'accounts';
  Future<Database>? _opening;

  Future<Database> _database() async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<Database> _open() async {
    final folder = await getDatabasesPath();

    return openDatabase(
      '$folder/sportready_accounts.db',
      version: 3,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE accounts (
            email TEXT PRIMARY KEY NOT NULL,
            first_name TEXT NOT NULL,
            last_name TEXT NOT NULL,
            mobile TEXT NOT NULL,
            birth_date TEXT,
            salt TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            account_id TEXT NOT NULL UNIQUE,
            profile_photo BLOB
          )
        ''');
      },
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE accounts ADD COLUMN account_id TEXT');
          await db.execute(
            'UPDATE accounts SET account_id = lower(hex(randomblob(16)))',
          );
          await db.execute(
            'CREATE UNIQUE INDEX accounts_account_id ON accounts(account_id)',
          );
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE accounts ADD COLUMN profile_photo BLOB');
        }
      },
    );
  }

  Future<Uint8List?> readProfilePhoto(String accountId) async {
    final db = await _database();
    final rows = await db.query(
      _table,
      columns: ['profile_photo'],
      where: 'account_id = ?',
      whereArgs: [accountId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['profile_photo'] as Uint8List?;
  }

  Future<void> saveProfilePhoto(String accountId, Uint8List photo) async {
    final db = await _database();
    final updated = await db.update(
      _table,
      {'profile_photo': photo},
      where: 'account_id = ?',
      whereArgs: [accountId],
    );
    if (updated != 1) throw StateError('Account unavailable.');
  }

  Map<String, Object?> _profileValues(AthleteProfile profile) => {
    'email': profile.email,
    'first_name': profile.firstName,
    'last_name': profile.lastName,
    'mobile': profile.mobile,
    'birth_date': profile.birthDate?.toIso8601String(),
  };

  Future<String?> register(AthleteProfile profile, String password) async {
    final db = await _database();
    final salt = _randomBytes();
    final hash = await compute(_hashPassword, (password, salt));

    try {
      await db.insert(_table, {
        ..._profileValues(profile),
        'account_id': base64UrlEncode(_randomBytes()),
        'salt': base64Encode(salt),
        'password_hash': base64Encode(hash),
      });
      return null;
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        return 'An account already uses this email.';
      }
      rethrow;
    }
  }

  Future<({AthleteProfile profile, String accountId})?> signIn(
      String email,
      String password,
      ) async {
    final db = await _database();
    final rows = await db.query(
      _table,
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final row = rows.single;
    if (!await _matchesPassword(row, password)) return null;

    final birthDate = row['birth_date'] as String?;
    return (
    accountId: row['account_id'] as String,
    profile: AthleteProfile(
      firstName: row['first_name'] as String,
      lastName: row['last_name'] as String,
      email: row['email'] as String,
      mobile: row['mobile'] as String,
      birthDate: birthDate == null ? null : DateTime.parse(birthDate),
    ),
    );
  }

  Future<String?> updateProfile(
      String previousEmail,
      AthleteProfile profile,
      ) async {
    final account = TrainingAccount.requireCurrent();
    final db = await _database();

    if (!account.isCurrent) return 'The signed-in account changed.';

    try {
      final changed = await db.update(
        _table,
        _profileValues(profile),
        where: 'account_id = ? AND email = ?',
        whereArgs: [account.id, previousEmail.trim().toLowerCase()],
      );

      return changed == 0 ? 'This account is no longer available.' : null;
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        return 'An account already uses this email.';
      }
      rethrow;
    }
  }

  Future<String?> changePassword(String current, String replacement) async {
    final account = TrainingAccount.requireCurrent();
    final db = await _database();

    final rows = await db.query(
      _table,
      columns: ['salt', 'password_hash'],
      where: 'account_id = ?',
      whereArgs: [account.id],
      limit: 1,
    );

    if (rows.isEmpty) return 'This account is no longer available.';

    final row = rows.single;
    if (!await _matchesPassword(row, current)) {
      return 'Your current password is incorrect.';
    }

    final salt = _randomBytes();
    final hash = await compute(_hashPassword, (replacement, salt));
    if (!account.isCurrent) return 'The signed-in account changed.';

    final changed = await db.update(
      _table,
      {
        'salt': base64Encode(salt),
        'password_hash': base64Encode(hash),
      },
      where: 'account_id = ? AND salt = ? AND password_hash = ?',
      whereArgs: [account.id, row['salt'], row['password_hash']],
    );

    return changed == 1
        ? null
        : 'Your password changed during this request. Please try again.';
  }

  Future<bool> _matchesPassword(
      Map<String, Object?> row,
      String password,
      ) async {
    final salt = base64Decode(row['salt'] as String);
    final expected = base64Decode(row['password_hash'] as String);
    final actual = await compute(_hashPassword, (password, salt));
    if (expected.length != actual.length) return false;

    var difference = 0;
    for (var index = 0; index < actual.length; index++) {
      difference |= expected[index] ^ actual[index];
    }
    return difference == 0;
  }
}

List<int> _randomBytes() {
  final random = Random.secure();
  return List<int>.generate(16, (_) => random.nextInt(256));
}

Future<List<int>> _hashPassword((String, List<int>) input) async {
  final (password, salt) = input;
  final algorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  );
  final key = await algorithm.deriveKeyFromPassword(
    password: password,
    nonce: salt,
  );
  return key.extractBytes();
}

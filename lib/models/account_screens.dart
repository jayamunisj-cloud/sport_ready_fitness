import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import 'welcome_screen.dart';

const profileBlue = Color(0xFF1763D6);
const profileBackground = Color(0xFFEAF2FF);
const _navy = Color(0xFF101D36);
const _darkBlue = Color(0xFF1046A2);
const _fieldBorder = Color(0xFFC9D8EF);
const _errorRed = Color(0xFFB91C1C);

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

Future<void> _showAccountPopup(
    BuildContext context,
    String title,
    String message,
    ) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(
        message,
        style: const TextStyle(fontSize: 16, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class _AccountBackground extends StatelessWidget {
  final Widget child;
  final bool showImage;

  const _AccountBackground({
    required this.child,
    this.showImage = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!showImage) return child;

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

  void _showProfile(AthleteProfile profile) {
    setState(() => _profile = profile);
  }

  Future<void> _editProfile(AthleteProfile profile) async {
    final updated = await Navigator.of(context).push<AthleteProfile>(
      MaterialPageRoute<AthleteProfile>(
        builder: (pageContext) => AccountFormScreen(
          createAccount: false,
          existingProfile: profile,
          onSubmit: (updated) => Navigator.of(pageContext).pop(updated),
        ),
      ),
    );

    if (!mounted || updated == null) return;
    _showProfile(updated);
  }

  Widget _profileDetail(IconData icon, String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: profileBlue),
      title: Text(label, style: const TextStyle(color: _navy)),
      subtitle: Text(
        value,
        style: const TextStyle(color: Color(0xFF475569)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null) {
      return AccountFormScreen(
        createAccount: false,
        onSubmit: _showProfile,
      );
    }

    final birthDate = profile.birthDate;
    final birthDateText = birthDate == null
        ? 'Not provided'
        : MaterialLocalizations.of(context).formatCompactDate(birthDate);

    final profileActionStyle = OutlinedButton.styleFrom(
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
                        gradient: const LinearGradient(
                          colors: [_darkBlue, profileBlue],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.favorite_border,
                            color: Colors.white,
                            size: 30,
                          ),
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
                        foregroundColor: Colors.white,
                        child: Icon(Icons.person_outline, size: 36),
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
                      style: profileActionStyle,
                      onPressed: () => _editProfile(profile),
                      child: const Text('Edit Profile'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: profileActionStyle,
                      onPressed: () => _showAccountPopup(
                        context,
                        'Change Password',
                        'Password changes are currently unavailable.',
                      ),
                      child: const Text('Change Password'),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      style: accountButtonStyle(),
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute<void>(
                            builder: (_) => const WelcomeScreen(),
                          ),
                              (_) => false,
                        );
                      },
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
  static const _inputStyle = TextStyle(color: _navy, fontSize: 16);

  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _password = TextEditingController();

  DateTime? _birthDate;
  bool _hidePassword = true;
  bool _submitting = false;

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
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? today,
      firstDate: DateTime(1900),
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

    if (!mounted || !field.mounted || selected == null) return;
    setState(() => _birthDate = selected);
    field.didChange(selected);
  }

  Future<void> _openSignUp() async {
    final profile = await Navigator.of(context).push<AthleteProfile>(
      MaterialPageRoute<AthleteProfile>(
        builder: (pageContext) => AccountFormScreen(
          createAccount: true,
          onSubmit: (profile) => Navigator.of(pageContext).pop(profile),
        ),
      ),
    );

    if (!mounted || profile == null) return;
    _formKey.currentState?.reset();
    _email.text = profile.email;
    _password.clear();
  }

  Future<void> _submit() async {
    if (_submitting) return;

    final valid = _formKey.currentState?.validate() == true;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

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
      final existing = widget.existingProfile;
      final creatingAccount = widget.createAccount;

      AthleteProfile? details;
      String? error;

      try {
        if (creatingAccount || existing != null) {
          final updated = AthleteProfile(
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            email: email,
            mobile: _mobile.text.trim(),
            birthDate: _birthDate,
          );

          error = existing == null
              ? await _accounts.register(updated, password)
              : await _accounts.updateProfile(existing.email, updated);

          if (error == null) details = updated;
        } else {
          details = await _accounts.signIn(email, password);
          if (details == null) {
            error = 'Please enter the correct email and the correct password.';
          }
        }
      } catch (_) {
        error = 'Could not access your account on this device. Please try again.';
      }

      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;

      if (error != null) {
        final title = creatingAccount
            ? 'Could not create account'
            : existing != null
            ? 'Could not save profile'
            : 'Sign-in failed';
        await _showAccountPopup(context, title, error);
        return;
      }

      if (details == null) return;

      if (creatingAccount) {
        await _showAccountPopup(
          context,
          'Account created',
          'Your account was saved on this device. You can now sign in.',
        );
      }

      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;

      final signedIn = !creatingAccount && existing == null;
      final messenger = signedIn ? ScaffoldMessenger.maybeOf(context) : null;
      final firstName = details.firstName;

      _password.clear();
      widget.onSubmit(details);

      if (messenger != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!messenger.mounted) return;

          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: Text('Welcome, $firstName!'),
              backgroundColor: _darkBlue,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _fieldDecoration(String label, {Widget? suffixIcon}) {
    final editing = widget.existingProfile != null;
    final corners = BorderRadius.circular(14);

    return InputDecoration(
      label: ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(label),
        ),
      ),
      labelStyle: const TextStyle(
        color: Color(0xFF26364D),
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: const TextStyle(
        color: _darkBlue,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
      errorStyle: TextStyle(
        color: editing ? _errorRed : Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      errorMaxLines: 3,
      border: OutlineInputBorder(borderRadius: corners),
      enabledBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: const BorderSide(color: _fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: const BorderSide(color: profileBlue, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: const BorderSide(color: _errorRed, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: corners,
        borderSide: const BorderSide(color: _errorRed, width: 2),
      ),
    );
  }

  Widget _textField(
      String label, {
        TextEditingController? controller,
        TextInputType? keyboardType,
        String? Function(String?)? validator,
        bool obscureText = false,
        Widget? suffixIcon,
        bool submitOnEnter = false,
      }) {
    final field = TextFormField(
      controller: controller,
      readOnly: _submitting,
      style: _inputStyle,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction:
      submitOnEnter ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: submitOnEnter ? (_) => _submit() : null,
      decoration: _fieldDecoration(label, suffixIcon: suffixIcon),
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

  Widget _birthDateField(bool signUp) {
    final selectedDate = _birthDate;

    return FormField<DateTime>(
      initialValue: selectedDate,
      validator: (value) =>
      signUp && value == null ? 'Select your date of birth.' : null,
      builder: (field) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _submitting ? null : () => _pickBirthDate(field),
        child: InputDecorator(
          isEmpty: selectedDate == null,
          decoration: _fieldDecoration(
            'Date of Birth',
            suffixIcon: const Icon(Icons.calendar_today),
          ).copyWith(errorText: field.errorText),
          child: Text(
            selectedDate == null
                ? ''
                : MaterialLocalizations.of(context)
                .formatCompactDate(selectedDate),
            style: _inputStyle,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signUp = widget.createAccount;
    final editing = widget.existingProfile != null;
    final showProfileFields = signUp || editing;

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
      body: _AccountBackground(
        showImage: !editing,
        child: SafeArea(
          top: !editing,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.disabled,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                showProfileFields ? 12 : 48,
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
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
                    const SizedBox(height: 12),
                    _textField(
                      'Last Name',
                      controller: _lastName,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Enter your last name.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  _textField(
                    'Email Address',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    submitOnEnter: !showProfileFields,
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
                    _textField(
                      'Mobile Number (Optional)',
                      controller: _mobile,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _birthDateField(signUp),
                  ],
                  if (!editing) ...[
                    const SizedBox(height: 12),
                    _textField(
                      'Password',
                      controller: _password,
                      obscureText: _hidePassword,
                      submitOnEnter: !signUp,
                      suffixIcon: IconButton(
                        tooltip: _hidePassword
                            ? 'Show password'
                            : 'Hide password',
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() => _hidePassword = !_hidePassword);
                        },
                      ),
                      validator: (value) {
                        final password = value ?? '';
                        if (password.isEmpty) {
                          return 'Enter your password.';
                        }
                        if (signUp && password.length < 8) {
                          return 'Enter at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                  ],
                  if (signUp) ...[
                    const SizedBox(height: 12),
                    _textField(
                      'Confirm Password',
                      obscureText: _hidePassword,
                      submitOnEnter: true,
                      validator: (value) {
                        if ((value ?? '').isEmpty) {
                          return 'Confirm your password.';
                        }
                        if (value != _password.text) {
                          return 'Passwords do not match.';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    style: accountButtonStyle(),
                    onPressed: _submitting ? null : _submit,
                    child: Text(buttonLabel),
                  ),
                  if (!editing)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE accounts (
            email TEXT PRIMARY KEY NOT NULL,
            first_name TEXT NOT NULL,
            last_name TEXT NOT NULL,
            mobile TEXT NOT NULL,
            birth_date TEXT,
            salt TEXT NOT NULL,
            password_hash TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Map<String, Object?> _profileValues(AthleteProfile profile) {
    return {
      'email': profile.email,
      'first_name': profile.firstName,
      'last_name': profile.lastName,
      'mobile': profile.mobile,
      'birth_date': profile.birthDate?.toIso8601String(),
    };
  }

  Future<String?> register(AthleteProfile profile, String password) async {
    final db = await _database();
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = await compute(_hashPassword, (password, salt));

    try {
      await db.insert(_table, {
        ..._profileValues(profile),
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

  Future<AthleteProfile?> signIn(String email, String password) async {
    final db = await _database();
    final rows = await db.query(
      _table,
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final row = rows.single;
    final salt = base64Decode(row['salt'] as String);
    final expected = base64Decode(row['password_hash'] as String);
    final actual = await compute(_hashPassword, (password, salt));

    if (expected.length != actual.length) return null;

    var difference = 0;
    for (var index = 0; index < actual.length; index++) {
      difference |= expected[index] ^ actual[index];
    }
    if (difference != 0) return null;

    final birthDate = row['birth_date'] as String?;

    return AthleteProfile(
      firstName: row['first_name'] as String,
      lastName: row['last_name'] as String,
      email: row['email'] as String,
      mobile: row['mobile'] as String,
      birthDate: birthDate == null ? null : DateTime.parse(birthDate),
    );
  }

  Future<String?> updateProfile(
      String previousEmail,
      AthleteProfile profile,
      ) async {
    final db = await _database();

    try {
      final changed = await db.update(
        _table,
        _profileValues(profile),
        where: 'email = ?',
        whereArgs: [previousEmail.trim().toLowerCase()],
      );

      return changed == 0 ? 'This account is no longer available.' : null;
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        return 'An account already uses this email.';
      }
      rethrow;
    }
  }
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
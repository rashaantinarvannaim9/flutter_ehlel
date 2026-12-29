import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' show FlutterQuillLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, AuthException, AuthRetryableFetchException, AuthState;

import 'l10n/app_localizations.dart';
import 'l10n/locale_provider.dart';
import 'phone_frame.dart';
import 'services/cloud.dart';
import 'services/story_links.dart';
import 'state/story_store.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';
import 'screens/main_scaffold.dart';
import 'screens/shared_story_screen.dart';
import 'widgets/common_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final cloud = await Cloud.start();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => StoryStore(prefs, cloud)),
      ],
      child: PhoneFrame(enabled: !_isPhone, child: const MyApp()),
    ),
  );
}

/// Жинхэнэ утсан дээр утасны хүрээ зурахгүй. Нээх үед нэг удаа шийднэ: дундуур нь солигдвол
/// нээлттэй дэлгэц хаагдана.
bool get _isPhone {
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  return view.physicalSize.shortestSide / view.devicePixelRatio < 500;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, LocaleProvider>(
      builder: (context, themeProvider, localeProvider, _) {
        return MaterialApp(
          title: 'DREAMINK',
          debugShowCheckedModeBanner: false,
          // Вэб дээр эгнээг хулганаар чирж гүйлгэх боломж
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            dragDevices: PointerDeviceKind.values.toSet(),
          ),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.materialThemeMode,
          locale: localeProvider.locale,
          supportedLocales: L10n.supportedLocales,
          localizationsDelegates: const [
            L10n.delegate,
            FlutterQuillLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const AuthWrapper(),
        );
      },
    );
  }
}

/// Wrapper that handles auth flow and routes to appropriate screen
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  late final StoryStore _store = context.read<StoryStore>();
  late final Cloud? _cloud = _store.cloud;
  StreamSubscription<AuthState>? _authChanges;
  bool _isAuthenticated = false;
  bool _isRecovering = false;

  /// Холбоосоор ирсэн зохиол. Нэвтэрсний дараа ч нээгдэнэ, гарахад мартагдана.
  String? _sharedId = openedStoryId;
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    final cloud = _cloud;
    if (cloud == null) {
      _checkAuthStatus();
      return;
    }
    if (cloud.userId case final uid?) _enter(uid);
    _authChanges = cloud.authChanges.listen(
      (state) {
        final uid = state.session?.user.id;
        if (state.event == AuthChangeEvent.passwordRecovery) {
          setState(() => _isRecovering = true);
        }
        if (uid != null) {
          _enter(uid);
        } else if (state.event == AuthChangeEvent.signedOut) {
          _leave();
        }
      },
      // Жишээ нь и-мэйл дэх холбоосын хугацаа дууссан
      onError: (Object error) {
        debugPrint('Нэвтрэлтийн алдаа: $error');
        // Сүлжээний түр алдааг Supabase өөрөө дахин оролддог.
        if (error is AuthException && error is! AuthRetryableFetchException && mounted) {
          showMessage(context, context.tr('auth_link_failed'));
        }
      },
    );
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    super.dispose();
  }

  void _enter(String uid) {
    unawaited(_store.openAccount(uid));
    if (!_isAuthenticated) setState(() => _isAuthenticated = true);
  }

  void _leave() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _store.closeAccount();
    setState(() {
      _isAuthenticated = false;
      _isRecovering = false;
      _sharedId = null;
    });
  }

  Future<void> _checkAuthStatus() async {
    // In demo mode, we'll check if user has completed onboarding
    final prefs = await SharedPreferences.getInstance();
    final hasCompletedOnboarding = prefs.getBool('has_completed_onboarding') ?? false;

    if (hasCompletedOnboarding && mounted) {
      setState(() {
        _isAuthenticated = true;
      });
    }
  }

  Future<void> _signOut() async {
    final cloud = _cloud;
    if (cloud != null) {
      // Дуусаагүй засвараа илгээгээд гарна. Сүлжээгүй бол энэ төхөөрөмж дээр үлдэнэ.
      await _store.sendNow().timeout(const Duration(seconds: 5), onTimeout: () {});
      await cloud.signOut();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_onboarding', false);
    if (mounted) setState(() => _isAuthenticated = false);
  }

  void _onAuthComplete(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_onboarding', true);
    if (!mounted) return;
    await _store.setUserName(name);
    if (!mounted) return;

    setState(() {
      _isAuthenticated = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isRecovering) {
      return NewPasswordPage(onDone: () => setState(() => _isRecovering = false));
    }
    if (_isAuthenticated) {
      return MainScaffold(key: ValueKey(_cloud?.userId), onSignOut: _signOut, storyId: _sharedId);
    }
    if (_sharedId case final id? when !_joining) {
      return SharedStoryScreen(storyId: id, onJoin: () => setState(() => _joining = true));
    }
    return AuthPage(onAuthComplete: _onAuthComplete);
  }
}

/// Нууц үг сэргээх и-мэйлийн холбоосоор орж ирэхэд
class NewPasswordPage extends StatefulWidget {
  const NewPasswordPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<NewPasswordPage> createState() => _NewPasswordPageState();
}

class _NewPasswordPageState extends State<NewPasswordPage> {
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < 6) {
      showMessage(context, context.tr('password_short'));
      return;
    }
    setState(() => _busy = true);
    try {
      await context.read<StoryStore>().cloud!.setPassword(_password.text);
      if (!mounted) return;
      showMessage(context, context.tr('password_changed'));
      widget.onDone();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, context.tr(authErrorKey(error)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('new_password'), style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 20),
            TextField(
              controller: _password,
              obscureText: true,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(hintText: context.tr('enter_password')),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _busy ? null : _save, child: Text(context.tr('save'))),
          ],
        ),
      ),
    ),
  );
}

/// Supabase-ийн алдааг хэрэглэгчид ойлгомжтой мессежийн түлхүүр болгоно.
String authErrorKey(Object error) => switch (error is AuthException ? error.code : null) {
  'invalid_credentials' => 'auth_wrong',
  'email_not_confirmed' => 'auth_unconfirmed',
  'user_already_exists' || 'email_exists' => 'auth_exists',
  'weak_password' => 'auth_weak',
  'same_password' => 'auth_same_password',
  'email_address_invalid' || 'validation_failed' => 'email_invalid',
  'over_email_send_rate_limit' || 'over_request_rate_limit' => 'auth_rate',
  _ => 'auth_failed',
};

// AuthPage, GenreSelectionPage, and other existing pages remain unchanged
// They are kept below for the auth flow

class AuthPage extends StatefulWidget {
  final ValueChanged<String> onAuthComplete;

  const AuthPage({super.key, required this.onAuthComplete});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showErrorMessage(String message) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: colors.onError)),
        backgroundColor: colors.error,
      ),
    );
  }

  /// Амжилттай нэвтэрвэл AuthWrapper өөрөө дараагийн дэлгэцийг нээнэ.
  Future<void> _submitToCloud(Cloud cloud) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    try {
      if (!_isSignUp) {
        await cloud.signIn(email: email, password: password);
        return;
      }
      final signedIn = await cloud.signUp(
        email: email,
        password: password,
        name: _nameController.text.trim(),
      );
      if (!signedIn && mounted) {
        setState(() => _isSignUp = false);
        await _showNotice('confirm_title', 'confirm_body');
      }
    } catch (error) {
      debugPrint('Нэвтэрч чадсангүй: $error');
      if (mounted) _showErrorMessage(context.tr(authErrorKey(error)));
    }
  }

  Future<void> _forgotPassword(Cloud cloud) async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      _showErrorMessage(context.tr('reset_needs_email'));
      return;
    }
    try {
      await cloud.sendPasswordReset(email);
      if (mounted) await _showNotice('reset_title', 'reset_body');
    } catch (error) {
      if (mounted) _showErrorMessage(context.tr(authErrorKey(error)));
    }
  }

  Future<void> _showNotice(String title, String body) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr(title)),
      content: Text(context.tr(body)),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('ok'))),
      ],
    ),
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final cloud = context.read<StoryStore>().cloud;
      if (cloud != null) {
        await _submitToCloud(cloud);
        return;
      }
      // Demo/local auth mode (no Supabase).
      final enteredName = _nameController.text.trim();
      final email = _emailController.text.trim();
      final name = enteredName.isNotEmpty
          ? enteredName
          : (email.contains('@') ? email.split('@').first : 'Reader');

      if (!mounted) return;
      widget.onAuthComplete(name);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cloud = context.read<StoryStore>().cloud;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 34, 26, 30),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: DreaminkLogo(width: 150, height: 128)),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: const _LanguageToggle(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('welcome_title'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.onSurface,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('welcome_subtitle'),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.6),
                          height: 1.45,
                        ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colors.secondary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _ModeButton(
                          label: context.tr('sign_up'),
                          selected: _isSignUp,
                          onPressed: () => setState(() => _isSignUp = true),
                        ),
                        _ModeButton(
                          label: context.tr('sign_in'),
                          selected: !_isSignUp,
                          onPressed: () => setState(() => _isSignUp = false),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isSignUp) ...[
                          _FieldLabel(label: context.tr('name')),
                          TextFormField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: context.tr('your_name'),
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                            validator: (value) {
                              if (_isSignUp &&
                                  (value == null || value.trim().isEmpty)) {
                                return context.tr('name_required');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        _FieldLabel(label: context.tr('email')),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'name@example.com',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            if (email.isEmpty || !email.contains('@')) {
                              return context.tr('email_invalid');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _FieldLabel(label: context.tr('password')),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            hintText: context.tr('enter_password'),
                            prefixIcon: const Icon(Icons.lock_outline),
                          ),
                          validator: (value) {
                            final pwd = value ?? '';
                            if (pwd.length < 6) {
                              return context.tr('password_short');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: _isLoading ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: colors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isSignUp ? context.tr('sign_up') : context.tr('sign_in'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (cloud != null && !_isSignUp) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => _forgotPassword(cloud),
                      child: Text(context.tr('forgot_password')),
                    ),
                  ],
                  // Google, Apple нэвтрэлт серверт тохируулагдаагүй тул нуув.
                  if (cloud == null) ...[
                    const SizedBox(height: 22),
                    const _OrDivider(),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () => _showErrorMessage(context.tr('demo_google')),
                      icon: const _GoogleMark(),
                      label: Text(context.tr('google_continue')),
                      style: _socialButtonStyle(),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showErrorMessage(context.tr('demo_apple')),
                      icon: const Icon(Icons.phone_iphone, size: 20),
                      label: Text(context.tr('apple_continue')),
                      style: _socialButtonStyle(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    context.tr('terms_text'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.5),
                          height: 1.5,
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

  ButtonStyle _socialButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      side: BorderSide(color: Theme.of(context).colorScheme.outline),
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: selected
              ? colors.onSurface
              : colors.onSurface.withValues(alpha: 0.6),
          backgroundColor: selected ? colors.surface : Colors.transparent,
          elevation: selected ? 1 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(child: Divider(color: colors.outline)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(context.tr('or'),
              style: TextStyle(color: colors.onSurface.withValues(alpha: 0.5))),
        ),
        Expanded(child: Divider(color: colors.outline)),
      ],
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LocaleProvider>();
    final isMn = provider.language == AppLanguage.mn;
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LangChip(
            label: 'EN',
            selected: !isMn,
            onTap: () => provider.setLanguage(AppLanguage.en),
          ),
          _LangChip(
            label: 'MN',
            selected: isMn,
            onTap: () => provider.setLanguage(AppLanguage.mn),
          ),
        ],
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  const _LangChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? colors.onPrimary : colors.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'G',
      style: TextStyle(
        color: Color(0xFF4285F4),
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

// GenreSelectionPage - kept for onboarding flow
class GenreSelectionPage extends StatefulWidget {
  const GenreSelectionPage({super.key, required this.name});

  final String name;

  @override
  State<GenreSelectionPage> createState() => _GenreSelectionPageState();
}

class _GenreSelectionPageState extends State<GenreSelectionPage> {
  static const _genres = [
    'Fantasy',
    'Romance',
    'Sci-Fi',
    'Mystery',
    'Thriller',
    'Historical Fiction',
    'Literary Fiction',
    'Self-Help',
    'Horror',
    'Young Adult',
    'Non-Fiction',
    'Fantasy',
    'Romance',
    'Sci-Fi',
    'Mystery',
    'Thriller',
  ];

  final Set<String> _selectedGenres = {};

  void _continue() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MainScaffold(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 34, 24, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 29,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    context.tr('genre_prompt_title'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          color: colors.onSurface,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.tr('genre_prompt_subtitle'),
                    style: const TextStyle(height: 1.5),
                  ),
                  const SizedBox(height: 26),
                  Wrap(
                    spacing: 9,
                    runSpacing: 10,
                    children: _genres.map((genre) {
                      final selected = _selectedGenres.contains(genre);
                      return FilterChip(
                        label: Text(context.l10n.genre(genre)),
                        selected: selected,
                        showCheckmark: true,
                        onSelected: (value) {
                          setState(() {
                            if (value) {
                              _selectedGenres.add(genre);
                            } else {
                              _selectedGenres.remove(genre);
                            }
                          });
                        },
                        selectedColor: colors.primary.withValues(alpha: 0.2),
                        checkmarkColor: colors.primary,
                        side: BorderSide(
                          color: selected
                              ? colors.primary
                              : Theme.of(context).colorScheme.outline,
                        ),
                        labelStyle: TextStyle(
                          color: selected
                              ? colors.primary
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        backgroundColor: colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: _selectedGenres.isEmpty ? null : _continue,
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        context.tr('continue'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _continue,
                    child: Text(context.tr('skip_for_now')),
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

// Story model for existing pages
class Story {
  const Story({
    required this.title,
    required this.body,
    required this.author,
    this.genre = 'Literary Fiction',
  });

  final String title;
  final String body;
  final String author;
  final String genre;
}
// lib/pages/auth_pages/register_page.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart'; // ✅ Добавляем
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> with SingleTickerProviderStateMixin {
  // 🍎 AKORTMEDIA ЦВЕТА
  static const Color _iosSystemBlue = Color(0xFF007AFF);
  static const Color _iosSystemGreen = Color(0xFF34C759);
  static const Color _iosSystemRed = Color(0xFFFF3B30);
  static const Color _iosSystemOrange = Color(0xFFFF9500);
  static const Color _iosSystemPurple = Color(0xFF5856D6);
  static const Color _iosSystemGray = Color(0xFF8E8E93);
  static const Color _iosSystemGray2 = Color(0xFFAEAEB2);
  static const Color _iosSystemGray6 = Color(0xFFF2F2F7);

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();

    // Заполняем тестовыми данными
    _usernameController.text = 'testuser';
    _emailController.text = 'test@example.com';
    _passwordController.text = 'Test123!';
    _confirmPasswordController.text = 'Test123!';
    _firstNameController.text = 'Игорь';
    _lastNameController.text = 'Бумажный';
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    HapticFeedback.selectionClick();

    final authProvider = context.read<AuthProvider>();

    try {
      final result = await authProvider.register(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: _phoneController.text.trim(),
      );

      if (result['success'] == true) {
        print('✅ Registration successful via AuthProvider');

        // Анимация успеха
        _showSuccessAnimation();

        // Ждем немного для анимации
        await Future.delayed(const Duration(milliseconds: 800));

        // ✅ Используем GoRouter для перехода на главную
        if (mounted) {
          context.go('/');
        }
      } else {
        // Ошибка уже обработана в AuthProvider
        HapticFeedback.heavyImpact();
      }

    } catch (e) {
      print('❌ Registration error: $e');
      HapticFeedback.heavyImpact();
    }
  }

  void _showSuccessAnimation() {
    HapticFeedback.lightImpact();
  }

  void _navigateToLogin() {
    HapticFeedback.selectionClick();
    // ✅ Используем GoRouter для перехода назад или на логин
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  Widget _buildBackgroundGradient(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            CupertinoColors.systemBackground.resolveFrom(context).withOpacity(0.1),
            CupertinoColors.secondarySystemBackground.resolveFrom(context).withOpacity(0.3),
            CupertinoColors.systemBackground.resolveFrom(context),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }

  Widget _buildFloatingElements() {
    return Positioned.fill(
      child: CustomPaint(
        painter: _FloatingDotsPainter(),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_iosSystemBlue, _iosSystemPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _iosSystemBlue.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          CupertinoIcons.person_add_solid,
          size: 40,
          color: CupertinoColors.white,
        ),
      ),
    );
  }

  Widget _buildErrorWidget(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.hasError) return const SizedBox.shrink();

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _iosSystemRed.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _iosSystemRed.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                color: _iosSystemRed,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ошибка регистрации',
                      style: TextStyle(
                        color: _iosSystemRed,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      authProvider.error?.message ?? 'Неизвестная ошибка',
                      style: TextStyle(
                        color: _iosSystemRed.withOpacity(0.8),
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minSize: 0,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  authProvider.clearError();
                },
                child: Icon(
                  CupertinoIcons.xmark_circle_fill,
                  color: _iosSystemRed.withOpacity(0.7),
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUsernameField() {
    return Container(
        decoration: BoxDecoration(
          color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: CupertinoColors.separator.resolveFrom(context),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 16),
              child: Icon(
                CupertinoIcons.at,
                size: 20,
                color: CupertinoColors.secondaryLabel,
              ),
            ),
            Expanded(
              child: CupertinoTextField(
                controller: _usernameController,
                placeholder: 'Имя пользователя',
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: null,
                style: TextStyle(
                  color: CupertinoColors.label.resolveFrom(context),
                  fontSize: 16,
                ),
                cursorColor: _iosSystemBlue,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              ),
            ),
          ],
        )
    );
  }

  Widget _buildEmailField() {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CupertinoColors.separator.resolveFrom(context),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Icon(
              CupertinoIcons.mail,
              size: 20,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: _emailController,
              placeholder: 'Email',
              keyboardType: TextInputType.emailAddress,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              decoration: null,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 16,
              ),
              cursorColor: _iosSystemBlue,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CupertinoColors.separator.resolveFrom(context),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Icon(
              CupertinoIcons.lock,
              size: 20,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: _passwordController,
              placeholder: 'Пароль',
              obscureText: _obscurePassword,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              decoration: null,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 16,
              ),
              cursorColor: _iosSystemBlue,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            minSize: 0,
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _obscurePassword = !_obscurePassword);
            },
            child: Icon(
              _obscurePassword
                  ? CupertinoIcons.eye
                  : CupertinoIcons.eye_slash,
              size: 20,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CupertinoColors.separator.resolveFrom(context),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Icon(
              CupertinoIcons.lock_shield,
              size: 20,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: _confirmPasswordController,
              placeholder: 'Подтвердите пароль',
              obscureText: _obscureConfirmPassword,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              decoration: null,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 16,
              ),
              cursorColor: _iosSystemBlue,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _register(),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            minSize: 0,
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
            },
            child: Icon(
              _obscureConfirmPassword
                  ? CupertinoIcons.eye
                  : CupertinoIcons.eye_slash,
              size: 20,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameField() {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CupertinoColors.separator.resolveFrom(context),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Icon(
              CupertinoIcons.person,
              size: 20,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: _firstNameController,
              placeholder: 'Имя',
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              decoration: null,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 16,
              ),
              cursorColor: _iosSystemBlue,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLastNameField() {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CupertinoColors.separator.resolveFrom(context),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Icon(
              CupertinoIcons.person_2,
              size: 20,
              color: CupertinoColors.secondaryLabel,
            ),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: _lastNameController,
              placeholder: 'Фамилия',
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              decoration: null,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
                fontSize: 16,
              ),
              cursorColor: _iosSystemBlue,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestDataCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.info_circle_fill,
                color: _iosSystemBlue,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Тестовые данные:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Имя пользователя: testuser\nEmail: test@example.com\nПароль: Test123!\nИмя: Игорь\nФамилия: Бумажный',
            style: TextStyle(
              fontSize: 13,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeDesktop = screenWidth > 1200;

    return Stack(
      children: [
        _buildBackgroundGradient(context),
        _buildFloatingElements(),
        Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  constraints: BoxConstraints(maxWidth: isLargeDesktop ? 500 : 400),
                  margin: const EdgeInsets.all(20),
                  child: Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: CupertinoColors.systemBackground.resolveFrom(context),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: CupertinoColors.separator.resolveFrom(context),
                          width: 0.5,
                        ),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildLogo(),
                            const SizedBox(height: 24),
                            Text(
                              'Создание аккаунта',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: CupertinoColors.label.resolveFrom(context),
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Присоединяйтесь к сообществу AKORTMEDIA',
                              style: TextStyle(
                                fontSize: 16,
                                color: CupertinoColors.secondaryLabel.resolveFrom(context),
                              ),
                            ),
                            const SizedBox(height: 40),

                            _buildUsernameField(),
                            const SizedBox(height: 20),
                            _buildEmailField(),
                            const SizedBox(height: 20),
                            _buildPasswordField(),
                            const SizedBox(height: 20),
                            _buildConfirmPasswordField(),
                            const SizedBox(height: 20),
                            _buildNameField(),
                            const SizedBox(height: 20),
                            _buildLastNameField(),

                            _buildErrorWidget(context),
                            const SizedBox(height: 24),

                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: authProvider.isLoading
                                  ? CupertinoButton(
                                onPressed: null,
                                color: _iosSystemBlue,
                                borderRadius: BorderRadius.circular(12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CupertinoActivityIndicator(
                                      radius: 12,
                                      color: CupertinoColors.white,
                                    ),
                                    const SizedBox(width: 12),
                                    const Text(
                                      'Регистрация...',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: CupertinoColors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                                  : CupertinoButton(
                                onPressed: _register,
                                color: _iosSystemBlue,
                                borderRadius: BorderRadius.circular(12),
                                child: const Text(
                                  'Зарегистрироваться',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: CupertinoColors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Уже есть аккаунт?',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: _navigateToLogin,
                                  child: Text(
                                    'Войти',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: _iosSystemBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),

                            _buildTestDataCard(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Stack(
      children: [
        _buildBackgroundGradient(context),
        _buildFloatingElements(),
        SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLogo(),
                    const SizedBox(height: 24),
                    Text(
                      'Создание аккаунта',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: CupertinoColors.label.resolveFrom(context),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Присоединяйтесь к AKORTMEDIA',
                      style: TextStyle(
                        fontSize: 15,
                        color: CupertinoColors.secondaryLabel.resolveFrom(context),
                      ),
                    ),
                    const SizedBox(height: 40),

                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _buildUsernameField(),
                          const SizedBox(height: 16),
                          _buildEmailField(),
                          const SizedBox(height: 16),
                          _buildPasswordField(),
                          const SizedBox(height: 16),
                          _buildConfirmPasswordField(),
                          const SizedBox(height: 16),
                          _buildNameField(),
                          const SizedBox(height: 16),
                          _buildLastNameField(),

                          _buildErrorWidget(context),
                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: authProvider.isLoading
                                ? CupertinoButton(
                              onPressed: null,
                              color: _iosSystemBlue,
                              borderRadius: BorderRadius.circular(12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CupertinoActivityIndicator(
                                    radius: 10,
                                    color: CupertinoColors.white,
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'Регистрация...',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.white,
                                    ),
                                  ),
                                ],
                              ),
                            )
                                : CupertinoButton(
                              onPressed: _register,
                              color: _iosSystemBlue,
                              borderRadius: BorderRadius.circular(12),
                              child: const Text(
                                'Зарегистрироваться',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Уже есть аккаунт?',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                                ),
                              ),
                              const SizedBox(width: 8),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: _navigateToLogin,
                                child: Text(
                                  'Войти',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _iosSystemBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),

                          _buildTestDataCard(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 768;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemBackground.resolveFrom(context),
      child: isDesktop ? _buildDesktopLayout(context) : _buildMobileLayout(context),
    );
  }
}

class _FloatingDotsPainter extends CustomPainter {
  final Paint _dotPaint = Paint()..color = CupertinoColors.systemBlue.withOpacity(0.1);

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(42);

    for (int i = 0; i < 20; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = random.nextDouble() * 3 + 1;

      canvas.drawCircle(
        Offset(x, y),
        radius,
        _dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
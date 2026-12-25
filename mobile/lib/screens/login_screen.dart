import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../theme/ledger_theme.dart';

/// Organisation sign-in screen matching the green / black / white Swiss design.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final AuthController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _orgCodeController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  static final RegExp _emailPattern = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$",
  );

  @override
  void dispose() {
    _orgCodeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    widget.controller.clearError();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    await widget.controller.login(
      organisationCode: _orgCodeController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  InputDecoration _underlineDecoration(
    String hint, {
    Widget? suffixIcon,
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      errorMaxLines: 2,
      hintStyle: const TextStyle(
        fontFamily: LedgerFonts.mono,
        fontSize: 15,
        color: LedgerColors.hintInk,
      ),
      filled: false,
      contentPadding: const EdgeInsets.only(top: 10, bottom: 12),
      border: const UnderlineInputBorder(
        borderSide: BorderSide(color: LedgerColors.ink, width: 1.5),
      ),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: LedgerColors.ink, width: 1.5),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: LedgerColors.ink, width: 2.0),
      ),
      errorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: LedgerColors.destructive, width: 1.5),
      ),
      focusedErrorBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: LedgerColors.destructive, width: 2.0),
      ),
      errorStyle: const TextStyle(
        fontFamily: LedgerFonts.mono,
        fontSize: 11.5,
        color: LedgerColors.destructive,
      ),
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LedgerColors.surface,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final isSubmitting = widget.controller.isSubmitting;
            final errorMessage = widget.controller.errorMessage;
            final fieldErrors = widget.controller.fieldErrors;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 480;

                return Center(
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 480),
                    decoration: isWide
                        ? const BoxDecoration(
                            color: LedgerColors.surface,
                            border: Border.symmetric(
                              vertical: BorderSide(color: LedgerColors.hairline),
                            ),
                          )
                        : const BoxDecoration(color: LedgerColors.surface),
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: IntrinsicHeight(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                color: LedgerColors.veteranFill,
                                padding: const EdgeInsets.fromLTRB(24, 34, 24, 32),
                                child: const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'TENURE LEDGER',
                                      style: TextStyle(
                                        fontFamily: LedgerFonts.mono,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.0,
                                        color: LedgerColors.surface,
                                      ),
                                    ),
                                    SizedBox(height: 36),
                                    Text(
                                      'Sign in to your\norganisation.',
                                      style: TextStyle(
                                        fontFamily: LedgerFonts.display,
                                        fontSize: 38,
                                        fontWeight: FontWeight.w800,
                                        height: 1.04,
                                        letterSpacing: -0.9,
                                        color: LedgerColors.surface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: double.infinity,
                                color: LedgerColors.ink,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 11,
                                ),
                                child: const Text(
                                  'EVERY YEAR OF SERVICE, ON RECORD',
                                  style: TextStyle(
                                    fontFamily: LedgerFonts.mono,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.7,
                                    color: LedgerColors.surface,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        if (errorMessage != null && fieldErrors.isEmpty) ...[
                                          Container(
                                            key: const Key('login_error_banner'),
                                            margin: const EdgeInsets.only(bottom: 22),
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: LedgerColors.destructiveBg,
                                              border: Border.all(
                                                color: LedgerColors.destructive,
                                                width: 1.2,
                                              ),
                                            ),
                                            child: Text(
                                              errorMessage,
                                              style: const TextStyle(
                                                fontFamily: LedgerFonts.mono,
                                                fontSize: 12.5,
                                                color: LedgerColors.destructive,
                                              ),
                                            ),
                                          ),
                                        ],
                                        const _FieldLabel('ORGANISATION CODE'),
                                        TextFormField(
                                          key: const Key('login_org_code_field'),
                                          controller: _orgCodeController,
                                          enabled: !isSubmitting,
                                          textInputAction: TextInputAction.next,
                                          style: const TextStyle(
                                            fontFamily: LedgerFonts.mono,
                                            fontSize: 15,
                                            color: LedgerColors.ink,
                                          ),
                                          decoration: _underlineDecoration(
                                            'demo-org',
                                            errorText: fieldErrors['organisation_code'],
                                          ),
                                          onChanged: (_) => widget.controller.clearFieldError('organisation_code'),
                                          validator: (value) {
                                            if ((value ?? '').trim().isEmpty) {
                                              return 'Organisation code is required.';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 28),
                                        const _FieldLabel('WORK EMAIL'),
                                        TextFormField(
                                          key: const Key('login_email_field'),
                                          controller: _emailController,
                                          enabled: !isSubmitting,
                                          keyboardType: TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          style: const TextStyle(
                                            fontFamily: LedgerFonts.mono,
                                            fontSize: 15,
                                            color: LedgerColors.ink,
                                          ),
                                          decoration: _underlineDecoration(
                                            'admin@demo.example',
                                            errorText: fieldErrors['email'],
                                          ),
                                          onChanged: (_) => widget.controller.clearFieldError('email'),
                                          validator: (value) {
                                            final trimmed = (value ?? '').trim();
                                            if (trimmed.isEmpty) {
                                              return 'Work email is required.';
                                            }
                                            if (!_emailPattern.hasMatch(trimmed)) {
                                              return 'Enter a valid email address.';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 28),
                                        const _FieldLabel('PASSWORD'),
                                        TextFormField(
                                          key: const Key('login_password_field'),
                                          controller: _passwordController,
                                          enabled: !isSubmitting,
                                          obscureText: _obscurePassword,
                                          textInputAction: TextInputAction.done,
                                          onFieldSubmitted: (_) => _handleSubmit(),
                                          style: const TextStyle(
                                            fontFamily: LedgerFonts.mono,
                                            fontSize: 15,
                                            color: LedgerColors.ink,
                                          ),
                                          decoration: _underlineDecoration(
                                            '••••••••',
                                            errorText: fieldErrors['password'],
                                            suffixIcon: IconButton(
                                              tooltip: _obscurePassword
                                                  ? 'Show password'
                                                  : 'Hide password',
                                              icon: Icon(
                                                _obscurePassword
                                                    ? Icons.visibility_outlined
                                                    : Icons.visibility_off_outlined,
                                                size: 18,
                                                color: LedgerColors.secondaryInk,
                                              ),
                                              onPressed: () => setState(
                                                () => _obscurePassword = !_obscurePassword,
                                              ),
                                            ),
                                          ),
                                          onChanged: (_) => widget.controller.clearFieldError('password'),
                                          validator: (value) {
                                            if ((value ?? '').isEmpty) {
                                              return 'Password is required.';
                                            }
                                            return null;
                                          },
                                        ),
                                        const Spacer(),
                                        const SizedBox(height: 36),
                                        SizedBox(
                                          height: 54,
                                          child: ElevatedButton(
                                            key: const Key('login_submit_button'),
                                            onPressed: isSubmitting ? null : _handleSubmit,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: LedgerColors.ink,
                                              disabledBackgroundColor: LedgerColors.ink,
                                              foregroundColor: LedgerColors.surface,
                                              elevation: 0,
                                              shape: const RoundedRectangleBorder(),
                                              textStyle: const TextStyle(
                                                fontFamily: LedgerFonts.display,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            child: isSubmitting
                                                ? const SizedBox(
                                                    width: 20,
                                                    height: 20,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2.2,
                                                      color: LedgerColors.surface,
                                                    ),
                                                  )
                                                : const Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text('Sign in'),
                                                      SizedBox(width: 8),
                                                      Icon(Icons.arrow_forward, size: 18),
                                                    ],
                                                  ),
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
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: LedgerFonts.mono,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: LedgerColors.ink,
      ),
    );
  }
}

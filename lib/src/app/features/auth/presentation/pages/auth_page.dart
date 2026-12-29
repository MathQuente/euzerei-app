import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/open_site.dart';
import '../../domain/dtos/login_params.dart';
import '../../domain/dtos/register_params.dart';
import '../../domain/validators/login_params_validators.dart';
import '../../domain/validators/register_params_validators.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/session_cubit.dart';
import '../widgets/auth_widgets.dart';

/// Entrar e criar conta, com as mesmas abas do site.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.openLink = openSite});

  final Future<bool> Function(String path) openLink;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this)..addListener(_onTab);
  final _loginForm = GlobalKey<FormState>();
  final _signUpForm = GlobalKey<FormState>();
  final _login = LoginParams.empty();
  final _register = RegisterParams.empty();
  final _loginValidator = LoginParamsValidators();
  final _registerValidator = RegisterParamsValidators();
  late final _terms = TapGestureRecognizer()
    ..onTap = () => widget.openLink('/termos');
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => widget.openLink('/privacidade');
  String? _termsNotice;
  bool _termsMissing = false;
  bool _showPassword = false;
  int _tab = 0;

  void _onTab() {
    if (_tabs.index != _tab) setState(() => _tab = _tabs.index);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  AuthBloc get _bloc => context.read<AuthBloc>();

  void _submitLogin() {
    if (!_loginForm.currentState!.validate()) return;
    _bloc.add(AuthLoginRequested(_login));
  }

  void _submitRegister() {
    final valid = _signUpForm.currentState!.validate();
    setState(() => _termsMissing = !_register.acceptedTerms);
    if (!valid || _termsMissing) return;
    _bloc.add(AuthRegisterRequested(_register));
  }

  void _onState(BuildContext context, AuthState state) {
    switch (state) {
      case AuthSignedIn(:final user):
        context.read<SessionCubit>().signedIn(user);
      case AuthRegistrationSent(:final email):
        context.push('/confira', extra: email).then((backToLogin) {
          if (backToLogin == true) _tabs.animateTo(0);
        });
      case AuthTermsRequired(:final message):
        setState(() => _termsNotice = message);
        _tabs.animateTo(1);
      case AuthWrongCredentials() || AuthSuspended():
        break;
      case AuthFailure(:final message):
        showNotice(context, message);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: _onState,
      builder: (context, state) {
        final session = context.watch<SessionCubit>().state;
        final notice = session is SessionSignedOut ? session : null;
        final suspended = state is AuthSuspended
            ? state.message
            : (notice?.isError ?? false)
                ? notice!.notice
                : null;
        return AuthScaffold(
          children: [
            TabBar(
              controller: _tabs,
              dividerColor: AppColors.border,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textMuted,
              indicatorColor: AppColors.primary,
              tabs: const [Tab(text: 'ENTRAR'), Tab(text: 'CRIAR CONTA')],
            ),
            const Gap(16),
            if (state is AuthLoading && state.provider == null)
              const SlowNotice(),
            if (suspended != null)
              NoticeBanner(
                suspended,
                isError: true,
                action: TextButton(
                  onPressed: () => widget.openLink('/contato'),
                  child: const Text('Fale com o suporte'),
                ),
              )
            else if (notice?.notice != null)
              NoticeBanner(notice!.notice!),
            if (_tab == 1 && _termsNotice != null)
              NoticeBanner(_termsNotice!, isError: true),
            if (_tab == 0) _buildLogin(state) else _buildSignUp(state),
          ],
        );
      },
    );
  }

  Widget _emailField(
    String? Function([String?]) validator,
    ValueChanged<String> onChanged, {
    bool highlight = false,
    String? initialValue,
  }) {
    return LabeledField(
        label: 'E-mail',
        child: TextFormField(
          key: const ValueKey('email'),
          initialValue: initialValue,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          validator: validator,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: 'seu@email.com',
            enabledBorder: wrongBorder(highlight),
            focusedBorder: wrongBorder(highlight),
            prefixIcon: const Icon(Icons.mail_outline),
          ),
        ));
  }

  Widget _passwordField(
    String? Function([String?]) validator,
    ValueChanged<String> onChanged,
    VoidCallback onDone, {
    bool highlight = false,
    String? initialValue,
  }) {
    return LabeledField(
        label: 'Senha',
        child: TextFormField(
          key: const ValueKey('password'),
          initialValue: initialValue,
          obscureText: !_showPassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: (_) => onDone(),
          decoration: InputDecoration(
            hintText: '••••••••',
            enabledBorder: wrongBorder(highlight),
            focusedBorder: wrongBorder(highlight),
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              tooltip: _showPassword ? 'Ocultar senha' : 'Mostrar senha',
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword ? Icons.visibility_off : Icons.visibility,
              ),
            ),
          ),
        ));
  }

  Widget _buildLogin(AuthState state) {
    final busy = state is AuthLoading;
    final wrong = state is AuthWrongCredentials ? state.message : null;
    return Form(
      key: _loginForm,
      child: AutofillGroup(
        child: Column(
          key: const ValueKey('login'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _emailField(
              _loginValidator.byField(_login, 'email'),
              (value) {
                _login.setEmail(value);
                _bloc.add(const AuthEdited());
              },
              highlight: wrong != null,
              initialValue: _login.email,
            ),
            const Gap(12),
            _passwordField(
              _loginValidator.byField(_login, 'password'),
              (value) {
                _login.setPassword(value);
                _bloc.add(const AuthEdited());
              },
              _submitLogin,
              highlight: wrong != null,
              initialValue: _login.password,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: busy ? null : () => context.push('/esqueci'),
                child: const Text('Esqueceu a senha?'),
              ),
            ),
            if (wrong != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  wrong,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
              const Gap(12),
            ],
            SubmitButton(
              label: 'Entrar',
              busy: busy && state.provider == null,
              onPressed: busy ? null : _submitLogin,
            ),
            const Gap(16),
            const OrDivider(),
            const Gap(16),
            ProviderButtons(
              busy: busy ? state.provider : null,
              locked: busy,
              onPressed: (provider) => _bloc.add(
                AuthProviderRequested(provider, acceptedTerms: false),
              ),
            ),
            const Gap(8),
            TextButton(
              onPressed:
                  busy ? null : context.read<SessionCubit>().continueAsGuest,
              child: const Text('Continuar sem conta'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignUp(AuthState state) {
    final busy = state is AuthLoading;
    final accepted = _register.acceptedTerms;
    const link = TextStyle(
      color: AppColors.link,
      decoration: TextDecoration.underline,
    );
    return Form(
      key: _signUpForm,
      child: AutofillGroup(
        child: Column(
          key: const ValueKey('signup'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _emailField(
              _registerValidator.byField(_register, 'email'),
              _register.setEmail,
              initialValue: _register.email,
            ),
            const Gap(12),
            _passwordField(
              _registerValidator.byField(_register, 'password'),
              _register.setPassword,
              _submitRegister,
              initialValue: _register.password,
            ),
            const Gap(8),
            Row(
              children: [
                Checkbox(
                  value: accepted,
                  semanticLabel: 'Li e aceito os Termos',
                  onChanged: (value) => setState(() {
                    _register.setAcceptedTerms(value ?? false);
                    _termsMissing = false;
                    if (value ?? false) _termsNotice = null;
                  }),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Li e aceito os ',
                      children: [
                        TextSpan(
                          text: 'Termos de uso',
                          style: link,
                          recognizer: _terms,
                        ),
                        const TextSpan(text: ' e a '),
                        TextSpan(
                          text: 'Política de privacidade',
                          style: link,
                          recognizer: _privacy,
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                    style: const TextStyle(
                      color: AppColors.textSoft,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
            if (!accepted)
              Padding(
                padding: const EdgeInsets.only(left: 48),
                child: Text(
                  _termsMissing
                      ? 'Confirme que aceita os Termos.'
                      : 'Marque a caixa para continuar.',
                  style: TextStyle(
                    color:
                        _termsMissing ? AppColors.error : AppColors.textMuted,
                  ),
                ),
              ),
            const Gap(16),
            SubmitButton(
              label: 'Criar conta',
              busy: busy && state.provider == null,
              onPressed: busy ? null : _submitRegister,
            ),
            const Gap(16),
            const OrDivider(),
            const Gap(16),
            ProviderButtons(
              busy: busy ? state.provider : null,
              locked: busy,
              onPressed: accepted
                  ? (provider) => _bloc.add(
                        AuthProviderRequested(provider, acceptedTerms: true),
                      )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

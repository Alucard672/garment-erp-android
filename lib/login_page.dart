import 'package:flutter/material.dart';

import 'login_motion.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.username,
    required this.password,
    required this.environment,
    required this.loading,
    required this.error,
    required this.onLogoTap,
    required this.onLogin,
  });

  final TextEditingController username;
  final TextEditingController password;
  final String environment;
  final bool loading;
  final String? error;
  final VoidCallback onLogoTap;
  final VoidCallback? onLogin;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(vsync: this);
  PasswordMotion? _motion;
  int _dots = 0;
  bool _submitted = false;
  bool _hideError = false;

  void _animate(PasswordMotion? motion) {
    _animation.stop();
    _motion = MediaQuery.disableAnimationsOf(context) ? null : motion;
    if (_motion == null) return;
    _animation.duration = Duration(
      milliseconds: switch (_motion!) {
        PasswordMotion.typing => 420,
        PasswordMotion.waiting => 600,
        PasswordMotion.rejected => 1450,
      },
    );
    if (_motion == PasswordMotion.waiting) {
      _animation.repeat(reverse: true);
    } else {
      _animation.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(LoginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.environment != oldWidget.environment) {
      _animate(null);
      _hideError = false;
      _showPassword = false;
    }
    if (_submitted && widget.loading && !oldWidget.loading) {
      _animate(PasswordMotion.waiting);
    }
    if (_submitted && !widget.loading && widget.error != null) {
      _submitted = false;
      _animate(PasswordMotion.rejected);
      if (widget.password.text.isEmpty) _passwordFocus.requestFocus();
    }
  }

  void _edit(String _) {
    setState(() {
      _hideError = true;
      _animate(widget.password.text.isEmpty ? null : PasswordMotion.typing);
    });
  }

  final _formKey = GlobalKey<FormState>();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _showPassword = false;
  bool _showErrors = false;

  @override
  void dispose() {
    _animation.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.loading || widget.onLogin == null) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _showErrors = true);
      (widget.username.text.trim().isEmpty ? _usernameFocus : _passwordFocus)
          .requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _hideError = false;
      _showPassword = false;
      _showErrors = false;
      _dots = widget.password.text.characters.length.clamp(1, 20);
      _animate(null);
    });
    widget.onLogin!();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: loginBackground),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final wide = viewport.maxWidth >= 730;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 28 : 16,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 804 : 420),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xff0a3438),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x44afffef)),
                    ),
                    child: wide
                        ? IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 7,
                                  child: _LoginBrand(onTap: widget.onLogoTap),
                                ),
                                Expanded(flex: 10, child: _form(context)),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _LoginBrand(
                                onTap: widget.onLogoTap,
                                compact: true,
                              ),
                              _form(context),
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  Widget _form(BuildContext context) {
    final theme = Theme.of(context);
    const muted = Color(0xffb6d5d1);
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
      borderSide: BorderSide(color: Color(0xff547778)),
    );
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          bodyColor: salesPaper,
          displayColor: salesPaper,
        ),
        colorScheme: theme.colorScheme.copyWith(
          primary: loginAccent,
          onPrimary: loginField,
          error: loginError,
        ),
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          fillColor: loginField,
          prefixIconColor: muted,
          suffixIconColor: muted,
          labelStyle: const TextStyle(color: muted),
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(color: loginAccent),
          ),
          errorStyle: const TextStyle(color: loginError),
        ),
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: _showErrors
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: AutofillGroup(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '员工登录',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: salesPaper,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.dns_outlined, size: 15, color: muted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '当前环境 · ${widget.environment}',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: widget.username,
                  onChanged: _edit,
                  focusNode: _usernameFocus,
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? '请输入员工账号。' : null,
                  enabled: !widget.loading,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: '账号',
                    prefixIcon: Icon(Icons.person_outline, size: 20),
                    constraints: BoxConstraints(minHeight: 48),
                  ),
                ),
                const SizedBox(height: 12),
                CustomPaint(
                  foregroundPainter: _motion == null
                      ? null
                      : PasswordPainter(_animation, _motion!, _dots),
                  child: TextFormField(
                    controller: widget.password,
                    onChanged: _edit,
                    focusNode: _passwordFocus,
                    validator: (value) =>
                        value == null || value.isEmpty ? '请输入密码。' : null,
                    enabled: !widget.loading,
                    autocorrect: false,
                    enableSuggestions: false,
                    obscureText: !_showPassword,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: '密码',
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      suffixIcon: IconButton(
                        tooltip: _showPassword ? '隐藏密码' : '显示密码',
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                        ),
                      ),
                      constraints: const BoxConstraints(minHeight: 48),
                    ),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: !_hideError && widget.error != null
                        ? Semantics(
                            liveRegion: true,
                            child: AnimatedBuilder(
                              animation: _animation,
                              child: Text(
                                widget.error!,
                                style: const TextStyle(color: loginError),
                              ),
                              builder: (_, child) => Opacity(
                                opacity: _motion == PasswordMotion.rejected
                                    ? const Interval(
                                        .36,
                                        .46,
                                      ).transform(_animation.value)
                                    : 1,
                                child: child,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 46),
                  child: TabletAction(
                    widget.loading ? '正在登录…' : '登录',
                    primary: true,
                    onPressed: widget.loading || widget.onLogin == null
                        ? null
                        : _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: compact ? 44 : 66,
      height: compact ? 44 : 66,
      padding: EdgeInsets.all(compact ? 6 : 9),
      decoration: BoxDecoration(
        color: salesPaper,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Image.asset(
        'assets/branding/app-logo.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
    final name = Text(
      brandName,
      style: TextStyle(
        color: salesPaper,
        fontSize: compact ? 20 : 36,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(11),
        topRight: compact ? const Radius.circular(11) : Radius.zero,
        bottomLeft: compact ? Radius.zero : const Radius.circular(11),
      ),
      child: CustomPaint(
        painter: const _WovenPanel(),
        child: Padding(
          padding: EdgeInsets.all(compact ? 16 : 34),
          child: GestureDetector(
            key: const ValueKey('login-logo'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: compact
                ? Row(
                    spacing: 12,
                    children: [
                      mark,
                      Flexible(child: name),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 16,
                    children: [mark, name],
                  ),
          ),
        ),
      ),
    );
  }
}

class _WovenPanel extends CustomPainter {
  const _WovenPanel();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xff214b3d),
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Two bias-cut fabric edges keep the weave away from the wordmark.
    final cloth = Path()
      ..moveTo(size.width * .94, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * .57, size.height)
      ..close();
    canvas.clipPath(cloth);
    canvas.drawColor(const Color(0xff2e5948), BlendMode.srcOver);
    final weft = Paint()
      ..color = const Color(0xff3c6553)
      ..strokeWidth = 1;
    for (var y = 0.0; y <= size.height + size.width; y += 6) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y - size.width * .45),
        weft,
      );
    }
    final selvage = Paint()
      ..color = const Color(0xff668474)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width * .94 + 4, 0),
      Offset(size.width * .57 + 4, size.height),
      selvage,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WovenPanel oldDelegate) => false;
}

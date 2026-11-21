import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../design/kit.dart';
import '../session.dart';
import '../student_rules.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.session});
  final Session session;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final phone = TextEditingController();
  final password = TextEditingController();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final code = TextEditingController();
  var gender = 'Unspecified';
  var registering = false;
  var error = '';
  var notice = '';
  var busy = false;

  @override
  void dispose() {
    phone.dispose();
    password.dispose();
    firstName.dispose();
    lastName.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final copy = widget.session.copy;
    if (!phoneShape(phone.text)) {
      setState(() => error = studentMessage('phone_invalid', '', copy.arabic));
      return;
    }
    if (!passwordShape(password.text)) {
      setState(() => error = studentMessage('password_short', '', copy.arabic));
      return;
    }
    setState(() { busy = true; error = ''; notice = ''; });
    try {
      final api = widget.session.api;
      final result = registering
          ? await api.post('/api/auth/student/register', {
              'firstName': firstName.text,
              'lastName': lastName.text,
              'phone': phone.text,
              'password': password.text,
              'gender': gender,
            })
          : await api.post('/api/auth/student/login', {'phone': phone.text, 'password': password.text});
      await widget.session.signIn(result['token'] as String);
    } on ApiException catch (reason) {
      setState(() => error = studentMessage(reason.code, reason.message, copy.arabic));
    } catch (_) {
      setState(() => error = copy.pick('تعذّر الاتصال. تحقّق من الإنترنت.', 'Could not connect. Check your internet.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Phone code reset. The password field holds the new password, as before.
  Future<void> reset() async {
    final copy = widget.session.copy;
    if (!phoneShape(phone.text)) {
      setState(() => error = copy.pick('اكتب رقم هاتفك أولاً، وكلمة المرور الجديدة في حقلها.', 'Type your phone first, and the new password in its field.'));
      return;
    }
    if (!passwordShape(password.text)) {
      setState(() => error = copy.pick('اكتب كلمة المرور الجديدة (8 خانات على الأقل) قبل طلب الرمز.', 'Type the new password (at least 8 characters) before asking for the code.'));
      return;
    }
    setState(() { busy = true; error = ''; notice = ''; });
    try {
      await widget.session.api.post('/api/auth/student/otp', {'phone': phone.text});
      if (!mounted) return;
      code.clear();
      final entered = await showBSheet<String>(context, (context) => _OtpSheet(controller: code, session: widget.session, phone: phone.text, onError: (text) => setState(() => error = text)));
      if (entered == null || entered.isEmpty) return;
      await widget.session.api.post('/api/auth/student/otp/verify', {'phone': phone.text, 'code': entered});
      await widget.session.api.post('/api/auth/student/password-reset', {'phone': phone.text, 'code': entered, 'password': password.text});
      setState(() => notice = copy.pick('تم تغيير كلمة المرور. ادخل بها الآن.', 'Password updated. Sign in with it now.'));
    } on ApiException catch (reason) {
      setState(() => error = studentMessage(reason.code, reason.message, copy.arabic));
    } catch (_) {
      setState(() => error = copy.pick('تعذّر الاتصال. تحقّق من الإنترنت.', 'Could not connect. Check your internet.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final wide = MediaQuery.sizeOf(context).width > 720;
    return Scaffold(
      backgroundColor: B.green,
      body: Stack(children: [
        const Positioned(top: -60, right: -40, child: _Bubble(200)),
        const Positioned(top: 140, left: -70, child: _Bubble(150)),
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        const Mark(size: 40, inverted: true),
                        const SizedBox(width: 10),
                        Text(copy.brand, style: T.h1.copyWith(color: B.greenInk)),
                        const Spacer(),
                        RoundIcon(icon: Icons.translate_rounded, tooltip: copy.pick('English', 'العربية'), onTap: widget.session.toggleLanguage, size: 42),
                      ]),
                      SizedBox(height: wide ? 12 : 4),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 24),
                            child: Text(
                              registering ? copy.pick('ابدأ رحلتك التعليمية اليوم', 'Start your learning journey today') : copy.pick('أهلاً بعودتك!\nدروسك بانتظارك.', 'Welcome back!\nYour lessons are waiting.'),
                              style: T.display.copyWith(color: B.greenInk, fontSize: 27),
                            ),
                          ),
                        ),
                        Sprout(size: wide ? 170 : 132, mood: registering ? Mood.cheer : Mood.wave),
                      ]),
                    ]),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                    decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
                    child: SafeArea(
                      top: false,
                      child: AutofillGroup(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Segments(
                            labels: [copy.login, copy.register],
                            index: registering ? 1 : 0,
                            onSelect: busy ? (_) {} : (i) => setState(() { registering = i == 1; error = ''; notice = ''; }),
                          ),
                          const SizedBox(height: 20),
                          AnimatedSize(
                            duration: B.motion(context, B.normal),
                            curve: B.ease,
                            alignment: Alignment.topCenter,
                            child: registering
                                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                    Row(children: [
                                      Expanded(child: BField(label: copy.pick('الاسم', 'First name'), controller: firstName, action: TextInputAction.next, autofill: const [AutofillHints.givenName])),
                                      const SizedBox(width: 12),
                                      Expanded(child: BField(label: copy.pick('اللقب', 'Last name'), controller: lastName, action: TextInputAction.next, autofill: const [AutofillHints.familyName])),
                                    ]),
                                    const SizedBox(height: 16),
                                    Text(copy.pick('الجنس', 'Gender'), style: T.label),
                                    const SizedBox(height: 8),
                                    Segments(
                                      labels: [copy.pick('غير محدد', 'Unspecified'), copy.pick('ذكر', 'Male'), copy.pick('أنثى', 'Female')],
                                      index: const ['Unspecified', 'Male', 'Female'].indexOf(gender),
                                      onSelect: (i) => setState(() => gender = const ['Unspecified', 'Male', 'Female'][i]),
                                    ),
                                    const SizedBox(height: 16),
                                  ])
                                : const SizedBox(width: double.infinity),
                          ),
                          BField(label: copy.phone, controller: phone, icon: Icons.phone_iphone_rounded, keyboard: TextInputType.phone, action: TextInputAction.next, hint: '07XX XXX XXXX', ltr: true, autofill: const [AutofillHints.telephoneNumber]),
                          const SizedBox(height: 16),
                          BField(label: copy.password, controller: password, icon: Icons.lock_rounded, secret: true, action: TextInputAction.done, onSubmitted: (_) => submit(), autofill: [registering ? AutofillHints.newPassword : AutofillHints.password]),
                          AnimatedSwitcher(
                            duration: B.motion(context, B.normal),
                            child: error.isNotEmpty
                                ? _Note(key: ValueKey(error), text: error, tone: Tone.coral, icon: Icons.error_rounded)
                                : notice.isNotEmpty
                                    ? _Note(key: ValueKey(notice), text: notice, tone: Tone.green, icon: Icons.check_circle_rounded)
                                    : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 22),
                          BButton(label: registering ? copy.pick('إنشاء الحساب', 'Create account') : copy.pick('هيا نبدأ', "Let's go"), icon: registering ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded, busy: busy, onPressed: submit),
                          const SizedBox(height: 10),
                          if (!registering)
                            BButton(label: copy.pick('نسيت كلمة المرور', 'Reset password'), variant: BVariant.ghost, onPressed: busy ? null : reset),
                        ]),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.text, required this.tone, required this.icon});
  final String text;
  final Tone tone;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: tone.soft, borderRadius: BorderRadius.circular(B.r2)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: tone.solid, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: T.small.copyWith(color: tone.text, fontSize: 14))),
        ]),
      ),
    );
  }
}

class _OtpSheet extends StatelessWidget {
  const _OtpSheet({required this.controller, required this.session, required this.phone, required this.onError});
  final TextEditingController controller;
  final Session session;
  final String phone;
  final ValueChanged<String> onError;
  @override
  Widget build(BuildContext context) {
    final copy = session.copy;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetTitle(copy.pick('رمز التحقق', 'Verification code'), hint: copy.pick('أرسلنا رمزاً إلى $phone', 'We sent a code to $phone')),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(children: [
          BField(label: copy.pick('الرمز', 'Code'), controller: controller, icon: Icons.sms_rounded, keyboard: TextInputType.number, maxLength: 8, autofocus: true, ltr: true, autofill: const [AutofillHints.oneTimeCode]),
          const SizedBox(height: 18),
          BButton(label: copy.pick('تأكيد', 'Confirm'), onPressed: () => Navigator.pop(context, controller.text)),
          const SizedBox(height: 8),
          BButton(
            label: copy.pick('إعادة الإرسال', 'Resend'),
            variant: BVariant.ghost,
            onPressed: () async {
              try {
                await session.api.post('/api/auth/student/otp', {'phone': phone});
                if (context.mounted) toast(context, copy.pick('أُعيد إرسال الرمز', 'Code sent again'), tone: ToastTone.ok);
              } on ApiException catch (reason) {
                onError(studentMessage(reason.code, reason.message, copy.arabic));
              }
            },
          ),
        ]),
      ),
    ]);
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.size);
  final double size;
  @override
  Widget build(BuildContext context) => IgnorePointer(child: Container(width: size, height: size, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), shape: BoxShape.circle)));
}

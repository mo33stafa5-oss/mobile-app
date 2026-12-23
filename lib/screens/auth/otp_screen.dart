import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  bool _loading = false;
  int _seconds = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _code.addListener(() => setState(() {}));
  }

  void _startTimer() {
    _seconds = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _seconds--);
      if (_seconds <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_code.text.trim().length < 6) {
      showMsg(context, tr(context, 'invalidCode'));
      return;
    }
    setState(() => _loading = true);
    final ok = await context.read<AuthService>().verifyCode(_code.text);
    if (!mounted) return;
    setState(() => _loading = false);
    // On success the router redirects automatically (auth state changed).
    if (!ok) showMsg(context, tr(context, 'invalidCode'));
  }

  Future<void> _resend() async {
    final auth = context.read<AuthService>();
    await auth.sendCode(
      name: '',
      phone: auth.pendingPhone,
      resend: true,
      onCodeSent: () {},
      onError: (m) => mounted ? showMsg(context, m) : null,
    );
    if (mounted) _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final phone = context.read<AuthService>().pendingPhone;
    final mm = (_seconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_seconds % 60).toString().padLeft(2, '0');
    final text = _code.text;
    return Scaffold(
      appBar: HeaderBar(title: tr(context, 'otpTitle')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Center(child: IconCircle(Icons.smartphone)),
              const SizedBox(height: 14),
              Text(tr(context, 'otpSub'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(phone, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: () => _focus.requestFocus(),
                child: Stack(children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      for (var i = 0; i < 6; i++)
                        Container(
                          width: 46,
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: i == text.length ? kGold : const Color(0xFFE6DDC4), width: i == text.length ? 1.6 : 1),
                          ),
                          child: Text(i < text.length ? text[i] : '',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kGreen)),
                        ),
                    ]),
                  ),
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0,
                      child: TextField(
                        controller: _code,
                        focusNode: _focus,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onSubmitted: (_) => _confirm(),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              _seconds > 0
                  ? Text('${tr(context, 'resend')} $mm:$ss',
                      textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 12))
                  : TextButton(onPressed: _resend, child: Text(tr(context, 'resend'))),
              const SizedBox(height: 10),
              GoldButton(
                onPressed: _loading ? null : _confirm,
                child: _loading ? const BtnSpinner() : Text(tr(context, 'confirm')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final auth = context.read<AuthService>();
    await auth.sendCode(
      name: _name.text,
      phone: _phone.text,
      onCodeSent: () {
        if (!mounted) return;
        setState(() => _loading = false);
        context.push(Routes.otp);
      },
      onError: (m) {
        if (!mounted) return;
        setState(() => _loading = false);
        showMsg(context, m == 'invalidPhone' ? tr(context, 'invalidPhone') : m);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HeaderBar(
        title: tr(context, 'welcome'),
        subtitle: tr(context, 'loginSub'),
        tall: true,
        showBack: false,
        actions: [
          TextButton(
            onPressed: () => context.read<LocaleController>().toggle(),
            child: Text(tr(context, 'language'), style: const TextStyle(color: kGoldLight)),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                _label(tr(context, 'name')),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v ?? '').trim().isEmpty ? tr(context, 'required') : null,
                ),
                const SizedBox(height: 14),
                _label(tr(context, 'phone')),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  validator: (v) => AuthService.normalizePhone(v ?? '') == null ? tr(context, 'invalidPhone') : null,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 22),
                  child: Text(tr(context, 'phoneHint'), style: const TextStyle(color: Colors.black54, fontSize: 12)),
                ),
                GoldButton(
                  onPressed: _loading ? null : _send,
                  child: _loading ? const BtnSpinner() : Text(tr(context, 'sendCode')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String t) =>
      Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(t, style: const TextStyle(color: Colors.black54, fontSize: 12)));
}

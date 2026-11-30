import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';

Future<T?> openCustomerPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

class CustomerInformationPage extends StatelessWidget {
  const CustomerInformationPage({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF8F6F2),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF8F6F2),
      surfaceTintColor: Colors.transparent,
      leading: Center(
        child: IconButton(
          tooltip: context.customerLabel('Back'),
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          icon: const CircleAvatar(
            radius: 17,
            backgroundColor: Color(0xFFFCEBD9),
            foregroundColor: AppTheme.primaryOrange,
            child: Icon(Icons.arrow_back_rounded, size: 20),
          ),
        ),
      ),
      flexibleSpace: SafeArea(
        bottom: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 60),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: NearFixCustomerText(
                title,
                style: const TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: children,
          ),
        ),
      ),
    ),
  );
}

class CustomerInfoIcon extends StatelessWidget {
  const CustomerInfoIcon(this.icon, {super.key, this.radius = 20});
  final IconData icon;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: const Color(0xFFFCEBD9),
    foregroundColor: AppTheme.primaryOrange,
    child: Icon(icon, size: radius),
  );
}

class CustomerInfoCard extends StatelessWidget {
  const CustomerInfoCard({
    super.key,
    required this.child,
    this.highlight = false,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final bool highlight;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Card(
    color: highlight ? const Color(0xFFFFF1E4) : Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 1,
    shadowColor: const Color(0x220F172A),
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Padding(padding: padding, child: child),
  );
}

class CustomerSectionTitle extends StatelessWidget {
  const CustomerSectionTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5, bottom: 8),
    child: NearFixCustomerText(
      title,
      style: const TextStyle(
        color: AppTheme.darkNavy,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

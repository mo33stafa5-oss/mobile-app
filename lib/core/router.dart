import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/models.dart';
import '../screens/admin/add_expense_screen.dart';
import '../screens/admin/admin_campaigns_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/edit_campaign_screen.dart';
import '../screens/admin/review_donations_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/otp_screen.dart';
import '../screens/donor/campaign_details_screen.dart';
import '../screens/donor/campaigns_screen.dart';
import '../screens/donor/donate_screen.dart';
import '../screens/donor/my_donations_screen.dart';
import '../screens/donor/transparency_screen.dart';
import '../services/auth_service.dart';
import '../widgets/design.dart';
import 'l10n.dart';
import 'routes.dart';

GoRouter buildRouter(AuthService auth) {
  return GoRouter(
    initialLocation: Routes.campaigns,
    refreshListenable: auth,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final inAuth = loc == Routes.login || loc == Routes.otp;
      if (!auth.ready) return null;
      if (!auth.isLoggedIn) return inAuth ? null : Routes.login;
      final home = auth.isAdmin ? Routes.admin : Routes.campaigns;
      if (inAuth) return home;
      // Role guards: donors never see admin pages; admins start on their dashboard.
      if (loc.startsWith(Routes.admin) && !auth.isAdmin) return Routes.campaigns;
      if (loc == Routes.campaigns && auth.isAdmin) return Routes.admin;
      return null;
    },
    routes: [
      GoRoute(path: Routes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: Routes.otp, builder: (_, __) => const OtpScreen()),

      // Donor tabs
      ShellRoute(
        builder: (_, state, child) => _TabShell(
          location: state.matchedLocation,
          tabs: const [
            _Tab(Routes.campaigns, Icons.volunteer_activism_outlined, 'campaigns'),
            _Tab(Routes.myDonations, Icons.favorite_border, 'myDonations'),
            _Tab(Routes.transparency, Icons.verified_outlined, 'transparency'),
          ],
          child: child,
        ),
        routes: [
          GoRoute(path: Routes.campaigns, builder: (_, __) => const CampaignsScreen()),
          GoRoute(path: Routes.myDonations, builder: (_, __) => const MyDonationsScreen()),
          GoRoute(path: Routes.transparency, builder: (_, __) => const TransparencyScreen()),
        ],
      ),

      // Admin tabs
      ShellRoute(
        builder: (_, state, child) => _TabShell(
          location: state.matchedLocation,
          tabs: const [
            _Tab(Routes.admin, Icons.dashboard_outlined, 'dashboard'),
            _Tab(Routes.adminCampaigns, Icons.campaign_outlined, 'campaigns'),
            _Tab(Routes.reviewDonations, Icons.fact_check_outlined, 'reviewDonations'),
            _Tab(Routes.adminTransparency, Icons.verified_outlined, 'transparency'),
          ],
          child: child,
        ),
        routes: [
          GoRoute(path: Routes.admin, builder: (_, __) => const AdminDashboardScreen()),
          GoRoute(path: Routes.adminCampaigns, builder: (_, __) => const AdminCampaignsScreen()),
          GoRoute(path: Routes.reviewDonations, builder: (_, __) => const ReviewDonationsScreen()),
          GoRoute(path: Routes.adminTransparency, builder: (_, __) => const TransparencyScreen()),
        ],
      ),

      // Full-screen pages (no bottom bar)
      GoRoute(
        path: '${Routes.campaign}/:id',
        builder: (_, s) => CampaignDetailsScreen(campaignId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '${Routes.donate}/:campaignId',
        builder: (_, s) => DonateScreen(campaignId: s.pathParameters['campaignId']!),
      ),
      GoRoute(
        path: Routes.editCampaign,
        builder: (_, s) => EditCampaignScreen(campaign: s.extra as Campaign?),
      ),
      GoRoute(path: Routes.addExpense, builder: (_, __) => const AddExpenseScreen()),
    ],
  );
}

class _Tab {
  final String path;
  final IconData icon;
  final String labelKey;
  const _Tab(this.path, this.icon, this.labelKey);
}

class _TabShell extends StatelessWidget {
  final String location;
  final List<_Tab> tabs;
  final Widget child;
  const _TabShell({required this.location, required this.tabs, required this.child});

  @override
  Widget build(BuildContext context) {
    var index = tabs.indexWhere((t) => t.path == location);
    if (index < 0) index = 0;
    return Scaffold(
      body: child,
      bottomNavigationBar: FloatingNavBar(
        index: index,
        onTap: (i) => context.go(tabs[i].path),
        items: [for (final t in tabs) NavItem(t.path, t.icon, tr(context, t.labelKey))],
      ),
    );
  }
}

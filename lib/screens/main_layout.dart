import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

import '../branding/branding_config.dart';
import 'views/dashboard_view.dart';
import 'views/projects_view.dart';
import 'views/tasks_view.dart';
import 'views/issues_view.dart';
import 'views/reports_view.dart';

class MainLayout extends StatefulWidget {
  final User user;
  final String role;

  const MainLayout({Key? key, required this.user, required this.role}) : super(key: key);

  @override
  _MainLayoutState createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;
  bool _isClientView = false;

  final List<String> _destinations = [
    'Dashboard', 'Projects', 'Tasks', 'Issues', 'Reports'
  ];

  final List<IconData> _icons = [
    Icons.dashboard_outlined,
    Icons.business_center_outlined,
    Icons.check_circle_outline,
    Icons.warning_amber_rounded,
    Icons.analytics_outlined,
  ];

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0: return DashboardView(role: widget.role, isClientView: _isClientView);
      case 1: return ProjectsView(role: widget.role, isClientView: _isClientView);
      case 2: return TasksView(role: widget.role, isClientView: _isClientView);
      case 3: return IssuesView(role: widget.role, isClientView: _isClientView);
      case 4: return ReportsView(role: widget.role, isClientView: _isClientView);
      default: return const Center(child: Text('Coming Soon'));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.role == 'Guest') _isClientView = true;

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 640;

    return Scaffold(
      appBar: _buildAppBar(isMobile),
      body: isMobile ? _buildContent() : _buildDesktopBody(),
      bottomNavigationBar: isMobile ? _buildBottomNav() : null,
    );
  }

  AppBar _buildAppBar(bool isMobile) {
    return AppBar(
      toolbarHeight: isMobile ? 56 : 72,
      backgroundColor: const Color(0xFF0D1117),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: Colors.white.withOpacity(0.08)),
      ),
      title: Row(
        children: [
          Image.asset(
            BrandingConfig.projectLogoUrl,
            height: isMobile ? 36 : 48,
            errorBuilder: (_, __, ___) => Icon(
              Icons.dashboard,
              color: BrandingConfig.primaryColor,
              size: isMobile ? 36 : 48,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!isMobile)
                  Text(
                    '${BrandingConfig.companyName} | ${BrandingConfig.clientName}',
                    style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade400),
                    overflow: TextOverflow.ellipsis,
                  ),
                Text(
                  isMobile ? 'ROOSC' : BrandingConfig.projectName,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: isMobile ? 16 : 17,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Client view toggle removed as requested
        // User info — hide on mobile to save space
        if (!isMobile)
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                widget.user.displayName ?? widget.user.email ?? 'User',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Text(
                widget.role,
                style: GoogleFonts.inter(fontSize: 10, color: BrandingConfig.secondaryColor),
              ),
            ],
          ),
        const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.logout, size: 20),
          tooltip: 'Sign Out',
          onPressed: () => FirebaseAuth.instance.signOut(),
        ),
      ],
    );
  }

  Widget _buildDesktopBody() {
    return Row(
      children: [
        NavigationRail(
          backgroundColor: const Color(0xFF0B101E),
          selectedIndex: _selectedIndex,
          onDestinationSelected: (int index) => setState(() => _selectedIndex = index),
          labelType: NavigationRailLabelType.all,
          useIndicator: true,
          indicatorColor: BrandingConfig.primaryColor,
          selectedIconTheme: const IconThemeData(color: Colors.white),
          selectedLabelTextStyle: TextStyle(color: BrandingConfig.secondaryColor, fontWeight: FontWeight.bold),
          unselectedLabelTextStyle: TextStyle(color: Colors.grey.shade500),
          destinations: List.generate(
            _destinations.length,
            (index) => NavigationRailDestination(
              icon: Icon(_icons[index]),
              selectedIcon: Icon(_icons[index], color: Colors.white),
              label: Text(_destinations[index]),
            ),
          ),
        ),
        const VerticalDivider(thickness: 1, width: 1, color: Colors.black26),
        Expanded(
          child: Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: _buildContent(),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0B101E),
        border: Border(top: BorderSide(color: Color(0x14FFFFFF), width: 1)),
      ),
      child: SafeArea(
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: BrandingConfig.secondaryColor,
          unselectedItemColor: Colors.grey.shade600,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold),
          unselectedLabelStyle: GoogleFonts.inter(fontSize: 10),
          items: List.generate(
            _destinations.length,
            (index) => BottomNavigationBarItem(
              icon: Icon(_icons[index]),
              activeIcon: Icon(_icons[index], color: BrandingConfig.secondaryColor),
              label: _destinations[index],
            ),
          ),
        ),
      ),
    );
  }
}

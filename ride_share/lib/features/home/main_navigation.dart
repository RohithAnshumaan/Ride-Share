import 'package:flutter/material.dart';
import 'package:ride_share/features/home/home_page.dart';
import 'package:ride_share/features/MyRides/my_rides.dart';
import 'package:ride_share/features/wallet/wallet_page.dart';
import 'package:ride_share/features/profile/profile_page.dart';

class MainNavigation extends StatefulWidget {
  final int? initialTab;

  const MainNavigation({super.key, this.initialTab});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late int _currentIndex;

  // Create navigator keys for each tab
  final List<GlobalKey<NavigatorState>> _navigatorKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Check if the current tab's navigator can pop
        final isFirstRouteInCurrentTab = !await _navigatorKeys[_currentIndex]
            .currentState!
            .maybePop();

        // If we're on the first route of the current tab
        if (isFirstRouteInCurrentTab) {
          // If not on home tab, switch to home tab
          if (_currentIndex != 0) {
            setState(() => _currentIndex = 0);
            return false;
          }
        }

        // If on home tab and first route, allow system back
        return isFirstRouteInCurrentTab;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildNavigator(0, const HomePage()),
            _buildNavigator(
              1,
              MyRidesPage(initialTab: (widget.initialTab ?? 0) == 1 ? 1 : 0),
            ),
            _buildNavigator(2, const WalletPage()),
            _buildNavigator(3, const ProfilePage()),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            if (index == _currentIndex) {
              // If tapping on current tab, pop to first route
              _navigatorKeys[index].currentState?.popUntil(
                (route) => route.isFirst,
              );
            } else {
              setState(() => _currentIndex = index);
            }
          },
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF2563EB),
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(
              icon: Icon(Icons.directions_car),
              label: 'My Rides',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet),
              label: 'Wallet',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigator(int index, Widget child) {
    return Navigator(
      key: _navigatorKeys[index],
      onGenerateRoute: (routeSettings) {
        return MaterialPageRoute(
          builder: (context) => child,
          settings: routeSettings,
        );
      },
    );
  }
}

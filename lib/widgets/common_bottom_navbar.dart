import 'package:flutter/material.dart';
import '../theme.dart';
import '../screens/beranda_screen.dart';
import '../screens/profile_screen.dart';

class CommonBottomNavbar extends StatelessWidget {
  final int currentIndex;
  
  const CommonBottomNavbar({
    super.key,
    this.currentIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppTheme.accentColor,
      selectedItemColor: Colors.white,
      unselectedItemColor: Colors.white.withOpacity(0.6),
      currentIndex: currentIndex,
      onTap: (index) {
        switch (index) {
          case 0:
            // Beranda
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const BerandaScreen()),
              (route) => false,
            );
            break;
          case 1:
            // Promo - placeholder
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur Promo sedang dalam pengembangan'),
              ),
            );
            break;
          case 2:
            // Aktivitas - placeholder
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur Aktivitas sedang dalam pengembangan'),
              ),
            );
            break;
          case 3:
            // Chat - placeholder
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur Chat sedang dalam pengembangan'),
              ),
            );
            break;
          case 4:
            // Profil
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
            break;
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: 'Beranda',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.local_offer),
          label: 'Promo',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.assignment),
          label: 'Aktivitas',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.chat),
          label: 'Chat',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person),
          label: 'Profil',
        ),
      ],
    );
  }
}
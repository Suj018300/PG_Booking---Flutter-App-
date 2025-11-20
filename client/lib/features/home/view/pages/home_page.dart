import 'dart:async';

import 'package:client/core/theme/app_pallet.dart';
import 'package:client/features/home/view/pages/my_bookings_page.dart';
import 'package:client/features/home/view/pages/owner_booking_page.dart';
import 'package:client/features/home/view/pages/pg_home_page.dart';
import 'package:client/features/home/view/pages/upload_pg_page.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int selectedIndex = 0;
  bool isOnline = true;

  final List<Widget> pages = const [
    PgHomePage(),
    MyBookingsPage(),
    // UploadPgPage(),
    OwnerBookingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (value) => setState(() => selectedIndex = value),
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
        type: BottomNavigationBarType.fixed,
        iconSize: 28,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_filled),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border_rounded),
            activeIcon: Icon(Icons.favorite_rounded),
            label: 'My Bookings',
          ),
          // BottomNavigationBarItem(
          //   icon: Icon(Icons.library_books_outlined),
          //   activeIcon: Icon(Icons.library_books_rounded),
          //   label: 'Upload PG',
          // ),
          BottomNavigationBarItem(
            icon: Icon(Icons.upload_outlined),
            activeIcon: Icon(Icons.upload_rounded),
            label: 'Books',
          ),
        ],
      ),
    );
  }
}

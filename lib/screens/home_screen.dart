import 'package:flutter/material.dart';
import 'package:nomaverse/screens/educational_content.dart';
import 'package:nomaverse/screens/scenario_explorer.dart';
import 'package:nomaverse/screens/simulator_dashboard.dart'; // Updated import

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _widgetOptions = <Widget>[
    InteractiveSimulatorDashboard(), // Updated to use the new interactive dashboard
    ScenarioExplorer(),
    EducationalContent(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _widgetOptions,
      ), // Use IndexedStack to maintain state across tabs
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.tune),
            label: 'Simulator',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.public),
            label: 'Scenarios',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school),
            label: 'Learn',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue.shade600,
        unselectedItemColor: Colors.grey.shade600,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        onTap: _onItemTapped,
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  final List<Map<String, dynamic>> _onboardingData = [
    {
      'title': 'Find Partners',
      'desc': "Don't study alone. Find peers for any subject in seconds.",
      'icon': Icons.search,
    },
    {
      'title': 'Real-time Locations',
      'desc': 'See exactly where your buddies are in the USAS campus.',
      'icon': Icons.location_on,
    },
    {
      'title': 'Ace Your Exams',
      'desc': 'Join a group, share knowledge, and score that A together!',
      'icon': Icons.school,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemCount: _onboardingData.length,
              itemBuilder: (context, index) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_onboardingData[index]['icon'] as IconData, size: 100, color: Colors.blue),
                  const SizedBox(height: 30),
                  Text(
                    _onboardingData[index]['title'] as String,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Text(
                      _onboardingData[index]['desc'] as String,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (index) => Container(
                margin: const EdgeInsets.all(4),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentIndex == index ? Colors.blue : Colors.grey,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(30.0),
            child: ElevatedButton(
              onPressed: () {
                if (_currentIndex == 2) {
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
                } else {
                  _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
                }
              },
              child: Text(_currentIndex == 2 ? 'Get Started' : 'Next'),
            ),
          )
        ],
      ),
    );
  }
}

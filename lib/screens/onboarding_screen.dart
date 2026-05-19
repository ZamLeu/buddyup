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
      'title': 'Find Smart Partners',
      'desc':
          'Discover classmates for your topic in seconds and stay motivated together.',
      'icon': Icons.travel_explore_rounded,
      'color': const Color(0xFF1E88E5),
    },
    {
      'title': 'Meet At Real Spots',
      'desc':
          'Share campus meeting points clearly so everyone arrives on time.',
      'icon': Icons.place_rounded,
      'color': const Color(0xFF26A69A),
    },
    {
      'title': 'Focus With Pomodoro',
      'desc': 'Run focused sessions with breaks and keep your group in sync.',
      'icon': Icons.timer_rounded,
      'color': const Color(0xFFFFB300),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemCount: _onboardingData.length,
                itemBuilder: (_, index) {
                  final data = _onboardingData[index];
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 40,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 132,
                                height: 132,
                                decoration: BoxDecoration(
                                  color: (data['color'] as Color).withValues(
                                    alpha: 0.12,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  data['icon'] as IconData,
                                  size: 64,
                                  color: data['color'] as Color,
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                data['title'] as String,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                data['desc'] as String,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.blueGrey.shade700,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _onboardingData.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.all(4),
                  width: _currentIndex == index ? 22 : 10,
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: _currentIndex == index
                        ? const Color(0xFF1E88E5)
                        : Colors.blueGrey.shade200,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 26),
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_currentIndex == _onboardingData.length - 1) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  } else {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
                icon: Icon(
                  _currentIndex == _onboardingData.length - 1
                      ? Icons.rocket_launch_rounded
                      : Icons.arrow_forward_rounded,
                ),
                label: Text(
                  _currentIndex == _onboardingData.length - 1
                      ? 'Start Studying'
                      : 'Continue',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

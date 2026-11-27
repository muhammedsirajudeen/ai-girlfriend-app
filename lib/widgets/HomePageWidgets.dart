// widgets/home_page_widget.dart
import 'package:ai_girlfriend/api/CharacterApi.dart';
import 'package:ai_girlfriend/widgets/CharacterListRow.dart';
import 'package:ai_girlfriend/widgets/ChatList.dart';
import 'package:ai_girlfriend/widgets/UtilityWidgets.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/main.dart';
import 'package:ai_girlfriend/services/CreditService.dart';

class HomePageWidget extends StatefulWidget {
  final List<Character> characters;
  final VoidCallback onUpdated;
  final VoidCallback onProfileTap;
  const HomePageWidget({
    super.key,
    required this.characters,
    required this.onUpdated,
    required this.onProfileTap,
  });

  @override
  State<HomePageWidget> createState() => _HomePageWidgetState();
}

class _HomePageWidgetState extends State<HomePageWidget>
    with TickerProviderStateMixin, RouteAware {
  late AnimationController _pulseController;
  late AnimationController _shimmerController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _shimmerAnimation;
  double _credits = 0;
  final _RegistrationApis = RegistrationApis();

  void _onCreditsChanged() {
    if (mounted) {
      setState(() {
        _credits = CreditService.instance.creditsNotifier.value;
      });
    }
  }

  Future<void> fetchCredits() async {
    final user = await _RegistrationApis.verifyProfile();
    if (user != null) {
      CreditService.instance.updateCredits(user.creditBalance);
    }
    if (mounted) {
      setState(() {
        _credits = user?.creditBalance ?? CreditService.instance.creditsNotifier.value;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _credits = CreditService.instance.creditsNotifier.value;
    CreditService.instance.creditsNotifier.addListener(_onCreditsChanged);
    fetchCredits();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _shimmerController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.linear),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)! as PageRoute);
  }

  @override
  void dispose() {
    CreditService.instance.creditsNotifier.removeListener(_onCreditsChanged);
    _pulseController.dispose();
    _shimmerController.dispose();
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    fetchCredits();
    CreditService.instance.refreshCredits();
  }

  @override
  Widget build(BuildContext context) {
    return BackgroundGradient(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              CharacterAvatarList(
                characters: widget.characters,
                onUpdated: widget.onUpdated,
              ),
              const SizedBox(height: 30),
              const Text(
                'Chats',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ChatList(
                  characters: widget.characters,
                  pulseAnimation: _pulseAnimation,
                ),
              ),
              const SizedBox(height: 20),
              CreditsDisplay(credits: _credits, onTap: widget.onProfileTap),
            ],
          ),
        ),
      ),
    );
  }
}

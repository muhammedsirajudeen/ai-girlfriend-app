// tutorial_manager.dart
import 'package:ai_girlfriend/widgets/TutorialModal.dart';
import 'package:flutter/material.dart';

class TutorialManager extends StatefulWidget {
  final Widget child;
  final bool enableTutorial;

  const TutorialManager({
    Key? key,
    required this.child,
    this.enableTutorial = true,
  }) : super(key: key);

  @override
  State<TutorialManager> createState() => _TutorialManagerState();
}

class _TutorialManagerState extends State<TutorialManager> {
  bool _showTutorial = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.enableTutorial) {
      _checkTutorialStatus();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _checkTutorialStatus() async {
    try {
      final shouldShow = await TutorialService.shouldShowTutorial();
      if (mounted) {
        setState(() {
          _showTutorial = shouldShow;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Handle error gracefully
      if (mounted) {
        setState(() {
          _showTutorial = false;
          _isLoading = false;
        });
      }
    }
  }

  void _onTutorialComplete() {
    setState(() {
      _showTutorial = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        color: const Color(0xFF0A0A0A),
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF6B9D)),
          ),
        ),
      );
    }

    return Stack(
      children: [
        widget.child,
        if (_showTutorial) TutorialModal(onComplete: _onTutorialComplete),
      ],
    );
  }
}

// Utility class for tutorial debugging and testing
class TutorialDebugHelper {
  static Future<void> showTutorialAgain(BuildContext context) async {
    await TutorialService.resetTutorial();

    // Show tutorial modal directly
    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
            TutorialModal(onComplete: () => Navigator.of(context).pop()),
      );
    }
  }

  static Future<bool> isTutorialCompleted() async {
    return !(await TutorialService.shouldShowTutorial());
  }

  static Widget buildDebugButton(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => showTutorialAgain(context),
      label: const Text('Show Tutorial'),
      icon: const Icon(Icons.help_outline),
      backgroundColor: const Color(0xFFFF6B9D),
    );
  }
}

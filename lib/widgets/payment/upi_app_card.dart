import 'package:flutter/material.dart';

class UpiAppCard extends StatefulWidget {
  final String appName;
  final String packageName;
  final IconData icon;
  final Color color;
  final bool isTablet;
  final VoidCallback onTap;

  const UpiAppCard({
    Key? key,
    required this.appName,
    required this.packageName,
    required this.icon,
    required this.color,
    required this.isTablet,
    required this.onTap,
  }) : super(key: key);

  @override
  State<UpiAppCard> createState() => _UpiAppCardState();
}

class _UpiAppCardState extends State<UpiAppCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    _animationController.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _animationController.reverse();
    widget.onTap();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
    _animationController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            child: GestureDetector(
              onTapDown: _handleTapDown,
              onTapUp: _handleTapUp,
              onTapCancel: _handleTapCancel,
              child: Card(
                elevation: _isPressed ? 2 : 6,
                margin: EdgeInsets.zero,
                color: Colors.grey.shade800,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _isPressed
                        ? widget.color.withOpacity(0.5)
                        : Colors.grey.shade700.withOpacity(0.3),
                    width: _isPressed ? 2 : 1,
                  ),
                ),
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  padding: EdgeInsets.all(widget.isTablet ? 12 : 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        widget.color.withOpacity(_isPressed ? 0.2 : 0.1),
                        widget.color.withOpacity(_isPressed ? 0.1 : 0.05),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon container
                      Container(
                        padding: EdgeInsets.all(widget.isTablet ? 10 : 8),
                        decoration: BoxDecoration(
                          color: widget.color.withOpacity(
                            _isPressed ? 0.3 : 0.2,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: widget.color.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          widget.icon,
                          size: widget.isTablet ? 28 : 22,
                          color: widget.color,
                        ),
                      ),

                      // Spacing
                      SizedBox(height: widget.isTablet ? 8 : 6),

                      // App name
                      Flexible(
                        child: Text(
                          widget.appName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: widget.isTablet ? 13 : 11,
                            color: Colors.white,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // Small spacing
                      const SizedBox(height: 2),

                      // Subtitle
                      Text(
                        'Tap to launch',
                        style: TextStyle(
                          fontSize: widget.isTablet ? 10 : 8,
                          color: Colors.grey.shade400,
                          height: 1.0,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

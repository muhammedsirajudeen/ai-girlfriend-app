import 'package:ai_girlfriend/constants/ui_constants.dart';
import 'package:ai_girlfriend/entity/upi_model.dart';
import 'package:flutter/material.dart';
import 'package:ai_girlfriend/widgets/payment/upi_app_card.dart';

class UpiAppsGridWidget extends StatelessWidget {
  final bool isTablet;
  final Function(UpiApp) onAppTap;
  final Animation<Offset> slideAnimation;

  const UpiAppsGridWidget({
    super.key,
    required this.isTablet,
    required this.onAppTap,
    required this.slideAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        SizedBox(
          height: isTablet
              ? UIConstants.spacingLarge
              : UIConstants.spacingMedium,
        ),
        _buildGrid(),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(UIConstants.spacingSmall),
                decoration: BoxDecoration(
                  gradient: UIConstants.primaryGradient,
                  borderRadius: BorderRadius.circular(UIConstants.radiusMedium),
                ),
                child: Icon(
                  Icons.apps,
                  color: Colors.white,
                  size: isTablet ? 20 : 18,
                ),
              ),
              const SizedBox(width: UIConstants.spacingMedium),
              Expanded(
                child: Text(
                  'Select a UPI App',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 20 : 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isTablet ? UIConstants.spacingSmall : 6),
          Text(
            'Tap any app below to launch it directly',
            style: TextStyle(
              color: UIConstants.textSecondary,
              fontSize: isTablet ? 14 : 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
        border: Border.all(
          color: UIConstants.primaryGradientStart.withOpacity(0.2),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(UIConstants.radiusLarge),
        child: Padding(
          padding: const EdgeInsets.all(UIConstants.spacingMedium),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Calculate the optimal number of columns based on available width
              int crossAxisCount;
              double cardWidth;

              if (isTablet) {
                crossAxisCount = constraints.maxWidth > 600 ? 4 : 3;
                cardWidth =
                    (constraints.maxWidth -
                        (UIConstants.spacingMedium * (crossAxisCount - 1))) /
                    crossAxisCount;
              } else {
                crossAxisCount = constraints.maxWidth > 400 ? 3 : 2;
                cardWidth =
                    (constraints.maxWidth -
                        (UIConstants.spacingMedium * (crossAxisCount - 1))) /
                    crossAxisCount;
              }

              // Calculate aspect ratio to ensure cards are properly sized
              double aspectRatio = cardWidth / (isTablet ? 120 : 100);

              return GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: UIConstants.spacingMedium,
                  mainAxisSpacing: UIConstants.spacingMedium,
                  childAspectRatio: aspectRatio,
                ),
                itemCount: UpiApp.popularApps.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final app = UpiApp.popularApps[index];
                  return AnimatedBuilder(
                    animation: slideAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          slideAnimation.value.dx * (index * 0.1),
                          slideAnimation.value.dy,
                        ),
                        child: UpiAppCard(
                          appName: app.name,
                          packageName: app.packageName,
                          icon: app.icon,
                          color: app.color,
                          isTablet: isTablet,
                          onTap: () => onAppTap(app),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';

class ReferralShareDialog extends StatefulWidget {
  final VoidCallback? onCreditsUpdated;

  const ReferralShareDialog({super.key, this.onCreditsUpdated});

  static Future<void> show(BuildContext context, {VoidCallback? onCreditsUpdated}) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => ReferralShareDialog(onCreditsUpdated: onCreditsUpdated),
    );
  }

  @override
  State<ReferralShareDialog> createState() => _ReferralShareDialogState();
}

class _ReferralShareDialogState extends State<ReferralShareDialog> {
  final RegistrationApis _api = RegistrationApis();

  bool _isLoading = true;
  bool _isClaimingDailyShare = false;
  ReferralInfo? _referralInfo;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchReferralInfo();
  }

  Future<void> _fetchReferralInfo() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final info = await _api.getReferralInfo();
    if (!mounted) return;

    if (info != null) {
      setState(() {
        _referralInfo = info;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = "Unable to load referral info. Please try again.";
        _isLoading = false;
      });
    }
  }

  String _buildShareMessage() {
    final code = _referralInfo?.referralCode ?? "";
    final link = _referralInfo?.referralLink ?? "https://arikil.ai";
    return "Hey! Chat with realistic AI friends on Arikil AI. Use my invite code *$code* to get 5 FREE credits on signup! 💕\n\nDownload & Join: $link";
  }

  Future<void> _copyCode() async {
    final code = _referralInfo?.referralCode ?? "";
    if (code.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text("Referral code '$code' copied to clipboard!"),
          ],
        ),
        backgroundColor: Colors.pinkAccent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareViaNative() async {
    final message = _buildShareMessage();
    await SharePlus.instance.share(ShareParams(text: message, subject: "Join me on Arikil AI!"));
    _autoClaimDailyShareIfEligible();
  }

  Future<void> _shareToWhatsApp() async {
    final message = _buildShareMessage();
    final url = Uri.parse("whatsapp://send?text=${Uri.encodeComponent(message)}");
    final fallbackUrl = Uri.parse("https://api.whatsapp.com/send?text=${Uri.encodeComponent(message)}");

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(fallbackUrl)) {
        await launchUrl(fallbackUrl, mode: LaunchMode.externalApplication);
      } else {
        await SharePlus.instance.share(ShareParams(text: message));
      }
    } catch (_) {
      await SharePlus.instance.share(ShareParams(text: message));
    }

    _autoClaimDailyShareIfEligible();
  }

  Future<void> _autoClaimDailyShareIfEligible() async {
    if (_referralInfo?.canClaimDailyShare == true && !_isClaimingDailyShare) {
      await _claimDailyShare();
    }
  }

  Future<void> _claimDailyShare() async {
    if (_isClaimingDailyShare) return;

    setState(() {
      _isClaimingDailyShare = true;
    });

    final res = await _api.claimDailyShareReward();
    if (!mounted) return;

    setState(() {
      _isClaimingDailyShare = false;
    });

    if (res != null) {
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] as String),
            backgroundColor: Colors.green,
          ),
        );
        widget.onCreditsUpdated?.call();
        _fetchReferralInfo();
      } else if (res['cooldown'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] as String),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 720),
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.pinkAccent.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.pinkAccent.withValues(alpha: 0.2),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Color(0xFF1F1F1F),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE91E63).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.share_outlined, color: Color(0xFFE91E63), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Invite & Earn Credits",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "Two-way viral network rewards",
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Content Body
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFFE91E63)),
                    )
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
                                const SizedBox(height: 12),
                                Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.white70),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _fetchReferralInfo,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE91E63),
                                  ),
                                  child: const Text("Retry"),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Network Loop Visual Explainer Card
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF2A1035), Color(0xFF1E1428)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.pinkAccent.withValues(alpha: 0.4),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.all_inclusive, color: Color(0xFFE91E63), size: 24),
                                        SizedBox(width: 8),
                                        Text(
                                          "How The Network Loop Works",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    _buildLoopStep(
                                      icon: Icons.send_rounded,
                                      title: "1. Share your link",
                                      desc: "Send your invite code to friends or social groups.",
                                    ),
                                    const SizedBox(height: 10),
                                    _buildLoopStep(
                                      icon: Icons.card_giftcard,
                                      title: "2. Friend gets +5 Credits",
                                      desc: "They receive 5 free welcome credits when they join.",
                                    ),
                                    const SizedBox(height: 10),
                                    _buildLoopStep(
                                      icon: Icons.stars_rounded,
                                      title: "3. You get +5 Credits",
                                      desc: "Earn 5 credits for every friend who activates their account!",
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Referral Code Card
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1C1C1C),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "YOUR REFERRAL CODE",
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontSize: 11,
                                        letterSpacing: 1.2,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF121212),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(
                                                color: const Color(0xFFE91E63).withValues(alpha: 0.5),
                                              ),
                                            ),
                                            child: Text(
                                              _referralInfo?.referralCode ?? "---",
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 2.0,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        ElevatedButton.icon(
                                          onPressed: _copyCode,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFE91E63),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                          ),
                                          icon: const Icon(Icons.copy, size: 16),
                                          label: const Text("Copy"),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Share Action Buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _shareToWhatsApp,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF25D366),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                      ),
                                      icon: const Icon(Icons.chat, size: 20),
                                      label: const Text(
                                        "WhatsApp",
                                        style: TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _shareViaNative,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF2A2A2A),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                      ),
                                      icon: const Icon(Icons.share, size: 20),
                                      label: const Text(
                                        "Share Link",
                                        style: TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Daily Share Boost Card
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1A1A1A),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _referralInfo?.canClaimDailyShare == true
                                        ? Colors.amber.withValues(alpha: 0.4)
                                        : Colors.white10,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withValues(alpha: 0.15),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.bolt, color: Colors.amber, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            "Daily Share Boost (+1 Credit)",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            _referralInfo?.canClaimDailyShare == true
                                                ? "Share once today to get an instant +1 credit!"
                                                : "Claimed today! Ready tomorrow.",
                                            style: const TextStyle(color: Colors.white60, fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_referralInfo?.canClaimDailyShare == true)
                                      ElevatedButton(
                                        onPressed: _isClaimingDailyShare ? null : _claimDailyShare,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.amber.shade700,
                                          foregroundColor: Colors.black,
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                        child: _isClaimingDailyShare
                                            ? const SizedBox(
                                                width: 14,
                                                height: 14,
                                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                                              )
                                            : const Text(
                                                "Claim +1",
                                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                              ),
                                      )
                                    else
                                      const Icon(Icons.check_circle, color: Colors.green, size: 22),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Network Stats Summary
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatTile(
                                      label: "Friends Invited",
                                      value: "${_referralInfo?.referralCount ?? 0}",
                                      icon: Icons.people_outline,
                                      color: Colors.cyanAccent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildStatTile(
                                      label: "Credits Earned",
                                      value: "+${(_referralInfo?.totalReferralCreditsEarned ?? 0.0).toStringAsFixed(0)}",
                                      icon: Icons.diamond_outlined,
                                      color: Colors.pinkAccent,
                                    ),
                                  ),
                                ],
                              ),

                              // Recent Referrals List
                              if ((_referralInfo?.recentReferrals ?? []).isNotEmpty) ...[
                                const SizedBox(height: 20),
                                const Text(
                                  "Recent Friend Invites",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ...(_referralInfo!.recentReferrals.map((friend) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E1E1E),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: Colors.pinkAccent.withValues(alpha: 0.2),
                                          child: Text(
                                            friend.username.isNotEmpty ? friend.username[0].toUpperCase() : "F",
                                            style: const TextStyle(
                                              color: Colors.pinkAccent,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            friend.username,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.green.withValues(alpha: 0.2),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            "+${friend.creditsEarned.toStringAsFixed(0)} Credits",
                                            style: const TextStyle(
                                              color: Colors.greenAccent,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                })),
                              ],
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoopStep({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFE91E63).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFFE91E63), size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

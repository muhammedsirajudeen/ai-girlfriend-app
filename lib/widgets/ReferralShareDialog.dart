import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/constants/ui_constants.dart';

class ReferralShareDialog extends StatefulWidget {
  final VoidCallback? onCreditsUpdated;

  const ReferralShareDialog({super.key, this.onCreditsUpdated});

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onCreditsUpdated,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ReferralShareDialog(onCreditsUpdated: onCreditsUpdated),
    );
  }

  @override
  State<ReferralShareDialog> createState() => _ReferralShareDialogState();
}

class _ReferralShareDialogState extends State<ReferralShareDialog> {
  final RegistrationApis _api = RegistrationApis();

  bool _isLoading = true;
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
        backgroundColor: UIConstants.primaryGradientStart,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareViaNative() async {
    final message = _buildShareMessage();
    await SharePlus.instance.share(
      ShareParams(text: message, subject: "Join me on Arikil AI!"),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(UIConstants.radiusXLarge),
        ),
        border: Border.all(
          color: UIConstants.primaryGradientStart.withValues(alpha: 0.3),
          width: 1.2,
        ),
        boxShadow: UIConstants.cardShadow,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 16, 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: UIConstants.primaryGradientStart.withValues(
                        alpha: 0.15,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.card_giftcard_outlined,
                      color: UIConstants.primaryGradientStart,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invite & Earn Credits',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Invite a friend. Earn credits together.',
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white70,
                      size: 20,
                    ),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: _isLoading
                  ? SizedBox(
                      height: 200,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: UIConstants.primaryGradientStart,
                        ),
                      ),
                    )
                  : _errorMessage != null
                  ? SizedBox(
                      height: 240,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.redAccent,
                                size: 40,
                              ),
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
                                  backgroundColor:
                                      UIConstants.primaryGradientStart,
                                ),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'YOUR REFERRAL CODE',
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
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: UIConstants
                                                .primaryGradientStart
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Text(
                                          _referralInfo?.referralCode ?? '---',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    ElevatedButton.icon(
                                      onPressed: _copyCode,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            UIConstants.primaryGradientStart,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                      ),
                                      icon: const Icon(Icons.copy, size: 16),
                                      label: const Text('Copy'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Theme(
                            data: Theme.of(context).copyWith(
                              dividerColor: Colors.transparent,
                              splashColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: ExpansionTile(
                                tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  16,
                                ),
                                dense: true,
                                iconColor: UIConstants.primaryGradientStart,
                                collapsedIconColor: Colors.white54,
                                title: const Text(
                                  'How it works',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                children: const [
                                  _ReferralStep(
                                    number: '1',
                                    text:
                                        'Share your invite link with a friend.',
                                  ),
                                  SizedBox(height: 10),
                                  _ReferralStep(
                                    number: '2',
                                    text:
                                        'They get 5 free credits when they join.',
                                  ),
                                  SizedBox(height: 10),
                                  _ReferralStep(
                                    number: '3',
                                    text:
                                        'You earn 5 credits when they activate their account.',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            if (_referralInfo != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _shareViaNative,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: UIConstants.primaryGradientStart,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.ios_share_rounded, size: 19),
                    label: const Text(
                      'Share invite',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReferralStep extends StatelessWidget {
  final String number;
  final String text;

  const _ReferralStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: UIConstants.primaryGradientStart.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              color: UIConstants.primaryGradientStart,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

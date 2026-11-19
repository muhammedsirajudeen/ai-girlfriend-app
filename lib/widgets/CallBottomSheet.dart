import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ai_girlfriend/api/ChatApi.dart';
import 'package:ai_girlfriend/services/StorageService.dart';

class CallBottomSheet extends StatefulWidget {
  final String characterName;
  final String characterPhoto;
  final String characterId;
  final Function(CallResult)? onCallInitiated;
  final VoidCallback? onInadequateCredits;

  const CallBottomSheet({
    super.key,
    required this.characterName,
    required this.characterPhoto,
    required this.characterId,
    this.onCallInitiated,
    this.onInadequateCredits,
  });

  static Future<CallResult?> show(
    BuildContext context, {
    required String characterName,
    required String characterPhoto,
    required String characterId,
    Function(CallResult)? onCallInitiated,
    VoidCallback? onInadequateCredits,
  }) {
    return showModalBottomSheet<CallResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CallBottomSheet(
        characterName: characterName,
        characterPhoto: characterPhoto,
        characterId: characterId,
        onCallInitiated: onCallInitiated,
        onInadequateCredits: onInadequateCredits,
      ),
    );
  }

  @override
  State<CallBottomSheet> createState() => _CallBottomSheetState();
}

class _CallBottomSheetState extends State<CallBottomSheet> {
  final TextEditingController _phoneController = TextEditingController();
  final ChatApi _chatApi = ChatApi();

  String _countryCode = "+91";
  bool _isInitiating = false;
  String? _errorMessage;

  final List<String> _commonCountryCodes = [
    "+91", // India
    "+1", // USA / Canada
    "+971", // UAE
    "+44", // UK
    "+966", // Saudi Arabia
    "+974", // Qatar
    "+968", // Oman
    "+965", // Kuwait
    "+65", // Singapore
    "+60", // Malaysia
  ];

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleStartCall() async {
    final rawNumber = _phoneController.text.trim();
    if (rawNumber.isEmpty) {
      setState(() {
        _errorMessage = "Please enter your phone number";
      });
      return;
    }

    final digitsOnly = rawNumber.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 8 || digitsOnly.length > 15) {
      setState(() {
        _errorMessage = "Please enter a valid phone number (8-15 digits)";
      });
      return;
    }

    setState(() {
      _isInitiating = true;
      _errorMessage = null;
    });

    final fullPhoneNumber = rawNumber.startsWith("+")
        ? rawNumber
        : "$_countryCode$rawNumber";

    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitiating = false;
          _errorMessage = "Please login to initiate calls";
        });
        return;
      }

      final result = await _chatApi.initiateCall(
        phoneNumber: fullPhoneNumber,
        characterId: widget.characterId,
        characterName: widget.characterName,
        token: token,
      );

      if (!mounted) return;
      setState(() => _isInitiating = false);

      if (result.isInadequateCredits) {
        Navigator.pop(context, result);
        widget.onInadequateCredits?.call();
        return;
      }

      if (result.success) {
        Navigator.pop(context, result);
        widget.onCallInitiated?.call(result);
      } else {
        setState(() {
          _errorMessage = result.errorMessage ?? "Failed to initiate call";
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitiating = false;
          _errorMessage = "Error initiating call: $e";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: viewInsets + 24,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF18101E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0xFFE91E63), width: 1.5)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),

            // Character Avatar with call badge
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE91E63), Color(0xFF9C27B0)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE91E63).withOpacity(0.4),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 36,
                    backgroundImage: widget.characterPhoto.startsWith("http")
                        ? NetworkImage(widget.characterPhoto) as ImageProvider
                        : AssetImage(widget.characterPhoto),
                    onBackgroundImageError: (_, __) {},
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF4CAF50),
                  ),
                  child: const Icon(
                    Icons.phone_in_talk_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              "Call with ${widget.characterName}",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Enter your mobile number to receive a phone call from ${widget.characterName}",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),

            // Minimum 10 credits requirement badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE91E63).withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE91E63).withOpacity(0.35),
                  width: 0.8,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.stars_rounded, color: Color(0xFFE91E63), size: 16),
                  SizedBox(width: 6),
                  Text(
                    "Minimum 10 credits required to initiate call",
                    style: TextStyle(
                      color: Color(0xFFFF80AB),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Phone input field with country code prefix
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _errorMessage != null
                      ? Colors.redAccent
                      : Colors.white.withOpacity(0.15),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  // Country code selector
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _countryCode,
                      dropdownColor: const Color(0xFF23162C),
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Colors.pinkAccent,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      items: _commonCountryCodes.map((code) {
                        return DropdownMenuItem<String>(
                          value: code,
                          child: Text(code),
                        );
                      }).toList(),
                      onChanged: (newCode) {
                        if (newCode != null) {
                          setState(() => _countryCode = newCode);
                        }
                      },
                    ),
                  ),
                  Container(
                    height: 24,
                    width: 1,
                    color: Colors.white24,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  // Phone number input
                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        letterSpacing: 0.8,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                      ],
                      decoration: const InputDecoration(
                        hintText: "Enter phone number",
                        hintStyle: TextStyle(
                          color: Colors.white38,
                          fontSize: 15,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_phoneController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(
                        Icons.clear,
                        size: 16,
                        color: Colors.white54,
                      ),
                      onPressed: () {
                        _phoneController.clear();
                        setState(() {});
                      },
                    ),
                ],
              ),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 14,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),

            // Call Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isInitiating ? null : _handleStartCall,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE91E63),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 6,
                  shadowColor: const Color(0xFFE91E63).withOpacity(0.5),
                ),
                child: _isInitiating
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            "Connecting to Bolna...",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.call_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            "Call ${widget.characterName}",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                "Cancel",
                style: TextStyle(color: Colors.white.withOpacity(0.6)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:ai_girlfriend/api/ChatApi.dart';
import 'package:ai_girlfriend/api/ReportApi.dart';
import 'package:ai_girlfriend/screens/HomeScreen.dart';
import 'package:ai_girlfriend/screens/ProfileScreen.dart';
import 'package:ai_girlfriend/services/StorageService.dart';
import 'package:ai_girlfriend/services/CreditService.dart';
import 'package:ai_girlfriend/widgets/AdRewardDialog.dart';
import 'package:ai_girlfriend/widgets/ReferralShareDialog.dart';
import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:ai_girlfriend/widgets/CallBottomSheet.dart';
import 'package:ai_girlfriend/widgets/ComingSoonModal.dart';
import 'package:ai_girlfriend/widgets/ReportContentDialog.dart';

class ChatScreen extends StatefulWidget {
  final String characterName;
  final String imageAsset;
  final String id;

  const ChatScreen({
    super.key,
    required this.characterName,
    required this.imageAsset,
    required this.id,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final List<Map<String, dynamic>> messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final ChatApi _chatApi = ChatApi();
  final ReportApi _reportApi = ReportApi();

  // Audio Playback
  AudioPlayer? _audioPlayer;
  int? _playingMessageIndex;
  int? _loadingVoiceIndex;
  final Map<int, Uint8List> _audioCache = {};

  bool _isLoading = false;
  bool _isLoadingHistory = true; // ✅ New loading state for history
  String _currentAiResponse = "";
  bool _shouldAutoScroll = true;

  // Feature flags
  static const bool _isCallFeatureLive = false; // When false, clicking Call shows Coming Soon dialog

  // Animations
  AnimationController? _pulseController;
  AnimationController? _typingController;
  AnimationController? _glowController;
  Animation<double>? _pulseAnimation;
  Animation<double>? _typingAnimation;
  Animation<double>? _glowAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initAudioPlayer();
    _setupScrollListener();
    _loadChats(); // ✅ Load existing history
  }

  Future<void> _loadChats() async {
    setState(() => _isLoadingHistory = true); // ✅ Start loading

    final token = await TokenStorage.getToken();
    if (token == null) {
      setState(() => _isLoadingHistory = false); // ✅ Stop loading
      return;
    }

    try {
      final chatHistory = await _chatApi.getChats(widget.id, token);

      setState(() {
        messages.clear();
        messages.addAll(
          chatHistory.map(
            (msg) => {
              "id": msg.id,
              "sender": msg.from == "user" ? "user" : "ai",
              "text": msg.text,
              "reaction": msg.reaction,
              "isReported": msg.isReported,
            },
          ),
        );
        _isLoadingHistory = false; // ✅ History loaded
      });

      _scrollToBottom(force: true);
    } catch (e) {
      print("Error loading chats: $e");
      setState(() => _isLoadingHistory = false); // ✅ Stop loading on error
    }
  }

  void _initializeAnimations() {
    try {
      _pulseController = AnimationController(
        duration: const Duration(seconds: 2),
        vsync: this,
      )..repeat(reverse: true);

      _typingController = AnimationController(
        duration: const Duration(milliseconds: 1500),
        vsync: this,
      )..repeat();

      _glowController = AnimationController(
        duration: const Duration(seconds: 3),
        vsync: this,
      )..repeat(reverse: true);

      _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
        CurvedAnimation(parent: _pulseController!, curve: Curves.easeInOut),
      );

      _typingAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _typingController!, curve: Curves.easeInOut),
      );

      _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
        CurvedAnimation(parent: _glowController!, curve: Curves.easeInOut),
      );
    } catch (e) {
      print('Animation initialization error: $e');
    }
  }

  void _initAudioPlayer() {
    try {
      _audioPlayer = AudioPlayer();
      _audioPlayer?.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _playingMessageIndex = null;
          });
        }
      });
      _audioPlayer?.onPlayerStateChanged.listen((state) {
        if (state == PlayerState.stopped || state == PlayerState.completed) {
          if (mounted && _playingMessageIndex != null) {
            setState(() {
              _playingMessageIndex = null;
            });
          }
        }
      });
    } catch (e) {
      print('Could not initialize AudioPlayer: $e');
    }
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      if (_scrollController.hasClients) {
        final maxScroll = _scrollController.position.maxScrollExtent;
        final currentScroll = _scrollController.position.pixels;
        _shouldAutoScroll = (maxScroll - currentScroll) < 100;
      }
    });
  }

  @override
  void dispose() {
    try {
      _audioPlayer?.stop();
      _audioPlayer?.dispose();
    } catch (_) {}
    _pulseController?.dispose();
    _typingController?.dispose();
    _glowController?.dispose();
    _scrollController.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1A0A1A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              "Exit Chat?",
              style: TextStyle(
                color: Colors.pinkAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Text(
              " Are you sure you want to leave?",
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(
                  "Cancel",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text("Exit"),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _scrollToBottom({bool force = false}) {
    if (!_scrollController.hasClients) return;

    if (_shouldAutoScroll || force) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _showCreditPopup({String? message}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Credits Required 💔",
          style: TextStyle(
            color: Colors.pinkAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          message ??
              "Your credits have been exhausted. Please recharge to continue chatting!",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              );
            },
            child: const Text("Later", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE91E63),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.play_circle_fill, size: 18),
            label: const Text("Watch Ad (+0.5)"),
            onPressed: () {
              Navigator.pop(context);
              AdRewardDialog.show(
                context,
                onRewardEarned: (newBalance) {
                  CreditService.instance.updateCredits(newBalance);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Earned +0.5 credits! Balance: $newBalance"),
                      backgroundColor: Colors.pinkAccent,
                    ),
                  );
                },
              );
            },
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00BCD4),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.share, size: 18),
            label: const Text("Invite (+5)"),
            onPressed: () {
              Navigator.pop(context);
              ReferralShareDialog.show(context);
            },
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            child: const Text("Recharge"),
          ),
        ],
      ),
    );
  }

  void _onMessage(String message) {
    if (message == 'Credit') {
      if (messages.isNotEmpty &&
          messages.last["sender"] == "ai" &&
          (messages.last["text"] as String).isEmpty) {
        setState(() {
          messages.removeLast();
        });
      }
      _showCreditPopup();
      return;
    } else if (messages.isNotEmpty && messages.last["sender"] == "ai") {
      _currentAiResponse += message;
      setState(() {
        messages.last["text"] = _currentAiResponse;
      });
      _focusNode.requestFocus();
      _scrollToBottom();
    }
  }

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty || _isLoading) return;

    final token = await TokenStorage.getToken();
    if (token == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Authentication token not found"),
            backgroundColor: Colors.red.withOpacity(0.8),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
      return;
    }

    final userMessage = _controller.text.trim();
    _controller.clear();

    setState(() {
      _isLoading = true;
      messages.add({"id": "", "sender": "user", "text": userMessage});
      messages.add({
        "id": "",
        "sender": "ai",
        "text": "",
        "reaction": null,
        "isReported": false,
      });
      _currentAiResponse = "";
    });

    _shouldAutoScroll = true;
    _scrollToBottom(force: true);
    _focusNode.requestFocus();

    try {
      await _chatApi.streamChat(userMessage, token, widget.id, _onMessage);
      if (mounted &&
          messages.isNotEmpty &&
          messages.last["sender"] == "ai" &&
          (messages.last["text"] as String).trim().isEmpty) {
        setState(() {
          messages.last["text"] =
              "Sorry darling, I couldn't hear that. Could you say that again? 💕";
        });
      }
    } catch (e) {
      print("Error in _sendMessage: $e");
      if (mounted && messages.isNotEmpty && messages.last["sender"] == "ai") {
        setState(() {
          messages.last["text"] =
              "Sorry darling, something went wrong. Please try again. 💔";
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom(force: true);
        _focusNode.requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          resizeToAvoidBottomInset: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 2.0,
                colors: [
                  Color(0xFF1A0A1A),
                  Color(0xFF0F0A0F),
                  Color(0xFF0A0A0A),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildEnhancedAppBar(),
                  Expanded(child: _buildChatMessages()),
                  _buildEnhancedInputField(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _toggleReaction(int index, String reactionType) {
    if (index < 0 || index >= messages.length) return;
    final current = messages[index]["reaction"];
    final newReaction = current == reactionType ? null : reactionType;

    setState(() {
      messages[index]["reaction"] = newReaction;
    });

    _reportApi.sendReaction(
      reaction: newReaction ?? 'none',
      messageId: messages[index]["id"]?.toString(),
      characterId: widget.id,
      characterName: widget.characterName,
      messageText: messages[index]["text"]?.toString(),
    );

    if (newReaction != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newReaction == 'like'
                ? 'Liked response ❤️'
                : 'Feedback received 👍',
          ),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _reportMessage(int index) {
    if (index < 0 || index >= messages.length) return;
    final msg = messages[index];

    ReportContentDialog.show(
      context,
      characterName: widget.characterName,
      characterId: widget.id,
      messageId: msg["id"]?.toString(),
      messageText: msg["text"]?.toString(),
      onReportSubmitted: () {
        if (mounted) {
          setState(() {
            messages[index]["isReported"] = true;
          });
        }
      },
    );
  }

  Future<void> _onCallButtonPressed() async {
    if (!_isCallFeatureLive) {
      ComingSoonModal.show(
        context,
        title: 'Coming Soon!',
        description:
            'Voice call feature with ${widget.characterName}\nwill be available soon.',
        icon: Icons.phone_in_talk_rounded,
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFE91E63)),
      ),
    );

    User? user;
    try {
      user = await RegistrationApis().verifyProfile();
    } catch (_) {}

    if (mounted) {
      Navigator.pop(context); // Dismiss loading spinner
    }

    final currentCredits = user?.creditBalance ?? 0.0;

    if (currentCredits < 10) {
      _showCreditPopup(
        message:
            "Inadequate credits 💔 Minimum 10 credits are needed to initiate calls. Current balance: ${currentCredits.toStringAsFixed(1)}. Please recharge or watch ads to earn free credits!",
      );
      return;
    }

    if (!mounted) return;

    CallBottomSheet.show(
      context,
      characterName: widget.characterName,
      characterPhoto: widget.imageAsset,
      characterId: widget.id,
      onInadequateCredits: () {
        _showCreditPopup(
          message:
              "Inadequate credits 💔 Minimum 10 credits are needed to initiate calls. Please recharge or watch ads to earn free credits!",
        );
      },
      onCallInitiated: (result) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.phone_in_talk_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    result.message ??
                        "Call initiated! Your phone will ring shortly 📞",
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF4CAF50),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      },
    );
  }

  void _reportConversation() {
    String? latestAiMessage;
    for (int i = messages.length - 1; i >= 0; i--) {
      if (messages[i]["sender"] == "ai" &&
          (messages[i]["text"] ?? "").isNotEmpty) {
        latestAiMessage = messages[i]["text"];
        break;
      }
    }

    ReportContentDialog.show(
      context,
      characterName: widget.characterName,
      characterId: widget.id,
      messageText: latestAiMessage,
    );
  }

  Future<void> _toggleVoicePlay(int index, String text) async {
    if (_playingMessageIndex == index) {
      try {
        await _audioPlayer?.stop();
      } catch (_) {}
      if (mounted) {
        setState(() => _playingMessageIndex = null);
      }
      return;
    }

    try {
      await _audioPlayer?.stop();
    } catch (_) {}

    // Check cached audio first
    if (_audioCache.containsKey(index)) {
      if (mounted) {
        setState(() => _playingMessageIndex = index);
      }
      try {
        await _audioPlayer?.play(BytesSource(_audioCache[index]!));
      } catch (e) {
        if (mounted) {
          setState(() => _playingMessageIndex = null);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error playing audio: $e"),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
      return;
    }

    if (mounted) {
      setState(() => _loadingVoiceIndex = index);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.record_voice_over_rounded,
                color: Colors.white,
                size: 18,
              ),
              SizedBox(width: 8),
              Text("Using your 4 credits to speak..."),
            ],
          ),
          backgroundColor: Color(0xFFE91E63),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    try {
      final token = await TokenStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() => _loadingVoiceIndex = null);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Please login to play voice")),
          );
        }
        return;
      }

      final result = await _chatApi.generateTtsAudio(
        text: text,
        characterId: widget.id,
        characterName: widget.characterName,
        token: token,
      );

      if (!mounted) return;
      setState(() => _loadingVoiceIndex = null);

      if (result.isInsufficientCredits) {
        _showCreditPopup(
          message:
              "You need 4 credits to play this voice message. Please recharge or watch an ad to earn free credits!",
        );
        return;
      }

      if (!result.success || result.audioBytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.errorMessage ?? "Failed to play voice message",
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      _audioCache[index] = result.audioBytes!;
      if (mounted) {
        setState(() => _playingMessageIndex = index);
      }

      try {
        await _audioPlayer?.play(BytesSource(result.audioBytes!));
      } catch (playErr) {
        print("Audio playback error: $playErr");
      }

      if (mounted && result.remainingCredits != null) {
        CreditService.instance.updateCredits(result.remainingCredits!);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.volume_up_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Using your 4 credits • Voice playing 💕 (Balance: ${result.remainingCredits?.toStringAsFixed(1)})",
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFE91E63),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingVoiceIndex = null;
          _playingMessageIndex = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Could not play audio: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _copyMessage(String text) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Message copied to clipboard'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildAiMessageActions(
    int index,
    Map<String, dynamic> msg,
    String text,
  ) {
    final reaction = msg["reaction"] as String?;
    final isReported = msg["isReported"] == true;
    final isPlaying = _playingMessageIndex == index;
    final isLoadingVoice = _loadingVoiceIndex == index;

    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 2, bottom: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Like Button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _toggleReaction(index, 'like'),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Icon(
                    reaction == 'like'
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined,
                    size: 15,
                    color: reaction == 'like'
                        ? const Color(0xFFE91E63)
                        : Colors.white54,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 2),
            // Dislike Button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _toggleReaction(index, 'dislike'),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Icon(
                    reaction == 'dislike'
                        ? Icons.thumb_down_rounded
                        : Icons.thumb_down_outlined,
                    size: 15,
                    color: reaction == 'dislike'
                        ? const Color(0xFFE91E63)
                        : Colors.white54,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            // Voice / Speak Button (1.5 credits)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isLoadingVoice
                    ? null
                    : () => _toggleVoicePlay(index, text),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isPlaying
                        ? const Color(0xFFE91E63).withOpacity(0.25)
                        : Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isPlaying
                          ? const Color(0xFFE91E63)
                          : Colors.white.withOpacity(0.14),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoadingVoice)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: Color(0xFFE91E63),
                          ),
                        )
                      else
                        Icon(
                          isPlaying
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                          size: 14,
                          color: isPlaying
                              ? const Color(0xFFE91E63)
                              : Colors.white70,
                        ),
                      const SizedBox(width: 4),
                      Text(
                        isPlaying ? "Stop" : "Speak (2)",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isPlaying
                              ? const Color(0xFFE91E63)
                              : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            // Report Button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _reportMessage(index),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isReported
                        ? Colors.red.withOpacity(0.2)
                        : Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isReported
                          ? Colors.redAccent.withOpacity(0.6)
                          : Colors.white.withOpacity(0.14),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isReported ? Icons.flag_rounded : Icons.flag_outlined,
                        size: 13,
                        color: isReported ? Colors.redAccent : Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isReported ? "Reported" : "Report",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isReported ? Colors.redAccent : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            // Copy Button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _copyMessage(text),
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: Colors.white54,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ✅ Enhanced chat messages with loading states
  Widget _buildChatMessages() {
    return Column(
      children: [
        Expanded(
          child: _isLoadingHistory
              ? _buildLoadingIndicator() // ✅ Show loading while fetching history
              : messages.isEmpty
              ? _buildStartChatting() // ✅ Show start chatting when no messages
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isUser = msg["sender"] == "user";
                    final text = (msg["text"] ?? "") as String;

                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: isUser
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onLongPress: isUser
                                ? () => _copyMessage(text)
                                : () => _reportMessage(index),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.75,
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                gradient: isUser
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFFE91E63),
                                          Color(0xFFAD1457),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : const LinearGradient(
                                        colors: [
                                          Color(0xFF4A148C),
                                          Color(0xFF7B1FA2),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(20),
                                  topRight: const Radius.circular(20),
                                  bottomLeft: Radius.circular(isUser ? 20 : 4),
                                  bottomRight: Radius.circular(isUser ? 4 : 20),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isUser
                                        ? Colors.pink.withOpacity(0.2)
                                        : Colors.purple.withOpacity(0.2),
                                    offset: const Offset(0, 2),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: text.isEmpty && !isUser
                                  ? (_isLoading
                                      ? _buildTypingIndicator()
                                      : const Text(
                                          "Sorry darling, message could not be loaded. 💔",
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 14,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ))
                                  : Text(
                                      text,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        height: 1.3,
                                      ),
                                    ),
                            ),
                          ),
                          if (!isUser && text.isNotEmpty)
                            _buildAiMessageActions(index, msg, text),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (!_shouldAutoScroll && messages.isNotEmpty)
          Container(
            padding: const EdgeInsets.only(bottom: 8),
            child: FloatingActionButton.small(
              onPressed: () {
                _shouldAutoScroll = true;
                _scrollToBottom(force: true);
              },
              backgroundColor: Colors.pink.withOpacity(0.8),
              child: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
            ),
          ),
      ],
    );
  }

  /// ✅ Loading indicator while fetching chat history
  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.pink.withOpacity(0.1),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.pinkAccent),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Loading your conversations...",
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Just a moment 💕",
            style: TextStyle(color: Colors.pink.withOpacity(0.7), fontSize: 14),
          ),
        ],
      ),
    );
  }

  /// ✅ Start chatting placeholder when no messages
  Widget _buildStartChatting() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  Colors.pink.withOpacity(0.3),
                  Colors.purple.withOpacity(0.3),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.withOpacity(0.2),
                  blurRadius: 30,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 60,
              backgroundImage: NetworkImage(widget.imageAsset),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Hey there! 👋",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "Start chatting with ${widget.characterName}",
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Send your first message below 💕",
            style: TextStyle(color: Colors.pink.withOpacity(0.7), fontSize: 14),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: Colors.pink.withOpacity(0.3), width: 1),
              color: Colors.pink.withOpacity(0.1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.favorite,
                  color: Colors.pink.withOpacity(0.7),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  "Ready to chat",
                  style: TextStyle(
                    color: Colors.pink.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return AnimatedBuilder(
      animation: _typingAnimation ?? const AlwaysStoppedAnimation(0),
      builder: (context, child) {
        return SizedBox(
          height: 20,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (index) {
              final delay = index * 0.3;
              final animationValue = _typingAnimation?.value ?? 0;
              final opacity = ((animationValue + delay) % 1.0) > 0.5
                  ? 1.0
                  : 0.3;
              return Container(
                width: 6,
                height: 6,
                margin: EdgeInsets.only(right: index < 2 ? 4 : 0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white70.withOpacity(opacity),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildEnhancedAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1A2A), Color(0xFF1A0A1A)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withOpacity(0.15),
            blurRadius: 10,
            spreadRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () async {
                final shouldExit = await _onWillPop();
                if (shouldExit && mounted) {
                  Navigator.pop(context);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.pink.withOpacity(0.2),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 22,
            backgroundImage: NetworkImage(widget.imageAsset),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.characterName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Call Button (10 credits)
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _onCallButtonPressed,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE91E63), Color(0xFFC2185B)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE91E63).withOpacity(0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.call_rounded, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      "Call",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _reportConversation,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.pink.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.pinkAccent.withOpacity(0.35),
                    width: 0.8,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      color: Colors.pinkAccent,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    Text(
                      "Report",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedInputField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A0A1A), Color(0xFF2A1A2A)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            offset: const Offset(0, -2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: Colors.grey.shade800.withOpacity(0.7),
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled:
                    !_isLoadingHistory, // ✅ Disable input while loading history
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                onTap: () {
                  Future.delayed(const Duration(milliseconds: 300), () {
                    _shouldAutoScroll = true;
                    _scrollToBottom(force: true);
                  });
                },
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: InputDecoration(
                  hintText: _isLoadingHistory
                      ? "Loading chat..."
                      : _isLoading
                      ? "She's thinking... 💭"
                      : "Type your message... 💕",
                  hintStyle: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(25),
            onTap: (_isLoadingHistory || _isLoading)
                ? null
                : _sendMessage,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: _isLoadingHistory
                      ? [
                          Colors.grey.shade600,
                          Colors.grey.shade700,
                        ] // ✅ Gray when loading
                      : [const Color(0xFFE91E63), const Color(0xFFAD1457)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: _isLoading
                  ? const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ),
                    )
                  : const Icon(Icons.send, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

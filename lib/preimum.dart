import 'package:app_project/home.dart';
import 'package:app_project/payment_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ChatMessage {
  final String text;
  final bool isUser;
  final Timestamp? timestamp;
  const ChatMessage(this.text, this.isUser, this.timestamp);
}

class PremiumFeaturePage extends StatefulWidget {
  const PremiumFeaturePage({super.key});

  @override
  State<PremiumFeaturePage> createState() => _PremiumFeaturePageState();
}

class _PremiumFeaturePageState extends State<PremiumFeaturePage> {
  bool _isPremium = false;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  
  final String _groqApiKey = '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';
  
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? _userId;
  bool _hasAddedInitialMessage = false;

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _navigateToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  Future<void> _initUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      _userId = user.uid;
      debugPrint('Current User ID: $_userId');

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_userId)
          .get();
      if (doc.exists && doc.data()?['isPremium'] == true) {
        setState(() => _isPremium = true);
        
        if (!_hasAddedInitialMessage) {
          _addInitialMessage();
          _hasAddedInitialMessage = true;
        }
      }
    } else {
      debugPrint('No user logged in!');
    }
  }

  void _addInitialMessage() async {
    if (_userId == null) {
      debugPrint('Cannot add initial message: userId is null');
      return;
    }
    
    try {
      final existingMessages = await FirebaseFirestore.instance
          .collection('messages')
          .where('userId', isEqualTo: _userId)
          .limit(1)
          .get();
      
      if (existingMessages.docs.isEmpty) {
        debugPrint('Adding welcome message for user: $_userId');
        await FirebaseFirestore.instance.collection('messages').add({
          'text': "Hello! I'm your AI Chef Assistant. How can I help you in the kitchen today?",
          'isUser': false,
          'timestamp': FieldValue.serverTimestamp(),
          'userId': _userId,
        });
      } else {
        debugPrint('Welcome message already exists for user: $_userId');
      }
    } catch (e) {
      debugPrint('Error adding initial message: $e');
    }
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty || _userId == null) {
      debugPrint('Cannot send message: text is empty or userId is null');
      return;
    }

    debugPrint('Sending message for user: $_userId');
    FirebaseFirestore.instance.collection('messages').add({
      'text': text,
      'isUser': true,
      'timestamp': FieldValue.serverTimestamp(),
      'userId': _userId,
    });

    _textController.clear();
    scrollToBottom();
    _getAiResponse(text);
    _trimOldMessages();
  }

  Future<void> _getAiResponse(String userQuery) async {
    setState(() => _isLoading = true);

    try {
      debugPrint('Fetching messages for user: $_userId');
      
      final recentMessages = await FirebaseFirestore.instance
          .collection('messages')
          .where('userId', isEqualTo: _userId)
          .limit(20)
          .get();

      debugPrint('Found ${recentMessages.docs.length} messages for user: $_userId');

      final sortedDocs = recentMessages.docs.toList()
        ..sort((a, b) {
          final aTime = a['timestamp'] as Timestamp?;
          final bTime = b['timestamp'] as Timestamp?;
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          return aTime.compareTo(bTime);
        });
      
      final last10 = sortedDocs.length > 10 
          ? sortedDocs.sublist(sortedDocs.length - 10) 
          : sortedDocs;

      final messages = [
        {
          "role": "system",
          "content": "You are a helpful AI Chef Assistant. Provide clear, practical cooking advice, recipes, ingredient substitutions, and food tips. Be friendly and encouraging."
        },
      ];
      
      for (var doc in last10) {
        final isUser = doc['isUser'] ?? false;
        final text = doc['text'] ?? '';
        messages.add({
          "role": isUser ? "user" : "assistant",
          "content": text,
        });
      }
      
      messages.add({
        "role": "user",
        "content": userQuery,
      });

      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_groqApiKey',
        },
        body: jsonEncode({
          "model": "llama-3.1-8b-instant",
          "messages": messages,
          "max_tokens": 500,
          "temperature": 0.7,
        }),
      );

      String aiResponse;
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        aiResponse = data['choices']?[0]?['message']?['content']?.trim() ?? 'No response';
      } else if (response.statusCode == 401) {
        aiResponse = "API key is invalid. Please check your Groq API key.";
      } else {
        debugPrint('Groq API Error: ${response.statusCode} - ${response.body}');
        aiResponse = "Sorry, I couldn't process your request. Status: ${response.statusCode}";
      }

      if (_userId != null) {
        debugPrint('Saving AI response for user: $_userId');
        await FirebaseFirestore.instance.collection('messages').add({
          'text': aiResponse,
          'isUser': false,
          'timestamp': FieldValue.serverTimestamp(),
          'userId': _userId,
        });
      }

      scrollToBottom();
    } catch (e) {
      debugPrint('Error getting AI response: $e');
      if (_userId != null) {
        await FirebaseFirestore.instance.collection('messages').add({
          'text': "Sorry, I'm having trouble connecting. Error: ${e.toString()}",
          'isUser': false,
          'timestamp': FieldValue.serverTimestamp(),
          'userId': _userId,
        });
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void scrollToBottom() {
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

  Future<void> _trimOldMessages() async {
    if (_userId == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('messages')
          .where('userId', isEqualTo: _userId)
          .get();

      if (snapshot.docs.length > 50) {
        final docs = snapshot.docs.toList()
          ..sort((a, b) {
            final aTime = a['timestamp'] as Timestamp?;
            final bTime = b['timestamp'] as Timestamp?;
            if (aTime == null) return -1;
            if (bTime == null) return 1;
            return bTime.compareTo(aTime);
          });

        for (var doc in docs.sublist(50)) {
          await doc.reference.delete();
        }
      }
    } catch (e) {
      debugPrint('Error trimming messages: $e');
    }
  }

  Widget _buildChatUI() {
    return WillPopScope(
      onWillPop: () async {
        _navigateToHome();
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 1,
          title: const Text(
            "AI Chef Assistant",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: _navigateToHome,
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _clearAllMessages(),
              tooltip: 'Clear chat',
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _userId == null
                    ? const Stream.empty()
                    : FirebaseFirestore.instance
                        .collection('messages')
                        .where('userId', isEqualTo: _userId)
                        .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 60, color: Colors.red),
                          const SizedBox(height: 16),
                          const Text(
                            'Something went wrong',
                            style: TextStyle(fontSize: 16, color: Colors.red),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => _clearAllMessages(),
                            child: const Text('Clear All & Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs;
                  
                  final sortedDocs = docs.toList()
                    ..sort((a, b) {
                      final aTime = a['timestamp'] as Timestamp?;
                      final bTime = b['timestamp'] as Timestamp?;
                      if (aTime == null) return 1;
                      if (bTime == null) return -1;
                      return aTime.compareTo(bTime);
                    });

                  final messages = sortedDocs
                      .map((doc) => ChatMessage(
                            doc['text'] ?? '',
                            doc['isUser'] ?? true,
                            doc['timestamp'] as Timestamp?,
                          ))
                      .toList();

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.chat_bubble_outline, size: 80, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            "Start chatting with AI Chef!",
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return _buildMessageBubble(messages[index]);
                    },
                  );
                },
              ),
            ),
            if (_isLoading) 
              Container(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green),
                    ),
                    SizedBox(width: 12),
                    Text("AI is thinking...", style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            _buildSuggestedPrompts(),
            _buildMessageInput(),
          ],
        ),
      ),
    );
  }

  Future<void> _clearAllMessages() async {
    if (_userId == null) return;
    
    try {
      debugPrint('Clearing all messages for user: $_userId');
      
      final messages = await FirebaseFirestore.instance
          .collection('messages')
          .where('userId', isEqualTo: _userId)
          .get();
      
      debugPrint('Deleting ${messages.docs.length} messages');
      
      for (var doc in messages.docs) {
        await doc.reference.delete();
      }
      
      _hasAddedInitialMessage = false;
      _addInitialMessage();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chat cleared successfully')),
        );
      }
    } catch (e) {
      debugPrint('Error clearing messages: $e');
    }
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final bool isAi = !message.isUser;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: Row(
        mainAxisAlignment:
            isAi ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isAi)
            Container(
              padding: const EdgeInsets.all(6),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.green.shade200),
              ),
              child: const Icon(Icons.kitchen, size: 18, color: Colors.green),
            ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isAi ? Colors.grey.shade100 : Colors.green.shade400,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                message.text,
                style: TextStyle(color: isAi ? Colors.black87 : Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestedPrompts() {
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _buildPromptButton("What should I cook with chicken?"),
          _buildPromptButton("Substitute for bread crumbs?"),
          _buildPromptButton("How do I chop an onion?"),
        ],
      ),
    );
  }

  Widget _buildPromptButton(String text) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
        onPressed: () {
          _textController.text = text;
          _sendMessage();
        },
        child: Text(text, style: const TextStyle(fontSize: 14)),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        color: Colors.white,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              onSubmitted: (text) {
                _sendMessage();
              },
              decoration: InputDecoration(
                hintText: "Type your message...",
                fillColor: Colors.grey.shade100,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: Colors.green,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _sendMessage,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildUpsellUI() {
    return WillPopScope(
      onWillPop: () async {
        _navigateToHome();
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: _navigateToHome,
          ),
          title: const Text(
            "Premium Feature",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(30),
                decoration: const BoxDecoration(
                  color: Color(0xFFDFFFE1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.smart_toy, size: 60, color: Colors.green),
              ),
              const SizedBox(height: 20),
              const Text(
                "AI Chef Assistant (Premium)",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                "Get instant cooking tips, ingredient substitutions, and meal planning advice!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.green),
              ),
              const SizedBox(height: 30),
              _premiumBox(),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (_userId == null) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PaymentPage(
                        onPaymentSuccess: () async {
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(_userId)
                              .set({'isPremium': true}, SetOptions(merge: true));
                          setState(() {
                            _isPremium = true;
                          });
                          if (!_hasAddedInitialMessage) {
                            _addInitialMessage();
                            _hasAddedInitialMessage = true;
                          }
                        },
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size(double.infinity, 55),
                ),
                child: const Text(
                  "Upgrade to Premium",
                  style:
                      TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _premiumBox() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.1),
              spreadRadius: 1,
              blurRadius: 6)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text("Unlock Your Culinary Potential",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 20),
          PremiumItem(
            title: "Personalized Recipes",
            subtitle: "Suggestions based on your pantry and preferences.",
          ),
          SizedBox(height: 15),
          PremiumItem(
            title: "Cooking Guidance",
            subtitle: "Step-by-step help for any recipe, anytime.",
          ),
          SizedBox(height: 15),
          PremiumItem(
            title: "Reduce Food Waste",
            subtitle: "Smart ideas to use ingredients before they spoil.",
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _isPremium ? _buildChatUI() : _buildUpsellUI();
  }
}

class PremiumItem extends StatelessWidget {
  final String title;
  final String subtitle;

  const PremiumItem({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: const TextStyle(fontSize: 15, color: Colors.black54)),
            ],
          ),
        )
      ],
    );
  }
}
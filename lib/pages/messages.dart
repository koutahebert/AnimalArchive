import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:animal_archive/widgets/app_bar.dart';
import 'package:animal_archive/services/firestore_chat_service.dart';

class MessagesPage extends StatefulWidget {
  final String friendUid;
  final String friendDisplayName;

  const MessagesPage({
    super.key,
    required this.friendUid,
    required this.friendDisplayName,
  });

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  // Firestore chat service helper instance to handle sending, receiving and streaming messages between 2 users.
  final _chatService = FirestoreChatService();
  // Textbox for user input
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  // For the current sender's user id. 
  late final String _myUid;

  @override
  void initState() {
    super.initState();
    // Gets the current user's user ID
    _myUid = FirebaseAuth.instance.currentUser!.uid;
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // To send a message to another friend. Gets called when the user clicks the Send button (for the messages).
  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    await _chatService.sendMessage(
      senderUid: _myUid,
      receiverUid: widget.friendUid,
      text: text,
    );

    _controller.clear();

  }

  Widget _buildBubble(ChatMessage msg) {
    // For the current user (sender).
    final isMe = msg.senderUid == _myUid;
    // Aligns messages sent by the current sender with _myUid to the right side of the page.
    final align = isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bgColor = isMe ? Colors.green : Colors.grey.shade200;
    final textColor = isMe ? Colors.white : Colors.black87;
    final radius = BorderRadius.only(
      // Rounds the corners for each of the message bubbles.
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(isMe ? 16 : 4),
      bottomRight: Radius.circular(isMe ? 4 : 16),
    );

    // Returns the text bubble.
    return Column(
      crossAxisAlignment: align,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: radius,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            child: Column(
              crossAxisAlignment: align,
              children: [
                Text(msg.text, style: TextStyle(color: textColor)),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopNavBar(title: widget.friendDisplayName),
      body: Column(
        children: [
          Expanded(
            // Streams messages between the current sending and receiving users on their respective accounts.
            child: StreamBuilder<List<ChatMessage>>(
              stream: _chatService.streamMessages(userUid: _myUid, friendUid: widget.friendUid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final msgs = snapshot.data ?? [];

                //if (msgs.isEmpty) {
                  //return const SizedBox();
                //}

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: msgs.length,
                  // Returns users typed messages inside a message box.
                  itemBuilder: (context, i) {
                    final m = msgs[i];
                    return _buildBubble(m);
                  },
                );
              },
            ),
          ),

          // The Inputted messages textfield area.
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Message ${widget.friendDisplayName}',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _sendMessage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 45, 110, 47),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Icon(Icons.send),
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}



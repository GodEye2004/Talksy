import 'package:flutter/material.dart';
import 'package:rivium_chat/rivium_chat.dart';
import 'package:rivium_chat_ui/rivium_chat_ui.dart';

class CustomChatScreen extends StatelessWidget {
  final Room room;
  final String chatName;

  const CustomChatScreen({
    Key? key,
    required this.room,
    required this.chatName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    String currentUserId = '';
    try {
      final client = RiviumChatScope.of(context);
      currentUserId = client.config.userId;
    } catch (e) {
      // fallback
    }
    
    return ChatScreen(
      roomId: room.id,
      currentUserId: currentUserId,
    );
  }
}

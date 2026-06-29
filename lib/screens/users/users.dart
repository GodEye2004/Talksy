import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talksy/models/contact.dart';
import 'package:talksy/screens/chat_screen.dart';
import 'package:talksy/services/chat_service.dart';

class Users extends StatefulWidget {
  const Users({super.key});

  @override
  State<Users> createState() => _UsersState();
}

class _UsersState extends State<Users> {
  late Future<List<Contact>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  void _loadUsers() {
    setState(() {
      _usersFuture = Future.value(Contact.loadAll());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Users")),
      body: FutureBuilder<List<Contact>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = snapshot.data ?? [];

          if (users.isEmpty) {
            return const Center(child: Text("No saved users yet"));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];

              return ListTile(
                leading: CircleAvatar(
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : "?",
                  ),
                ),
                title: Text(user.name),
                subtitle: Text("@${user.id}"),
                onTap: () async {
                  final chatService = context.read<ChatService>();
                  final myId = chatService.client.config.userId;

                  if (user.id == myId) return;

                  final parts = [myId, user.id]..sort();
                  final roomExternalId = parts.join('-');

                  final room = await chatService.getOrCreateRoom(
                    contactExternalId: user.id,
                    contactDisplayName: user.name,
                    roomExternalId: roomExternalId,
                  );

                  if (!mounted) return;

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CustomChatScreen(room: room, chatName: user.name),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

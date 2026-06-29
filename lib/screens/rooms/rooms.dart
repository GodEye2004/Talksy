import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rivium_chat/rivium_chat.dart' hide ConnectionState;
import 'package:talksy/models/contact.dart';
import 'package:talksy/screens/chat_screen.dart';
import 'package:talksy/services/chat_service.dart';

class Rooms extends StatefulWidget {
  const Rooms({super.key});

  @override
  State<Rooms> createState() => _RoomsState();
}

class _RoomsState extends State<Rooms> {
  late Future<List<Room>> _roomsFuture;
  ChatService get chatService => context.read<ChatService>();

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  void _loadRooms() {
    final chatService = context.read<ChatService>();

    setState(() {
      _roomsFuture = chatService.client.listRooms();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Room>>(
      future: _roomsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }

        final rooms = snapshot.data ?? [];

        if (rooms.isEmpty) {
          return const Center(child: Text("No conversations yet"));
        }

        return ListView.builder(
          itemCount: rooms.length,
          itemBuilder: (context, index) {
            final room = rooms[index];

            // Find the other participant
            final otherUser = room.participants.firstWhere(
              (p) => p.externalUserId != chatService.client.config.userId,
            );

            // Lookup saved contact in Hive
            final contact = Contact.loadAll().cast<Contact?>().firstWhere(
              (c) => c?.id == otherUser.externalUserId,
              orElse: () => null,
            );

            final displayName = contact?.name ?? otherUser.displayName;
            final avatar = contact?.avatarUrl ?? '';

            return ListTile(
              leading: CircleAvatar(
                backgroundImage: avatar.isNotEmpty
                    ? NetworkImage(avatar)
                    : null,
                child: avatar.isEmpty
                    ? Text(
                        displayName!.isNotEmpty
                            ? displayName[0].toUpperCase()
                            : '?',
                      )
                    : null,
              ),
              title: Text(displayName!),
              // subtitle: Text(
              //   room.lastMessage.content ?? '',
              //   maxLines: 1,
              //   overflow: TextOverflow.ellipsis,
              // ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CustomChatScreen(room: room, chatName: displayName),
                  ),
                ).then((_) => _loadRooms());
              },
            );
          },
        );
      },
    );
  }
}

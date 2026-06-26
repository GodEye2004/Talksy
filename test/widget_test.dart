// // This is a basic Flutter widget test.
// //
// // To perform an interaction with a widget in your test, use the WidgetTester
// // utility in the flutter_test package. For example, you can send tap and scroll
// // gestures. You can also use WidgetTester to find child widgets in the widget
// // tree, read text, and verify that the values of widget properties are correct.

// import 'package:flutter/material.dart';
// import 'package:flutter_test/flutter_test.dart';

// import 'package:talksy/main.dart';

// void main() {
//   testWidgets('Counter increments smoke test', (WidgetTester tester) async {
//     // Build our app and trigger a frame.
//     await tester.pumpWidget(const MyApp());

//     // Verify that our counter starts at 0.
//     expect(find.text('0'), findsOneWidget);
//     expect(find.text('1'), findsNothing);

//     // Tap the '+' icon and trigger a frame.
//     await tester.tap(find.byIcon(Icons.add));
//     await tester.pump();

//     // Verify that our counter has incremented.
//     expect(find.text('0'), findsNothing);
//     expect(find.text('1'), findsOneWidget);
//   });
// }

// chatService.isConnected
//           ? FutureBuilder<List<Room>>(
//               future: _roomsFuture,
//               builder: (context, snapshot) {
//                 if (snapshot.connectionState == ConnectionState.waiting) {
//                   return const Center(child: CircularProgressIndicator());
//                 }
//                 if (snapshot.hasError) {
//                   return Center(child: Text('Error: ${snapshot.error}'));
//                 }

//                 final rooms = snapshot.data ?? [];
//                 if (rooms.isEmpty) {
//                   return const Center(
//                     child: Text(
//                       'No chats yet. Tap to find someone by username!',
//                     ),
//                   );
//                 }

//                 return RefreshIndicator(
//                   onRefresh: () async => _loadRooms(),
//                   child: ListView.builder(
//                     itemCount: rooms.length,
//                     itemBuilder: (ctx, index) {
//                       final room = rooms[index];
//                       String chatName = room.name ?? 'Chat';
//                       if (room.type == RoomType.direct) {
//                         final myId = chatService.client.config.userId;
//                         try {
//                           final other = room.participants.firstWhere(
//                             (p) => p.externalUserId != myId,
//                           );
//                           chatName = other.displayName ?? other.externalUserId;
//                         } catch (_) {}
//                       }
//                       // in here we see chat room list?
//                       return ChatRoomListTile(
//                         room: room,
//                         currentUserId: chatService.client.config.userId,
//                         onTap: () {
//                           Navigator.of(context)
//                               .push(
//                                 MaterialPageRoute(
//                                   builder: (_) => CustomChatScreen(
//                                     room: room,
//                                     chatName: chatName,
//                                   ),
//                                 ),
//                               )
//                               .then((_) => _loadRooms());
//                         },
//                       );
//                     },
//                   ),
//                 );
//               },
//             )
//           : const Center(child: CircularProgressIndicator()),


 // floatingActionButton: FloatingActionButton(
      //   onPressed: _showCreateGroupDialog,
      //   tooltip: 'Create Group',
      //   child: const Icon(Icons.group_add),
      // ),


      // ─── Create Group ─────────────────────────────────────────────────────────

  // void _showCreateGroupDialog() {
  //   final _groupNameController = TextEditingController();
  //   // Load saved contacts to pick participants
  //   final savedContacts = Contact.loadAll();

  //   showDialog(
  //     context: context,
  //     builder: (dialogContext) {
  //       return AlertDialog(
  //         title: const Text('Create Group'),
  //         content: TextField(
  //           controller: _groupNameController,
  //           decoration: const InputDecoration(hintText: 'Group Name'),
  //         ),
  //         actions: [
  //           TextButton(
  //             onPressed: () => Navigator.pop(dialogContext),
  //             child: const Text('Cancel'),
  //           ),
  //           ElevatedButton(
  //             onPressed: () async {
  //               final name = _groupNameController.text.trim();
  //               if (name.isNotEmpty) {
  //                 final chatService = context.read<ChatService>();
  //                 Navigator.pop(dialogContext);

  //                 // Use saved contacts as participants (or hard-code for now)
  //                 final participants = savedContacts
  //                     .map(
  //                       (c) => {'externalUserId': c.id, 'displayName': c.name},
  //                     )
  //                     .toList();

  //                 final room = await chatService.createGroupRoom(
  //                   groupName: name,
  //                   participants: participants,
  //                 );

  //                 if (mounted) {
  //                   Navigator.of(context).push(
  //                     MaterialPageRoute(
  //                       builder: (_) =>
  //                           CustomChatScreen(room: room, chatName: name),
  //                     ),
  //                   );
  //                 }
  //               }
  //             },
  //             child: const Text('Create'),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  // Find or create a group room
  // Future<Room> createGroupRoom({
  //   required String groupName,
  //   required List<Map<String, String>> participants,
  // }) async {
  //   final allParticipants = [
  //     {
  //       'externalUserId': client.config.userId,
  //       'displayName': client.config.userInfo?['displayName'] ?? 'Me',
  //     },
  //     ...participants,
  //   ];
  //   final room = await client.findOrCreateRoom(
  //     externalId: groupName.toLowerCase().replaceAll(' ', '-'),
  //     type: RoomType.group,
  //     metadata: {'name': groupName},
  //     participants: allParticipants,
  //   );
  //   return room;
  // }

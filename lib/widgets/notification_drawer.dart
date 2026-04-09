import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../screens/video_call_screen.dart';

class NotificationDrawer extends StatelessWidget {
  const NotificationDrawer({super.key});

  // --- LOGIC: CLEAR ALL NOTIFICATIONS ---
  void _showClearConfirmation(BuildContext context, String? uid) {
    if (uid == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Clear History?"),
        content: const Text(
          "This will permanently delete all notification records.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
            ),
            onPressed: () async {
              Navigator.pop(context); // Close dialog

              final instance = FirebaseFirestore.instance;
              final batch = instance.batch();

              var collection = instance
                  .collection('users')
                  .doc(uid)
                  .collection('inbox');
              var snapshots = await collection.get();

              for (var doc in snapshots.docs) {
                batch.delete(doc.reference);
              }

              await batch.commit();
              debugPrint("🧹 Notification Vault Cleared");
            },
            child: const Text(
              "Clear All",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.85,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          bottomLeft: Radius.circular(25),
        ),
      ),
      child: Column(
        children: [
          // HEADER WITH BRAND COLOR & CLEAR BUTTON
          Container(
            padding: const EdgeInsets.only(
              top: 60,
              left: 20,
              right: 20,
              bottom: 25,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF635BFF), Color(0xFF4F46E5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(bottomLeft: Radius.circular(30)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Activity Center",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Stay updated with your care",
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
                Row(
                  children: [
                    // CLEAR BUTTON
                    IconButton(
                      tooltip: "Clear All",
                      icon: const Icon(
                        Icons.delete_sweep_outlined,
                        color: Colors.white70,
                      ),
                      onPressed: () => _showClearConfirmation(context, uid),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_fullscreen_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // NOTIFICATION STREAM
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('inbox')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  itemCount: snapshot.data!.docs.length,
                  separatorBuilder: (context, index) => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Divider(height: 1, color: Color(0xFFEEEEEE)),
                  ),
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    bool isRead = data['read'] ?? false;

                    return _buildNotificationTile(context, doc, data, isRead);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTile(
    BuildContext context,
    DocumentSnapshot doc,
    Map<String, dynamic> data,
    bool isRead,
  ) {
    DateTime date = (data['createdAt'] as Timestamp).toDate();
    String formattedTime = DateFormat('jm').format(date);

    IconData leadingIcon = Icons.notifications_outlined;
    Color iconColor = Colors.blueGrey;

    if (data['type'] == 'appointment_start') {
      leadingIcon = Icons.video_call_rounded;
      iconColor = Colors.green;
    } else if (data['type'] == 'new_request') {
      leadingIcon = Icons.calendar_today_rounded;
      iconColor = Colors.orange;
    }

    return Container(
      color: isRead ? Colors.transparent : Colors.blue.withOpacity(0.04),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundColor: iconColor.withOpacity(0.1),
              child: Icon(leadingIcon, color: iconColor),
            ),
            if (!isRead)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  height: 12,
                  width: 12,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          data['title'] ?? 'Update',
          style: TextStyle(
            fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
            fontSize: 15,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['body'] ?? '',
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 6),
            Text(
              formattedTime,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        onTap: () {
          doc.reference.update({'read': true});

          if (data['type'] == 'appointment_start') {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => VideoConsultationScreen(
                  sessionId: data['appointmentId'],
                  doctorName: data['doctorName'] ?? 'Doctor',
                  appId: '',
                  token: '',
                  collectionPath: data['collectionPath'] ?? 'appointments',
                ),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.notifications_off_rounded,
              size: 50,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            "All Caught Up!",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            "No new notifications at the moment.",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_room_screen.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final String? currentUid = FirebaseAuth.instance.currentUser?.uid;

  // NEW PALETTE: Matches the Chat Room for a perfect, professional flow
  final Color clinicalBlue = const Color(0xFF1E3A8A);
  final Color brandPurple = const Color(0xFF635BFF);
  final Color backgroundGrey = const Color(0xFFF8FAFC);

  final List<Tab> tabs = const [
    Tab(text: "Doctors"),
    Tab(text: "Support"),
    Tab(text: "HelixAI"),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- 1. PROFESSIONAL DOCTORS LIST (UNIQUE ENTITY FILTER) ---
  Widget _doctorsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: currentUid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            Icons.chat_bubble_outline,
            "No conversations yet",
          );
        }

        // --- THE "UNIQUE DOCTOR" ENGINE ---
        final Map<String, Map<String, dynamic>> uniqueDoctors = {};
        for (var doc in snapshot.data!.docs) {
          var data = doc.data() as Map<String, dynamic>;
          String dId = data['doctorId'] ?? "";
          if (dId.isNotEmpty && !uniqueDoctors.containsKey(dId)) {
            uniqueDoctors[dId] = data;
          }
        }
        final List<Map<String, dynamic>> doctorList = uniqueDoctors.values
            .toList();

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 20),
          itemCount: doctorList.length,
          itemBuilder: (context, index) {
            var data = doctorList[index];
            String docName = data['doctorName'] ?? "Specialist";
            String doctorId = data['doctorId'] ?? "";

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                // Using the Clinical Blue instead of Navy/Black
                color: clinicalBlue,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: clinicalBlue.withAlpha(40),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white.withAlpha(30),
                  backgroundImage: data['doctorImage'] != null
                      ? NetworkImage(data['doctorImage'])
                      : null,
                  child: data['doctorImage'] == null
                      ? const Icon(
                          Icons.person,
                          color: Colors.white70,
                          size: 28,
                        )
                      : null,
                ),
                title: Text(
                  docName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  data['specialty'] ?? "Medical Professional",
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                trailing: CircleAvatar(
                  backgroundColor: brandPurple,
                  radius: 18,
                  child: const Icon(
                    Icons.chevron_right,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatRoomScreen(
                        receiverId: doctorId,
                        receiverName: docName,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(IconData iconData, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(iconData, size: 70, color: Colors.grey.shade300),
          const SizedBox(height: 15),
          Text(
            message,
            style: TextStyle(fontSize: 18, color: Colors.blueGrey.shade300),
          ),
        ],
      ),
    );
  }

  // --- 2. SUPPORT TAB ---
  Widget _supportTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSupportTile(
          Icons.headset_mic,
          "Live Chat Support",
          "Average wait: 2 mins",
        ),
        _buildSupportTile(
          Icons.help_outline,
          "FAQs",
          "Common questions answered",
        ),
      ],
    );
  }

  Widget _buildSupportTile(IconData icon, String title, String sub) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: brandPurple),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(sub),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {},
      ),
    );
  }

  // --- 3. HELIX AI TAB ---
  Widget _aiTab() {
    return Center(
      child: _buildEmptyState(
        Icons.auto_awesome,
        "HelixAI is analyzing your health data...",
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundGrey, // Soft off-white background
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        title: const Text(
          "Communication Hub",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        backgroundColor: brandPurple,
        bottom: TabBar(
          controller: _tabController,
          tabs: tabs,
          indicatorWeight: 4,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_doctorsTab(), _supportTab(), _aiTab()],
      ),
    );
  }
}

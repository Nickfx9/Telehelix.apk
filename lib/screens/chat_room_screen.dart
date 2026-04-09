import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ChatRoomScreen extends StatefulWidget {
  final String? appointmentId;
  final String receiverId;
  final String receiverName;

  const ChatRoomScreen({
    super.key,
    this.appointmentId,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _messageController = TextEditingController();
  final String currentUid = FirebaseAuth.instance.currentUser!.uid;

  final Color clinicalBlue = const Color(0xFF1E3A8A);
  final Color brandPurple = const Color(0xFF635BFF);
  final Color surfaceWhite = const Color(0xFFF1F5F9);

  File? _imagePreview;
  bool _isUploading = false;

  String get roomId {
    List<String> ids = [currentUid, widget.receiverId];
    ids.sort();
    return "chat_${ids.join("_")}";
  }

  String get chatPath {
    if (widget.appointmentId != null && widget.appointmentId!.isNotEmpty) {
      return 'appointments/${widget.appointmentId}/messages';
    } else {
      return 'community_chats/$roomId/messages';
    }
  }

  void _setTypingStatus(bool isTyping) {
    if (widget.appointmentId == null) {
      FirebaseFirestore.instance.collection('community_chats').doc(roomId).set({
        'isPatientTyping': isTyping,
      }, SetOptions(merge: true));
    }
  }

  Future<void> _handleImageSelection() async {
    final picker = ImagePicker();
    _setTypingStatus(false);
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (pickedFile != null) {
      setState(() => _imagePreview = File(pickedFile.path));
    }
  }

  void _sendMessage() async {
    final String text = _messageController.text.trim();

    if (_imagePreview != null) {
      setState(() => _isUploading = true);
      String fileName =
          'chat_files/${DateTime.now().millisecondsSinceEpoch}.jpg';
      try {
        UploadTask uploadTask = FirebaseStorage.instance
            .ref()
            .child(fileName)
            .putFile(_imagePreview!);
        TaskSnapshot snapshot = await uploadTask;
        String downloadUrl = await snapshot.ref.getDownloadURL();

        _finalizeMessage(
          text: text.isEmpty ? "📷 Image Sent" : text,
          imageUrl: downloadUrl,
          type: "image",
        );

        setState(() {
          _imagePreview = null;
          _isUploading = false;
        });
        _messageController.clear();
      } catch (e) {
        setState(() => _isUploading = false);
        debugPrint("❌ UPLOAD ERROR: $e");
      }
    } else if (text.isNotEmpty) {
      _messageController.clear();
      _setTypingStatus(false);
      _finalizeMessage(
        text: text,
        type: widget.appointmentId != null ? 'consultation' : 'advice',
      );
    }
  }

  void _finalizeMessage({
    required String text,
    String? imageUrl,
    required String type,
  }) async {
    try {
      await FirebaseFirestore.instance.collection(chatPath).add({
        'senderId': currentUid,
        'receiverId': widget.receiverId,
        'text': text,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'type': type,
      });

      if (widget.appointmentId == null) {
        await FirebaseFirestore.instance
            .collection('community_chats')
            .doc(roomId)
            .update({
              'unreadCount': FieldValue.increment(1),
              'lastMessage': text,
              'lastMessageTime': FieldValue.serverTimestamp(),
            });
      }
    } catch (e) {
      debugPrint("❌ DB UPDATE ERROR: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: clinicalBlue,
      appBar: AppBar(
        backgroundColor: clinicalBlue,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: _buildAppBarTitle(),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: surfaceWhite,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
                child: _buildMessageList(),
              ),
            ),
          ),
          if (_imagePreview != null) _buildImagePreviewBar(),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildAppBarTitle() {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: Colors.white.withAlpha(40),
          child: const Icon(Icons.person, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.receiverName,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('community_chats')
                    .doc(roomId)
                    .snapshots(),
                builder: (context, snapshot) {
                  bool typing =
                      snapshot.hasData &&
                      snapshot.data!.exists &&
                      (snapshot.data!['isDoctorTyping'] ?? false);
                  return Text(
                    typing ? "Doctor is typing..." : "Secure Clinical Room",
                    style: TextStyle(
                      fontSize: 11,
                      color: typing ? Colors.greenAccent : Colors.white70,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(chatPath)
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var data = snapshot.data!.docs[index];
            bool isMe = data['senderId'] == currentUid;
            return data['type'] == 'image'
                ? _buildImageBubble(data['imageUrl'], isMe)
                : _buildMessageBubble(data['text'], isMe);
          },
        );
      },
    );
  }

  Widget _buildImagePreviewBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.black12)),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  _imagePreview!,
                  height: 80,
                  width: 80,
                  fit: BoxFit.cover,
                ),
              ),
              if (_isUploading)
                const Positioned.fill(
                  child: Center(child: CircularProgressIndicator()),
                ),
              Positioned(
                right: -10,
                top: -10,
                child: IconButton(
                  icon: const CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.red,
                    child: Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                  onPressed: () => setState(() => _imagePreview = null),
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          const Expanded(
            child: Text(
              "Ready to send medical photo...",
              style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 12,
        top: 12,
        left: 10,
        right: 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.camera_alt_rounded, color: clinicalBlue, size: 28),
            onPressed: _handleImageSelection,
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TextField(
                controller: _messageController,
                onChanged: (val) => _setTypingStatus(val.isNotEmpty),
                decoration: const InputDecoration(
                  hintText: "Enter clinical message...",
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: CircleAvatar(
              backgroundColor: brandPurple,
              radius: 24,
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageBubble(String url, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(url),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isMe ? brandPurple : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          style: TextStyle(color: isMe ? Colors.white : Colors.black87),
        ),
      ),
    );
  }
}

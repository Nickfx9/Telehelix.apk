import 'dart:async'; // REQUIRED for StreamSubscription
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:connectivity_plus/connectivity_plus.dart'; // REQUIRED: Add to pubspec.yaml
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class VideoConsultationScreen extends StatefulWidget {
  final String sessionId;
  final String doctorName;
  final String appId;
  final String token;
  final String collectionPath;

  const VideoConsultationScreen({
    super.key,
    required this.sessionId,
    required this.doctorName,
    required this.appId,
    required this.token,
    this.collectionPath = 'appointments',
  });

  @override
  State<VideoConsultationScreen> createState() =>
      _VideoConsultationScreenState();
}

class _VideoConsultationScreenState extends State<VideoConsultationScreen> {
  int? _remoteUid;
  bool _localUserJoined = false;
  bool _muted = false;
  bool _videoDisabled = false;
  late RtcEngine _engine;

  bool _isFetching = true;
  late String _activeAppId;
  late String _activeToken;
  bool _isEngineInitialized = false;

  // --- RECOVERY & HEARTBEAT TOOLS ---
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<DocumentSnapshot>? _heartbeatSubscription; // NEW: Watcher
  bool _isReconnecting = false;

  @override
  void initState() {
    super.initState();
    _setupNetworkWatcher();
    _setupHeartbeatWatcher(); // NEW: Start monitoring doctor
    _prepareCredentialsAndInit();
  }

  // --- NEW: THE DOCTOR REAPER (Heartbeat Listener) ---
  void _setupHeartbeatWatcher() {
    final String path = widget.collectionPath.isEmpty
        ? 'sessions'
        : widget.collectionPath;

    _heartbeatSubscription = FirebaseFirestore.instance
        .collection(path)
        .doc(widget.sessionId)
        .snapshots()
        .listen((snapshot) {
          if (snapshot.exists && mounted) {
            final data = snapshot.data() as Map<String, dynamic>;

            // Check if call was ended remotely first
            if (data['status'] == 'ended') {
              _endCall();
              return;
            }

            // Check Heartbeat pulse
            final Timestamp? lastActive = data['doctorLastActive'];
            if (lastActive != null) {
              final DateTime now = DateTime.now();
              final int difference = now
                  .difference(lastActive.toDate())
                  .inSeconds;

              // If doctor hasn't pulsed in 45 seconds, safety exit
              if (difference > 45 && _localUserJoined) {
                debugPrint(
                  "🛑 Doctor Heartbeat Lost ($difference s). Safety Exit.",
                );
                _endCall();
              }
            }
          }
        });
  }

  // Hardware-level network watcher
  void _setupNetworkWatcher() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> result,
    ) {
      if (result.contains(ConnectivityResult.none)) {
        setState(() => _isReconnecting = true);
        debugPrint("📡 Hardware: Network connection lost.");
      } else {
        if (_isReconnecting) {
          debugPrint("📡 Hardware: Network restored. Triggering Recovery...");
          _handleRecovery();
        }
      }
    });
  }

  Future<void> _handleRecovery() async {
    if (!_isEngineInitialized) return;

    try {
      await _engine.leaveChannel();
      await Future.delayed(const Duration(milliseconds: 500));
      await _engine.joinChannel(
        token: _activeToken,
        channelId: widget.sessionId,
        uid: 2,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
        ),
      );
    } catch (e) {
      debugPrint("Recovery Attempt Failed: $e");
    }
  }

  Future<void> _safeInitEngine() async {
    if (_isEngineInitialized) {
      try {
        await _engine.leaveChannel();
        await _engine.release();
      } catch (e) {
        debugPrint("⚠️ Error releasing previous engine: $e");
      }
      _isEngineInitialized = false;
    }
    await _initAgora();
  }

  Future<void> _prepareCredentialsAndInit() async {
    if (widget.appId.isEmpty || widget.token.isEmpty) {
      try {
        final String path = widget.collectionPath.isEmpty
            ? 'sessions'
            : widget.collectionPath;

        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection(path)
            .doc(widget.sessionId)
            .get();

        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          _activeAppId = data['agoraAppId'] ?? '';
          _activeToken = data['patientToken'] ?? '';

          if (_activeToken.isEmpty)
            throw Exception("Call not yet initialized by backend.");
        } else {
          throw Exception("Session not found in '$path' collection.");
        }
      } catch (e) {
        debugPrint("❌ Auto-Fetch Failed: $e");
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Connection error: $e")));
          Navigator.pop(context);
        }
        return;
      }
    } else {
      _activeAppId = widget.appId;
      _activeToken = widget.token;
    }

    if (mounted) {
      setState(() => _isFetching = false);
      await _safeInitEngine();
    }
  }

  Future<void> _initAgora() async {
    try {
      await WakelockPlus.enable();
      await [Permission.microphone, Permission.camera].request();

      _engine = createAgoraRtcEngine();
      await _engine.initialize(
        RtcEngineContext(
          appId: _activeAppId,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      _isEngineInitialized = true;

      _engine.registerEventHandler(
        RtcEngineEventHandler(
          onConnectionStateChanged: (connection, state, reason) {
            if (state == ConnectionStateType.connectionStateReconnecting ||
                state == ConnectionStateType.connectionStateFailed) {
              if (mounted) {
                setState(() => _isReconnecting = true);
              }
            } else if (state == ConnectionStateType.connectionStateConnected) {
              if (mounted) {
                setState(() => _isReconnecting = false);
              }
            }
          },
          onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
            setState(() => _localUserJoined = true);
            _engine.setEnableSpeakerphone(true);
          },
          onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
            setState(() => _remoteUid = remoteUid);
          },
          onUserOffline: (connection, remoteUid, reason) {
            setState(() => _remoteUid = null);
          },
          onError: (ErrorCodeType err, String msg) {
            debugPrint("Agora Error: $err - $msg");
          },
        ),
      );

      await _engine.enableVideo();
      await _engine.startPreview();

      await _engine.joinChannel(
        token: _activeToken,
        channelId: widget.sessionId,
        uid: 2,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
    } catch (e) {
      debugPrint("CRITICAL INIT ERROR: $e");
    }
  }

  void _switchCamera() async {
    if (_isEngineInitialized) await _engine.switchCamera();
  }

  void _endCall() {
    if (mounted) {
      WakelockPlus.disable();
      if (_isEngineInitialized) _engine.leaveChannel();
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _connectivitySubscription?.cancel();
    _heartbeatSubscription?.cancel(); // NEW: Stop listening
    if (_isEngineInitialized) {
      _engine.release();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isFetching) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Colors.blueAccent),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(child: _remoteVideo()),

          // Reconnecting Overlay
          if (_isReconnecting)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.orange),
                    const SizedBox(height: 16),
                    const Text(
                      "Reconnecting...",
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                    const Text(
                      "Please check your internet signal",
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

          Positioned(
            right: 20,
            top: 60,
            child: Container(
              width: 110,
              height: 150,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24, width: 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _localUserJoined
                    ? AgoraVideoView(
                        controller: VideoViewController(
                          rtcEngine: _engine,
                          canvas: const VideoCanvas(uid: 0),
                        ),
                      )
                    : const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),

          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildControlButton(
                  icon: _muted ? Icons.mic_off : Icons.mic,
                  color: _muted ? Colors.red : Colors.white24,
                  onPressed: () {
                    setState(() => _muted = !_muted);
                    if (_isEngineInitialized)
                      _engine.muteLocalAudioStream(_muted);
                  },
                ),
                _buildControlButton(
                  icon: Icons.flip_camera_ios,
                  color: Colors.white24,
                  onPressed: _switchCamera,
                ),
                _buildControlButton(
                  icon: Icons.call_end,
                  color: Colors.redAccent,
                  onPressed: _endCall,
                ),
                _buildControlButton(
                  icon: _videoDisabled ? Icons.videocam_off : Icons.videocam,
                  color: _videoDisabled ? Colors.red : Colors.white24,
                  onPressed: () {
                    setState(() => _videoDisabled = !_videoDisabled);
                    if (_isEngineInitialized)
                      _engine.muteLocalVideoStream(_videoDisabled);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return RawMaterialButton(
      onPressed: onPressed,
      shape: const CircleBorder(),
      fillColor: color,
      padding: const EdgeInsets.all(12),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }

  Widget _remoteVideo() {
    if (_remoteUid != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: _engine,
          canvas: VideoCanvas(
            uid: _remoteUid,
            renderMode: RenderModeType.renderModeFit,
          ),
          connection: RtcConnection(channelId: widget.sessionId),
        ),
      );
    } else {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Colors.blueAccent),
          const SizedBox(height: 24),
          const Text(
            "Waiting for Dr...",
            style: TextStyle(color: Colors.white),
          ),
        ],
      );
    }
  }
}

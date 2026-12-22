import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/repo.dart';


class CallPage extends StatefulWidget { const CallPage({super.key});
  @override State<CallPage> createState() => _CallPageState(); }
class _CallPageState extends State<CallPage> {
  Room? room;
  EventsListener<RoomEvent>? listener;
  bool mic = true, cam = true;
  String? error;
  @override void initState() { super.initState(); join(); }
  Future<void> join() async {
    try {
      final res = await AppConfig.supabase.functions.invoke('create-livekit-token', body: {'conversation_id': 'general', 'type': 'video'});
      final token = res.data['token'] as String;
      room = Room();
      listener = room!.createListener();
      listener!.on<TrackSubscribedEvent>((e) => setState(() {}));
      listener!.on<ParticipantDisconnectedEvent>((e) => setState(() {}));
      await room!.connect(AppConfig.livekitUrl, token);
      for (final p in room!.remoteParticipants.values) { for (final t in p.videoTracks.values) { if (t is RemoteVideoTrack) t.start(); } }
      setState(() {});
    } catch (e) { setState(() => error = e.toString()); }
  }
  @override void dispose() { listener?.dispose(); room?.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Video qo\'ng\'iroq')), body: Center(child: error != null ? Text(error!) : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Expanded(child: room == null ? const Center(child: CircularProgressIndicator()) : const Center(child: Icon(Icons.videocam, size: 80, color: AppTheme.primary))),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      FloatingActionButton(heroTag: 'mic', child: Icon(mic ? Icons.mic : Icons.mic_off), onPressed: () async { final tracks = room?.localParticipant?.audioTracks.values.toList() ?? []; for (final t in tracks) { await (t as LocalAudioTrack).setMuted(mic); } setState(() => mic = !mic); }),
      const SizedBox(width: 20),
      FloatingActionButton(heroTag: 'cam', child: Icon(cam ? Icons.videocam : Icons.videocam_off), onPressed: () async { final tracks = room?.localParticipant?.videoTracks.values.toList() ?? []; for (final t in tracks) { await (t as LocalVideoTrack).setMuted(cam); } setState(() => cam = !cam); }),
      const SizedBox(width: 20),
      FloatingActionButton(heroTag: 'end', backgroundColor: Colors.red, child: const Icon(Icons.call_end), onPressed: () async { await room?.disconnect(); if (mounted) Navigator.pop(context); }),
    ]), const SizedBox(height: 24),
  ])));
}

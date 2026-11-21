import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:livekit_client/livekit_client.dart' hide Session;
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../design/kit.dart';
import '../session.dart';
import '../student_rules.dart';

class MeetingPage extends StatefulWidget {
  const MeetingPage({super.key, required this.session, required this.sessionId});
  final Session session;
  final String sessionId;

  @override
  State<MeetingPage> createState() => _MeetingPageState();
}

class _MeetingPageState extends State<MeetingPage> {
  Room? room;
  EventsListener<RoomEvent>? listener;
  String error = '';
  String status = '';
  String environment = '';
  String chatPath = '';
  bool raised = false;
  bool leaving = false;
  final messages = <String>[];
  final announcements = <String>[];
  final hands = <String>[];
  final composer = TextEditingController();
  Timer? clock;
  var elapsed = 0;
  var scheduledMinutes = 0;

  @override
  void initState() {
    super.initState();
    connect();
  }

  Future<void> connect() async {
    try {
      final token = Map<String, dynamic>.from(await widget.session.api.post('/api/student/sessions/${widget.sessionId}/token') as Map);
      final chat = Map<String, dynamic>.from(await widget.session.api.get('/api/student/sessions/${widget.sessionId}/chat') as Map);
      environment = '${chat['environment']}';
      chatPath = '${chat['path']}';
      if (environment == 'production' && Session.buildEnvironment != 'production') {
        throw ApiException(403, 'environment_mismatch', 'This build cannot enter a production meeting.');
      }
      scheduledMinutes = token['durationMinutes'] as int? ?? 0;
      final next = Room();
      listener = next.createListener()
        ..on<RoomDisconnectedEvent>((_) {
          if (!leaving && mounted) reconnect();
        })
        ..on<DataReceivedEvent>((event) {
          final data = jsonDecode(utf8.decode(event.data));
          if (data is! Map) return;
          setState(() {
            if (data['type'] == 'announcement') announcements.insert(0, '${data['text']}');
            if (data['type'] == 'chat') messages.add('${data['text']}');
            if (data['type'] == 'hand') {
              final from = '${data['from']}';
              if (data['raised'] == true) {
                if (!hands.contains(from)) hands.add(from);
              } else {
                hands.remove(from);
              }
            }
          });
        });
      await next.connect('${token['url']}', '${token['token']}');
      next.addListener(() { if (mounted) setState(() => status = next.connectionState.name); });
      clock?.cancel();
      clock = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() => elapsed += 1); });
      if (mounted) setState(() { room = next; status = next.connectionState.name; error = ''; });
      await openFirestore();
    } on ApiException catch (reason) {
      if (mounted) setState(() => error = studentMessage(reason.code, reason.message, widget.session.copy.arabic));
    } catch (reason) {
      if (mounted) setState(() => error = '$reason');
    }
  }

  Future<void> reconnect() async {
    await room?.dispose();
    room = null;
    if (mounted) await connect();
  }

  bool get chatAllowed => environment.isNotEmpty && environment == Session.buildEnvironment && chatPath == '$environment/meetings/${widget.sessionId}/messages';

  CollectionReference<Map<String, dynamic>>? get messagesCollection {
    if (!chatAllowed || Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance.collection('environments').doc(environment).collection('meetings').doc(widget.sessionId).collection('messages');
  }

  Future<void> openFirestore() async {
    final query = messagesCollection?.limit(40);
    if (query == null) return;
    query.snapshots().listen((snapshot) {
      if (!mounted) return;
      setState(() {
        messages
          ..clear()
          ..addAll(snapshot.docs.map((doc) => '${doc.data()['text'] ?? ''}'));
      });
    });
  }

  Future<void> send(Map<String, Object?> payload) async {
    final bytes = utf8.encode(jsonEncode(payload));
    await room?.localParticipant?.publishData(bytes, reliable: true);
  }

  Future<void> sendChat() async {
    final text = composer.text.trim();
    if (text.isEmpty) return;
    if (!chatAllowed && environment == 'production') return;
    await send({'type': 'chat', 'text': text});
    await messagesCollection?.add({
      'text': text,
      'environment': environment,
      'at': DateTime.now().toUtc().toIso8601String(),
    });
    composer.clear();
    setState(() => messages.add(text));
  }

  @override
  void dispose() {
    leaving = true;
    clock?.cancel();
    composer.dispose();
    listener?.dispose();
    room?.dispose();
    super.dispose();
  }

  var chatOpen = false;

  Future<void> confirmLeave() async {
    final current = room;
    if (current == null) {
      if (mounted) Navigator.pop(context);
      return;
    }
    final copy = widget.session.copy;
    final yes = await confirmSheet(context, title: copy.pick('مغادرة الحصة؟', 'Leave the meeting?'), confirm: copy.leave, cancel: copy.pick('البقاء', 'Stay'), danger: true);
    if (!yes || !mounted) return;
    leaving = true;
    await current.disconnect();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.session.copy;
    final current = room;
    final people = current == null
        ? <Participant>[]
        : <Participant>[if (current.localParticipant != null) current.localParticipant!, ...current.remoteParticipants.values];
    final minutes = (elapsed ~/ 60).toString().padLeft(2, '0');
    final seconds = (elapsed % 60).toString().padLeft(2, '0');
    final sharing = current?.localParticipant?.isScreenShareEnabled() == true;
    final micOn = current?.localParticipant?.isMicrophoneEnabled() ?? false;
    final cameraOn = current?.localParticipant?.isCameraEnabled() ?? false;
    final tiles = <Widget>[for (final person in people) ..._tilesFor(person)];
    return Scaffold(
      backgroundColor: B.navyDeep,
      body: current == null
          ? SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Row(children: [
                    RoundIcon(icon: Icons.arrow_back_rounded, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: () => Navigator.pop(context), size: 42),
                    const SizedBox(width: 12),
                    Text(copy.meeting, style: T.h3.copyWith(color: Colors.white)),
                  ]),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: error.isEmpty
                          ? Column(mainAxisSize: MainAxisSize.min, children: [
                              const SceneArt(Scene.live, size: 170),
                              const SizedBox(height: 16),
                              Text(copy.pick('ندخلك إلى الحصة…', 'Getting you into the class…'), style: T.h3.copyWith(color: Colors.white)),
                              const SizedBox(height: 16),
                              const SizedBox(width: 180, child: LinearProgressIndicator(color: B.green, backgroundColor: Color(0x22FFFFFF), minHeight: 6, borderRadius: BorderRadius.all(Radius.circular(99)))),
                            ])
                          : Column(mainAxisSize: MainAxisSize.min, children: [
                              const SceneArt(Scene.error, size: 150),
                              const SizedBox(height: 16),
                              Text(error, textAlign: TextAlign.center, style: T.h3.copyWith(color: Colors.white)),
                              const SizedBox(height: 18),
                              BButton(label: copy.pick('إعادة المحاولة', 'Try again'), icon: Icons.refresh_rounded, expand: false, variant: BVariant.white, onPressed: () { setState(() => error = ''); connect(); }),
                            ]),
                    ),
                  ),
                ),
              ]),
            )
          : Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                    child: Row(children: [
                      RoundIcon(icon: Icons.arrow_back_rounded, tooltip: copy.leave, onTap: confirmLeave, size: 42, background: const Color(0x22FFFFFF), color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(width: 8, height: 8, decoration: const BoxDecoration(color: B.coral, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Flexible(child: Text(copy.meeting, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3.copyWith(color: Colors.white))),
                          ]),
                          Text(
                            '$status · ${sharing ? copy.pick('مشاركة الشاشة', 'Sharing') : copy.pick('بدون مشاركة', 'No share')} · ${copy.pick('${people.length} حاضر', '${people.length} here')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: T.tiny.copyWith(color: Colors.white60),
                          ),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(color: const Color(0x22FFFFFF), borderRadius: BorderRadius.circular(99)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.timer_outlined, color: Colors.white70, size: 16),
                          const SizedBox(width: 4),
                          Text('$minutes:$seconds / $scheduledMinutes', textDirection: TextDirection.ltr, style: T.tiny.copyWith(color: Colors.white, fontFeatures: const [FontFeature.tabularFigures()])),
                        ]),
                      ),
                    ]),
                  ),
                ),
                if (announcements.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: B.yellow, borderRadius: BorderRadius.circular(B.r2), boxShadow: const [BoxShadow(color: B.yellowLip, offset: Offset(0, 3))]),
                    child: Row(children: [
                      const Icon(Icons.campaign_rounded, color: Color(0xFF3D2D00)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(announcements.first, style: T.label.copyWith(color: const Color(0xFF3D2D00)))),
                    ]),
                  ),
                if (hands.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(children: [
                      const Icon(Icons.back_hand_rounded, color: B.yellow, size: 16),
                      const SizedBox(width: 6),
                      Expanded(child: Text('${copy.raise}: ${hands.join(' · ')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny.copyWith(color: B.yellow))),
                    ]),
                  ),
                Expanded(
                  child: tiles.isEmpty
                      ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const SceneArt(Scene.live, size: 150), const SizedBox(height: 12), Text(copy.pick('بانتظار المشاركين', 'Waiting for people'), style: T.h3.copyWith(color: Colors.white70))]))
                      : GridView.count(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 2 : 1,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: MediaQuery.sizeOf(context).width > 700 ? 1.5 : 1.35,
                          children: tiles,
                        ),
                ),
                AnimatedSize(
                  duration: B.motion(context, B.normal),
                  curve: B.ease,
                  child: !chatOpen
                      ? const SizedBox(width: double.infinity)
                      : Container(
                          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          decoration: BoxDecoration(color: B.navyMid, borderRadius: BorderRadius.circular(B.r3)),
                          child: Column(children: [
                            SizedBox(
                              height: 150,
                              child: messages.isEmpty
                                  ? Center(child: Text(copy.pick('لا رسائل بعد', 'No messages yet'), style: T.small.copyWith(color: Colors.white54)))
                                  : ListView(
                                      padding: const EdgeInsets.all(12),
                                      children: [
                                        for (final line in messages)
                                          Align(
                                            alignment: AlignmentDirectional.centerStart,
                                            child: Container(
                                              margin: const EdgeInsets.only(bottom: 6),
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                              decoration: BoxDecoration(color: const Color(0x22FFFFFF), borderRadius: BorderRadius.circular(14)),
                                              child: Text(line, style: T.label.copyWith(color: Colors.white, fontWeight: FontWeight.w500)),
                                            ),
                                          ),
                                      ],
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                              child: Row(children: [
                                Expanded(
                                  child: TextField(
                                    controller: composer,
                                    style: const TextStyle(fontFamily: B.font, color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: copy.pick('رسالة', 'Message'),
                                      hintStyle: const TextStyle(fontFamily: B.font, color: Colors.white38),
                                      filled: true,
                                      fillColor: B.navyDeep,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(B.r2), borderSide: BorderSide.none),
                                    ),
                                    onSubmitted: (_) => sendChat(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                RoundIcon(icon: Icons.send_rounded, tooltip: copy.pick('إرسال', 'Send'), onTap: sendChat, background: B.green, color: B.greenInk, size: 46),
                              ]),
                            ),
                          ]),
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: B.navyMid, borderRadius: BorderRadius.circular(B.r4)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _MeetControl(icon: micOn ? Icons.mic_rounded : Icons.mic_off_rounded, label: copy.mic, active: micOn, onTap: () => current.localParticipant?.setMicrophoneEnabled(!micOn)),
                        _MeetControl(icon: cameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded, label: copy.camera, active: cameraOn, onTap: () => current.localParticipant?.setCameraEnabled(!cameraOn)),
                        _MeetControl(
                          icon: Icons.back_hand_rounded,
                          label: raised ? copy.lower : copy.raise,
                          active: raised,
                          tone: Tone.yellow,
                          onTap: () async {
                            raised = !raised;
                            await send({'type': 'hand', 'from': current.localParticipant?.identity ?? '', 'raised': raised});
                            if (mounted) setState(() {});
                          },
                        ),
                        _MeetControl(icon: Icons.chat_bubble_rounded, label: copy.pick('دردشة', 'Chat'), active: chatOpen, tone: Tone.sky, onTap: () => setState(() => chatOpen = !chatOpen)),
                        _MeetControl(icon: Icons.call_end_rounded, label: copy.leave, danger: true, onTap: confirmLeave),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  List<Widget> _tilesFor(Participant person) {
    final videos = [for (final publication in person.videoTrackPublications) if (publication.track is VideoTrack) publication.track as VideoTrack];
    if (videos.isEmpty) return [_PersonTile(name: person.identity, quality: person.connectionQuality.name)];
    return [for (final track in videos) _PersonTile(name: person.identity, quality: person.connectionQuality.name, track: track)];
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.name, required this.quality, this.track});
  final String name;
  final String quality;
  final VideoTrack? track;

  @override
  Widget build(BuildContext context) {
    final good = quality == 'excellent' || quality == 'good';
    return ClipRRect(
      borderRadius: BorderRadius.circular(B.r3),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: B.navyMid,
            child: track == null ? Center(child: Avatar(name: name, size: 76, ring: B.green)) : VideoTrackRenderer(track!),
          ),
          PositionedDirectional(
            start: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(99)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.signal_cellular_alt_rounded, size: 14, color: good ? B.green : B.yellow),
                const SizedBox(width: 6),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 200), child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny.copyWith(color: Colors.white))),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MeetControl extends StatelessWidget {
  const _MeetControl({required this.icon, required this.label, required this.onTap, this.active = false, this.danger = false, this.tone = Tone.green});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool danger;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final face = danger ? B.coral : (active ? tone.solid : const Color(0x22FFFFFF));
    final lip = danger ? B.coralLip : (active ? tone.lip : Colors.transparent);
    final ink = danger ? Colors.white : (active ? tone.onSolid : Colors.white);
    return Press(
      onTap: onTap,
      label: label,
      scale: 0.9,
      child: SizedBox(
        width: 62,
        child: Column(children: [
          AnimatedContainer(
            duration: B.motion(context, B.fast),
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: face, shape: BoxShape.circle, boxShadow: [BoxShadow(color: lip, offset: const Offset(0, 3))]),
            child: Icon(icon, color: ink, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.tiny.copyWith(color: Colors.white70, fontSize: 10.5)),
        ]),
      ),
    );
  }
}

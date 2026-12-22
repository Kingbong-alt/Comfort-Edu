import 'package:flutter/material.dart';
import 'config.dart';

import '../data/models.dart';

class Repo {
  static final _db = AppConfig.supabase;
  static String get uid => _db.auth.currentUser!.id;

  static Future<List<LessonItem>> myLessons() async {
    final role = await myRole();
    final rows = role == 'teacher'
      ? await _db.from('lessons').select('id,start_time,end_time,status,groups(name),subjects(name),classrooms(room_number)').eq('teacher_id', uid).order('start_time')
      : await _db.from('lessons').select('id,start_time,end_time,status,groups!inner(name,group_students!inner(student_id)),subjects(name),classrooms(room_number)').eq('groups.group_students.student_id', uid).order('start_time');
    return rows.map((r) => LessonItem(
      id: r['id'], group: r['groups']?['name'] ?? '', subject: r['subjects']?['name'] ?? '',
      teacher: '', classroom: '${r['classrooms']?['room_number'] ?? ''}',
      start: r['start_time'] ?? '', end: r['end_time'] ?? '', status: r['status'] ?? 'planned')).toList();
  }

  static Future<List<HomeworkItem>> myHomework() async {
    final role = await myRole();
    final q = _db.from('homework').select('id,description,groups(name),lessons(subjects(name))');
    final rows = role == 'teacher' ? await q.eq('teacher_id', uid).order('created_at', ascending: false)
      : await _db.from('homework').select('id,description,groups!inner(name,group_students!inner(student_id)),lessons(subjects(name))').eq('groups.group_students.student_id', uid).order('created_at', ascending: false);
    return rows.map((r) => HomeworkItem(id: r['id'], description: r['description'] ?? '', group: r['groups']?['name'] ?? '', subject: r['lessons']?['subjects']?['name'] ?? '')).toList();
  }

  static Future<List<AnnouncementItem>> announcements() async {
    final rows = await _db.from('announcements').select('id,title,body,created_at').or('audience.eq.all,audience.eq.students,audience.eq.teachers').order('created_at', ascending: false).limit(20);
    return rows.map((r) => AnnouncementItem(id: r['id'], title: r['title'], body: r['body'], createdAt: r['created_at'] ?? '')).toList();
  }

  static Future<List<Map<String, dynamic>>> myNotifications() async =>
    List<Map<String, dynamic>>.from(await _db.from('notifications').select().eq('user_id', uid).order('created_at', ascending: false).limit(50));

  static Future<String> myRole() async {
    final r = await _db.from('profiles').select('role').eq('id', uid).single();
    return r['role'] as String;
  }

  static Future<Map<String, dynamic>?> myProfile() async =>
    await _db.from('profiles').select().eq('id', uid).maybeSingle();

  static Future<List<Map<String, dynamic>>> groupStudents(String groupId) async {
    final res = await _db.rpc('get_group_students', params: {'p_group': groupId});
    return List<Map<String, dynamic>>.from(res);
  }

  static Future<void> markAttendance(String lessonId, String studentId, String status) async {
    await _db.from('attendance').upsert({'lesson_id': lessonId, 'student_id': studentId, 'status': status, 'marked_by': uid});
  }

  static Future<void> completeLesson(String lessonId, String groupId, String description) async {
    await _db.from('homework').insert({'lesson_id': lessonId, 'group_id': groupId, 'teacher_id': uid, 'description': description});
    await _db.from('lessons').update({'status': 'completed', 'completed_at': DateTime.now().toIso8601String(), 'completed_by': uid}).eq('id', lessonId);
    final students = await _db.from('group_students').select('student_id').eq('group_id', groupId);
    await AppConfig.supabase.functions.invoke('send-notification', body: {
      'user_ids': students.map((s) => s['student_id']).toList(),
      'type': 'homework', 'title': 'Yangi uy vazifasi', 'body': description, 'data': {'lesson_id': lessonId}
    });
  }

  static Future<List<Map<String, dynamic>>> conversations() async =>
    List<Map<String, dynamic>>.from(await _db.from('conversations').select('id,type,title,group_id').order('created_at', ascending: false));

  static Future<List<Map<String, dynamic>>> messages(String conversationId) async =>
    List<Map<String, dynamic>>.from(await _db.from('messages').select('id,sender_id,body,created_at').eq('conversation_id', conversationId).order('created_at'));

  static Future<void> sendMessage(String conversationId, String body) async =>
    await _db.from('messages').insert({'conversation_id': conversationId, 'sender_id': uid, 'body': body});

  static Future<List<Map<String, dynamic>>> adminStats() async {
    final p = await _db.from('profiles').select('role');
    final l = await _db.from('lessons').select('id,status');
    final a = await _db.from('attendance').select('status');
    final g = await _db.from('groups').select('id');
    final c = await _db.from('classrooms').select('id');
    return [
      {'label': 'Jami o\'quvchilar', 'value': p.where((x) => x['role'] == 'student').length, 'icon': Icons.school},
      {'label': 'Jami o\'qituvchilar', 'value': p.where((x) => x['role'] == 'teacher').length, 'icon': Icons.person_outline},
      {'label': 'Guruhlar', 'value': g.length, 'icon': Icons.groups_outlined},
      {'label': 'Faol darslar', 'value': l.where((x) => x['status'] == 'planned').length, 'icon': Icons.calendar_today_outlined},
      {'label': 'Davomat', 'value': '${a.where((x) => x['status'] == 'present').length}/${a.length}', 'icon': Icons.check_circle_outline},
      {'label': 'Xonalar', 'value': c.length, 'icon': Icons.meeting_room_outlined},
    ];
  }
}

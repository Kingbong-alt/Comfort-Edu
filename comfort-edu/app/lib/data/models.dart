import 'package:flutter/material.dart';

class DataState<T> {
  final List<T> data;
  final Object? error;
  final bool loading;
  const DataState({this.data = const [], this.error, this.loading = false});
}

class AttendanceRecord {
  final String id, studentId, status;
  const AttendanceRecord({required this.id, required this.studentId, required this.status});
}

class LessonItem {
  final String id, group, subject, teacher, classroom, start, end, status;
  const LessonItem({required this.id, required this.group, required this.subject, required this.teacher, required this.classroom, required this.start, required this.end, required this.status});
}

class HomeworkItem {
  final String id, description, group, subject;
  const HomeworkItem({required this.id, required this.description, required this.group, required this.subject});
}

class AnnouncementItem {
  final String id, title, body, createdAt;
  const AnnouncementItem({required this.id, required this.title, required this.body, required this.createdAt});
}

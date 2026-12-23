import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppConfig {
  static const supabaseUrl = String.fromEnvironment('sb_publishable_Jq8sDekfifye4wpq8M4ZOg_2t5oU13z');
  static const supabaseAnonKey = String.fromEnvironment('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImF5cHpmZXF2amRjeW13b2Z1dmRyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTgwMDgxOTMsImV4cCI6MjExMzU4NDE5M30.Xss3a0L9Y8nBcjX8FJqf2ro-X8u3pTbTjAegiHvj3M8');
  static const livekitUrl = String.fromEnvironment('LIVEKIT_URL');
  static SupabaseClient get supabase => Supabase.instance.client;

  static Future<void> init() async {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
}

class AppStrings {
  static const appName = 'COMFORT EDU';
  static const home = 'Asosiy';
  static const lessons = 'Darslar';
  static const admin = 'Administrator';
  static const chats = 'Chatlar';
  static const notifications = 'Bildirishnomalar';
  static const profile = 'Profil';
  static const students = 'O\'quvchilar';
  static const teachers = 'O\'qituvchilar';
  static const groups = 'Guruhlar';
  static const classrooms = 'Xonalar';
  static const attendance = 'Davomat';
  static const homework = 'Uy vazifasi';
  static const schedule = 'Dars jadvali';
  static const save = 'Saqlash';
  static const cancel = 'Bekor qilish';
  static const endLesson = 'Darsni yakunlash';
  static const present = 'Keldi';
  static const absent = 'Yo\'q';
  static const late = 'Kechikdi';
  static const news = 'Yangiliklar';
  static const settings = 'Sozlamalar';
  static const logout = 'Chiqish';
  static const send = 'Yuborish';
  static const loading = 'Yuklanmoqda...';
  static const error = 'Xatolik yuz berdi';
  static const noData = 'Ma\'lumot yo\'q';
}

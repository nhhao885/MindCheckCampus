import 'package:flutter/material.dart';
import '../core/theme/app_tokens.dart';
import '../core/theme/portal_theme.dart';
import '../core/theme/student_theme.dart';

export '../core/theme/app_tokens.dart';
export '../core/theme/portal_theme.dart';
export '../core/theme/student_theme.dart';

class MindCheckTheme {
  // Hằng số tương thích ngược cho các màn hình cũ trong lúc refactor dần
  static const Color sereneIndigo = AppColors.healingTeal;
  static const Color softMint = AppColors.softMint;
  static const Color sereneBackground = AppColors.healingCanvas;
  static const Color slateText = AppColors.slateText;

  /// Theme ấm áp, chữa lành dành cho Actor Sinh viên (Mobile-first)
  static ThemeData get studentTheme => buildStudentTheme();

  /// Theme Dashboard chuyên nghiệp dành cho Phòng QLSV, Chuyên viên & Admin (Web/Desktop-first)
  static ThemeData get portalTheme => buildPortalTheme();

  /// Giữ getter cũ trỏ sang studentTheme để không vỡ các bài test/màn hình hiện hữu
  static ThemeData get lightTheme => studentTheme;
}
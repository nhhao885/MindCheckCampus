class FacultyOption {
  final String code;
  final String name;
  const FacultyOption(this.code, this.name);
}

class CampusCatalog {
  static const String schoolShortName = 'ĐH Kỹ thuật - Công nghệ Cần Thơ';
  static const String studentEmailDomain = '@student.ctuet.edu.vn';

  static const List<FacultyOption> faculties = [
    FacultyOption('CNTT', 'Công nghệ thông tin'),
    FacultyOption('KTXD', 'Kỹ thuật xây dựng'),
    FacultyOption('KT', 'Kinh tế'),
    FacultyOption('QLCN', 'Quản lí công nghiệp'),
    FacultyOption('KTCK', 'Kỹ thuật cơ khí'),
    FacultyOption('LNN', 'Luật & Ngoại ngữ'),
    FacultyOption('CNSHTP', 'Công nghệ Sinh-Hóa-Thực phẩm'),
  ];

  static const List<FacultyOption> academicYears = [
    FacultyOption('Nam_1', 'Năm 1'),
    FacultyOption('Nam_2', 'Năm 2'),
    FacultyOption('Nam_3', 'Năm 3'),
    FacultyOption('Nam_4', 'Năm 4'),
  ];

  static String facultyName(String code) {
    if (code == 'ALL') return 'Toàn trường';
    for (final f in faculties) {
      if (f.code == code) return f.name;
    }
    return code;
  }

  static String yearName(String code) {
    if (code == 'ALL') return 'Tất cả niên khóa';
    for (final y in academicYears) {
      if (y.code == code) return y.name;
    }
    return code;
  }
}
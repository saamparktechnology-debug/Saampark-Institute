import 'package:material_ui/material_ui.dart';

class SaamparkGoalGroup {
  const SaamparkGoalGroup({
    required this.id,
    required this.title,
    required this.shortLabel,
    required this.icon,
    required this.accentColor,
    required this.subjects,
  });

  final String id;
  final String title;
  final String shortLabel;
  final IconData icon;
  final Color accentColor;
  final List<String> subjects;
}

class SaamparkSubjectCatalog {
  SaamparkSubjectCatalog._();

  static const List<SaamparkGoalGroup> goals = [
    SaamparkGoalGroup(
      id: 'class-5-7',
      title: 'Class V – VII',
      shortLabel: 'Class V–VII',
      icon: Icons.auto_stories_rounded,
      accentColor: Color(0xFF2563EB),
      subjects: [
        'Bengali',
        'Mathematics',
        'English',
        'Geography',
        'History',
        'Science',
      ],
    ),
    SaamparkGoalGroup(
      id: 'class-8-10',
      title: 'Class VIII – X',
      shortLabel: 'Class VIII–X',
      icon: Icons.menu_book_rounded,
      accentColor: Color(0xFF0891B2),
      subjects: [
        'Bengali',
        'Mathematics',
        'English',
        'Geography',
        'History',
        'Life Science',
        'Physical Science',
      ],
    ),
    SaamparkGoalGroup(
      id: 'class-11-12-science',
      title: 'Class XI – XII (Science)',
      shortLabel: 'XI–XII Science',
      icon: Icons.science_rounded,
      accentColor: Color(0xFF7C3AED),
      subjects: [
        'Bengali',
        'English',
        'Mathematics',
        'Chemistry',
        'Physics',
        'Biology',
        'Computer Science',
      ],
    ),
    SaamparkGoalGroup(
      id: 'class-11-12-arts',
      title: 'Class XI – XII (Arts)',
      shortLabel: 'XI–XII Arts',
      icon: Icons.palette_rounded,
      accentColor: Color(0xFFDB2777),
      subjects: [
        'Geography',
        'History',
        'Political Science',
        'Sanskrit',
        'Notation',
        'Computer Application',
        'Philosophy',
        'Education',
      ],
    ),
    SaamparkGoalGroup(
      id: 'examinations',
      title: 'Examinations',
      shortLabel: 'Govt Exams',
      icon: Icons.workspace_premium_rounded,
      accentColor: Color(0xFF059669),
      subjects: [
        'Banking',
        'SSC',
        'Group C',
        'Group D',
        'WB Police',
        'TET',
        'Upper Primary',
        'C-TET',
      ],
    ),
    SaamparkGoalGroup(
      id: 'spoken-english',
      title: 'Spoken English',
      shortLabel: 'Spoken English',
      icon: Icons.record_voice_over_rounded,
      accentColor: Color(0xFFEA580C),
      subjects: [
        'Junior',
        'Senior',
      ],
    ),
    SaamparkGoalGroup(
      id: 'computer-courses',
      title: 'Computer Courses',
      shortLabel: 'Computer',
      icon: Icons.computer_rounded,
      accentColor: Color(0xFF4F46E5),
      subjects: [
        'Tally Prime with GST',
        'Advanced Diploma',
        'Advanced Excel',
        'AI Mastery Course',
        'Python Programming',
        'Web Development',
        'Microsoft Office',
        'Digital Marketing',
      ],
    ),
    SaamparkGoalGroup(
      id: 'entrance-exam-prep',
      title: 'Entrance Examination Preparation',
      shortLabel: 'Entrance Prep',
      icon: Icons.school_rounded,
      accentColor: Color(0xFFDC2626),
      subjects: [
        'JEE',
        'NEET',
        'JENPAS-UG',
      ],
    ),
  ];

  static SaamparkGoalGroup? byId(String id) {
    for (final g in goals) {
      if (g.id == id) return g;
    }
    return null;
  }

  static List<String> get allSubjects {
    final seen = <String>{};
    final out = <String>[];
    for (final g in goals) {
      for (final s in g.subjects) {
        if (seen.add(s)) out.add(s);
      }
    }
    return out;
  }

  static Color subjectAccent(String subject) {
    final s = subject.toLowerCase();
    if (s.contains('math') || s.contains('jee')) return const Color(0xFF2563EB);
    if (s.contains('phys') || s.contains('chem')) return const Color(0xFF7C3AED);
    if (s.contains('bio') || s.contains('life') || s.contains('neet') || s.contains('jenpas')) {
      return const Color(0xFF059669);
    }
    if (s.contains('comp') || s.contains('python') || s.contains('web') || s.contains('ai') || s.contains('excel') || s.contains('tally') || s.contains('office') || s.contains('digital')) {
      return const Color(0xFF4F46E5);
    }
    if (s.contains('eng') || s.contains('junior') || s.contains('senior')) {
      return const Color(0xFFEA580C);
    }
    if (s.contains('hist') || s.contains('geo') || s.contains('pol') || s.contains('phil')) {
      return const Color(0xFFDB2777);
    }
    if (s.contains('bank') || s.contains('ssc') || s.contains('police') || s.contains('tet') || s.contains('group')) {
      return const Color(0xFF0D9488);
    }
    return const Color(0xFF0284C7);
  }
}

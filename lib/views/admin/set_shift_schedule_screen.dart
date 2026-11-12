import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/admin/admin_provider.dart';
import '../../controllers/admin/admin_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/size.dart';
import '../../widgets/custom_button.dart';

class SetShiftScheduleScreen extends ConsumerStatefulWidget {
  const SetShiftScheduleScreen({super.key});

  @override
  ConsumerState<SetShiftScheduleScreen> createState() => _SetShiftScheduleScreenState();
}

class _SetShiftScheduleScreenState extends ConsumerState<SetShiftScheduleScreen> {
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 16, minute: 0);
  int _graceMinutes = 20;
  final Set<String> _selectedDays = {'Sun', 'Mon', 'Tue', 'Wed', 'Thu'};
  bool _isInitialized = false;

  final Map<String, String> _daysMap = {
    'Sun': 'الأحد',
    'Mon': 'الاثنين',
    'Tue': 'الثلاثاء',
    'Wed': 'الأربعاء',
    'Thu': 'الخميس',
    'Fri': 'الجمعة',
    'Sat': 'السبت',
  };

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(adminProvider.notifier).fetchShift();
      _loadShiftFromState();
    });
  }

  void _loadShiftFromState() {
    final shift = ref.read(adminProvider).shift;
    if (shift != null && mounted) {
      setState(() {
        if (shift['start_time'] != null) {
          final parts = shift['start_time'].toString().split(':');
          if (parts.length >= 2) {
            _startTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 8, minute: int.tryParse(parts[1]) ?? 0);
          }
        }
        if (shift['end_time'] != null) {
          final parts = shift['end_time'].toString().split(':');
          if (parts.length >= 2) {
            _endTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 16, minute: int.tryParse(parts[1]) ?? 0);
          }
        }
        if (shift['grace_minutes'] != null) {
          _graceMinutes = int.tryParse(shift['grace_minutes'].toString()) ?? 20;
        }
        if (shift['working_days'] != null) {
          _selectedDays.clear();
          final daysList = shift['working_days'].toString().split(',');
          for (final d in daysList) {
            if (d.trim().isNotEmpty) _selectedDays.add(d.trim());
          }
        }
        _isInitialized = true;
      });
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'صباحاً' : 'مساءً';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  int _calculateTotalWorkMinutes() {
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes >= startMinutes) {
      return endMinutes - startMinutes;
    } else {
      return (24 * 60 - startMinutes) + endMinutes;
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
      helpText: 'اختر وقت بدء الدوام الرسمي',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
      helpText: 'اختر وقت انتهاء الدوام الرسمي',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
    );
    if (picked != null) {
      setState(() => _endTime = picked);
    }
  }

  Future<void> _save() async {
    final startStr = '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}:00';
    final endStr = '${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}:00';
    final daysStr = _selectedDays.join(',');

    final ok = await ref.read(adminProvider.notifier).saveShift(
      startTime: startStr,
      endTime: endStr,
      graceMinutes: _graceMinutes,
      workingDays: daysStr,
    );

    if (!mounted) return;

    final state = ref.read(adminProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم حفظ مواعيد الدوام الموحد بنجاح (من ${_formatTime(_startTime)} إلى ${_formatTime(_endTime)}) ✅'
              : (state.errorMessage ?? 'تعذر حفظ مواعيد الدوام'),
        ),
        backgroundColor: ok ? AppColors.checkinEmerald : AppColors.checkoutRose,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AdminState>(adminProvider, (prev, next) {
      if (!_isInitialized && next.shift != null) {
        _loadShiftFromState();
      }
    });

    final adminState = ref.watch(adminProvider);
    final totalMinutes = _calculateTotalWorkMinutes();
    final totalHours = totalMinutes ~/ 60;
    final remainingMinutes = totalMinutes % 60;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'مواعيد الدوام الموحد للمنشأة',
          style: TextStyle(fontSize: context.sp(17), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'تحديث البيانات',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(adminProvider.notifier).fetchShift(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: context.w(18), vertical: context.h(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // كارت توضيحي بالهوية
              Container(
                padding: EdgeInsets.all(context.w(16)),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.brandNavy, Color(0xFF1E3A8A)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandNavy.withValues(alpha: 0.15),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.schedule_rounded, color: Colors.white, size: 30),
                    ),
                    context.gapW(14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'نظام الدوام الموحد',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: context.sp(16),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          context.gapH(4),
                          Text(
                            'توقيت موحد تلقائياً (من 8 ص إلى 4 م) يُطبق على كافة الموظفين لحساب الساعات الفعلية والتنبيهات الملونة.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: context.sp(11.5),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              context.gapH(20),

              // بطاقات اختيار وقت البدء والانتهاء
              Text(
                'تحديد مواعيد العمل الرسمية',
                style: TextStyle(
                  fontSize: context.sp(15),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              context.gapH(12),

              Row(
                children: [
                  // وقت بدء الدوام
                  Expanded(
                    child: _buildTimePickerCard(
                      title: 'بدء الدوام',
                      timeDisplay: _formatTime(_startTime),
                      icon: Icons.wb_sunny_outlined,
                      iconColor: const Color(0xFFF59E0B),
                      onTap: _pickStartTime,
                    ),
                  ),
                  context.gapW(12),
                  // وقت نهاية الدوام
                  Expanded(
                    child: _buildTimePickerCard(
                      title: 'نهاية الدوام',
                      timeDisplay: _formatTime(_endTime),
                      icon: Icons.nightlight_round_outlined,
                      iconColor: const Color(0xFF6366F1),
                      onTap: _pickEndTime,
                    ),
                  ),
                ],
              ),

              context.gapH(14),

              // ملخص ساعات العمل اليومية
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.w(16), vertical: context.h(12)),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timelapse_rounded, color: AppColors.primary, size: 22),
                    context.gapW(10),
                    Expanded(
                      child: Text(
                        'إجمالي ساعات العمل اليومية: $totalHours ساعة ${remainingMinutes > 0 ? "و $remainingMinutes دقيقة" : ""}',
                        style: TextStyle(
                          fontSize: context.sp(13),
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              context.gapH(22),

              // فترة السماح واحتساب الدوام الكامل
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'فترة السماح المقبولة للدوام الكامل',
                    style: TextStyle(
                      fontSize: context.sp(14.5),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.checkinEmerald.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$_graceMinutes دقيقة',
                      style: const TextStyle(
                        color: AppColors.checkinEmerald,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              context.gapH(6),
              Text(
                'الموظف الذي يداوم ساعات العمل الرسمية أو أقل منها بما يصل إلى $_graceMinutes دقيقة يُحتسب له دوام رسمي كامل 🟢 دون احتساب انصراف مبكر.',
                style: TextStyle(
                  fontSize: context.sp(12),
                  color: AppColors.textMuted,
                  height: 1.35,
                ),
              ),
              Slider(
                value: _graceMinutes.toDouble(),
                min: 10,
                max: 45,
                divisions: 7,
                activeColor: AppColors.brandNavy,
                inactiveColor: AppColors.border,
                label: '$_graceMinutes دقيقة',
                onChanged: (val) {
                  setState(() => _graceMinutes = val.round());
                },
              ),

              context.gapH(18),

              // أيام العمل الرسمية
              Text(
                'أيام العمل الأسبوعية',
                style: TextStyle(
                  fontSize: context.sp(14.5),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              context.gapH(10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _daysMap.entries.map((entry) {
                  final isSelected = _selectedDays.contains(entry.key);
                  return FilterChip(
                    label: Text(entry.value),
                    selected: isSelected,
                    selectedColor: AppColors.brandNavy.withValues(alpha: 0.15),
                    checkmarkColor: AppColors.brandNavy,
                    labelStyle: TextStyle(
                      fontSize: context.sp(12),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? AppColors.brandNavy : AppColors.textSecondary,
                    ),
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: isSelected ? AppColors.brandNavy : AppColors.border,
                      ),
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedDays.add(entry.key);
                        } else {
                          if (_selectedDays.length > 1) {
                            _selectedDays.remove(entry.key);
                          }
                        }
                      });
                    },
                  );
                }).toList(),
              ),

              context.gapH(26),

              // شريط دلالات الألوان لتنبيه الأدمن
              Container(
                padding: EdgeInsets.all(context.w(14)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'نظام التلوين الذكي لسجل الحضور اليومي:',
                      style: TextStyle(
                        fontSize: context.sp(13),
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    context.gapH(10),
                    _buildColorGuideRow(
                      color: AppColors.checkinEmerald,
                      title: '🟢 أخضر (دوام رسمي كامل):',
                      desc: 'حضور كامل الوقت أو أقل بـ $_graceMinutes دقيقة كحد أقصى.',
                    ),
                    _buildColorGuideRow(
                      color: const Color(0xFFEA580C),
                      title: '🟠 برتقالي (دوام أقل من الرسمي):',
                      desc: 'حضور أكثر من نصف الدوام ومغادرة مبكرة.',
                    ),
                    _buildColorGuideRow(
                      color: const Color(0xFFD97706),
                      title: '🟡 أصفر (دوام قصير / غير كافٍ):',
                      desc: 'حضور أقل من 5 ساعات (تنبيه انصراف مبكر).',
                    ),
                    _buildColorGuideRow(
                      color: AppColors.checkoutRose,
                      title: '🔴 أحمر (غياب تام أو خارج النطاق):',
                      desc: 'عدم الحضور، أو انصراف فوري أقل من 15 دقيقة، أو بصمة خارج النطاق.',
                    ),
                  ],
                ),
              ),

              context.gapH(26),

              // زر الحفظ
              CustomButton(
                text: 'حفظ واعتماد مواعيد الدوام للمنشأة ✅',
                isLoading: adminState.isLoading,
                onPressed: _save,
              ),
              context.gapH(16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimePickerCard({
    required String title,
    required String timeDisplay,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(context.w(14)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(fontSize: context.sp(12), color: AppColors.textMuted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            context.gapH(8),
            Text(
              timeDisplay,
              style: TextStyle(
                fontSize: context.sp(16),
                fontWeight: FontWeight.w800,
                color: AppColors.brandNavy,
              ),
            ),
            context.gapH(4),
            Row(
              children: [
                const Icon(Icons.edit, size: 12, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  'انقر للتعديل',
                  style: TextStyle(fontSize: context.sp(10.5), color: AppColors.primary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorGuideRow({
    required Color color,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(fontSize: context.sp(11.5), color: AppColors.textSecondary, height: 1.35),
                children: [
                  TextSpan(text: '$title ', style: const TextStyle(fontWeight: FontWeight.bold)),
                  TextSpan(text: desc),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

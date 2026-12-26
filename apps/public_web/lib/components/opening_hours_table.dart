import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:messages/messages.dart';

class OpeningHoursTable extends StatelessComponent {
  const OpeningHoursTable({required this.schedules, super.key});

  final List<FieldSchedule> schedules;

  @override
  Component build(BuildContext context) => table(classes: 'opening-hours', [
    tbody([
      for (final day in WeekDay.values)
        tr([
          th(attributes: {'scope': 'row'}, [.text(weekDayLabel(day))]),
          td([.text(_hours(day))]),
        ]),
    ]),
  ]);

  String _hours(WeekDay day) {
    for (final schedule in schedules) {
      if (schedule.dayOfWeek == day && schedule.isOpen) {
        return '${formatTimeOfDay(schedule.opensAt)} - ${formatTimeOfDay(schedule.closesAt)}';
      }
    }
    return 'Zatvoreno';
  }

  @css
  static List<StyleRule> get styles => [
    css('.opening-hours', [
      css('&').styles(raw: {'border-collapse': 'collapse'}),
      css('& th, & td').styles(
        padding: .symmetric(vertical: const Unit.variable('--space-s'), horizontal: const Unit.variable('--space-m')),
        textAlign: .left,
        raw: {'border-bottom': '1px solid var(--color-outline-variant)'},
      ),
    ]),
  ];
}

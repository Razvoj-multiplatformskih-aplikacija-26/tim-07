import 'package:api_client/api_client.dart';
import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:messages/messages.dart';

import '../data/fields.dart';

/// Ostrvo: jedini deo stranice koji radi u pregledaču i sam pita server.
@client
class AvailableSlots extends StatefulComponent {
  const AvailableSlots({required this.fieldId, super.key});

  // Broj, a ne FieldId: vrednost se upisuje u HTML, pa je pregledač čita odatle.
  final int fieldId;

  @override
  State<AvailableSlots> createState() => _AvailableSlotsState();
}

class _AvailableSlotsState extends State<AvailableSlots> {
  ApiClient? _api;
  AvailabilityBloc? _bloc;

  @override
  void initState() {
    super.initState();
    // Pri build-u nema pregledača: tada u HTML ide samo rečenica o učitavanju.
    if (!kIsWeb) return;
    final api = _api = ApiClient(baseUri: Uri.parse(serverUrl));
    _bloc = AvailabilityBloc(
      repository: HttpAvailabilityRepository(api),
      fieldId: FieldId(component.fieldId),
    )..add(const AvailabilityRequested());
  }

  @override
  void dispose() {
    _bloc?.close();
    _api?.close();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final bloc = _bloc;
    if (bloc == null) return const p([.text('Slobodni termini se učitavaju u pregledaču.')]);
    return StreamBuilder<AvailabilityState>(
      stream: bloc.stream,
      initialData: bloc.state,
      builder: (context, snapshot) => SlotPicker(
        state: snapshot.data!,
        today: DateTime.now(),
        onDaySelected: (day) => bloc.add(AvailabilityDaySelected(day)),
        onRetry: () => bloc.add(const AvailabilityRequested()),
      ),
    );
  }
}

/// Samo crta stanje iz Bloc-a, pa se testira bez pregledača.
class SlotPicker extends StatelessComponent {
  const SlotPicker({
    required this.state,
    required this.today,
    required this.onDaySelected,
    required this.onRetry,
    super.key,
  });

  static const dayCount = 7;

  final AvailabilityState state;
  final DateTime today;
  final void Function(DateTime day) onDaySelected;
  final void Function() onRetry;

  @override
  Component build(BuildContext context) => div(classes: 'slot-picker', [
    div(
      classes: 'days',
      attributes: {'role': 'group', 'aria-label': 'Izaberi dan'},
      [
        for (var offset = 0; offset < dayCount; offset++)
          _dayButton(DateTime(today.year, today.month, today.day + offset), isToday: offset == 0),
      ],
    ),
    div(
      attributes: {'aria-live': 'polite'},
      [
        h3([.text('${_weekDay(state.day)}, ${formatDate(state.day)}')]),
        switch (state) {
          AvailabilityLoading() => const p([.text('Učitavanje termina…')]),
          AvailabilityEmpty() => const p([.text(fieldClosedMessage)]),
          AvailabilityNeedsConnection() => _problem('$noServerConnectionMessage.'),
          AvailabilityError(:final message) => _problem(message),
          final AvailabilityLoaded loaded => .fragment([
            p([.text(freeSlotsLabel(loaded.freeCount, loaded.slots.length))]),
            ul(classes: 'slots', [
              for (final slot in loaded.slots)
                li(classes: slot.isFree ? 'free' : null, [
                  span(classes: 'time', [.text(formatTimeRange(slot.startTime, slot.endTime))]),
                  span([.text(slotStateLabel(slot.state))]),
                ]),
            ]),
          ]),
        },
      ],
    ),
  ]);

  String _weekDay(DateTime day) => weekDayLabel(WeekDay.values[day.weekday - 1]);

  Component _dayButton(DateTime day, {required bool isToday}) => button(
    type: .button,
    attributes: {'aria-pressed': '${day == state.day}'},
    onClick: () => onDaySelected(day),
    [.text(isToday ? 'Danas' : '${_weekDay(day)} ${day.day}.${day.month}.')],
  );

  Component _problem(String message) => div([
    p([.text(message)]),
    button(type: .button, onClick: onRetry, [.text('Pokušaj ponovo')]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('.slot-picker', [
      css('.days').styles(display: .flex, flexWrap: .wrap, gap: Gap.all(const Unit.variable('--space-s'))),
      css('button').styles(
        minHeight: 48.px,
        padding: .symmetric(horizontal: const Unit.variable('--space-m')),
        cursor: .pointer,
        color: const Color.variable('--color-on-surface'),
        backgroundColor: const Color.variable('--color-surface-container'),
        raw: {
          'font': 'inherit',
          'border': '1px solid var(--color-outline-variant)',
          'border-radius': 'var(--corner-small)',
        },
      ),
      css('button[aria-pressed=true]').styles(
        color: const Color.variable('--color-on-primary'),
        backgroundColor: const Color.variable('--color-primary'),
      ),
      css('.slots').styles(
        display: .grid,
        padding: .zero,
        gap: Gap.all(const Unit.variable('--space-s')),
        raw: {'list-style': 'none', 'grid-template-columns': 'repeat(auto-fill, minmax(11rem, 1fr))'},
      ),
      css('.slots li').styles(
        display: .flex,
        padding: .all(const Unit.variable('--space-m')),
        flexDirection: .column,
        color: const Color.variable('--color-on-surface-variant'),
        backgroundColor: const Color.variable('--color-surface-container'),
        raw: {'border-radius': 'var(--corner-small)'},
      ),
      css('.slots .free').styles(
        color: const Color.variable('--color-on-surface'),
        raw: {'box-shadow': 'inset 4px 0 var(--color-primary)'},
      ),
      css('.time').styles(fontWeight: .w700),
    ]),
  ];
}

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/core/widgets/number_sheet.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bean_text.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:brewdex/features/tasting/presentation/flavor_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Novo grão ou, com [beanId], editar um grão. Tela cheia, por cima da
/// navegação. Com [fromBeanId], o novo grão é um novo pacote desse (#106).
class BeanFormPage extends StatelessWidget {
  const BeanFormPage({
    super.key,
    this.beanId,
    this.fromBeanId,
    this.openedInApp = false,
  });

  final String? beanId;
  final String? fromBeanId;

  /// Aberto de dentro do app: sair volta no histórico (#51).
  final bool openedInApp;

  @override
  Widget build(BuildContext context) => BrewDataView(
    builder: (context, data) {
      final bean = beanId == null ? null : beanById(data, beanId!);
      if (beanId != null && bean == null) {
        return Scaffold(
          appBar: AppBar(),
          body: Center(child: Text(context.l10n.beanNotFound)),
        );
      }
      return _BeanForm(
        data: data,
        bean: bean,
        // Um pacote anterior que não existe mais: um grão novo comum.
        previous: bean == null && fromBeanId != null
            ? beanById(data, fromBeanId!)
            : null,
        openedInApp: openedInApp,
      );
    },
  );
}

class _BeanForm extends ConsumerStatefulWidget {
  const _BeanForm({
    required this.data,
    this.bean,
    this.previous,
    this.openedInApp = false,
  });

  final BrewData data;
  final bool openedInApp;

  /// O grão sendo editado; `null` num grão novo.
  final Bean? bean;

  /// Num novo pacote (#106), o pacote anterior, de onde vem o cadastro.
  final Bean? previous;

  @override
  ConsumerState<_BeanForm> createState() => _BeanFormState();
}

class _BeanFormState extends ConsumerState<_BeanForm> {
  /// De onde o formulário começa: o grão editado, o pacote anterior (#106)
  /// ou nada.
  late final BeanDraft? _start = switch ((widget.bean, widget.previous)) {
    (final bean?, _) => BeanDraft.of(bean),
    (null, final previous?) => BeanDraft.newPackOf(previous),
    (null, null) => null,
  };

  late final _roaster = TextEditingController(text: _start?.roaster);
  late final _name = TextEditingController(text: _start?.name);
  late final _origin = TextEditingController(text: _start?.origin);
  late final _variety = TextEditingController(text: _start?.variety);
  late final _notes = TextEditingController(text: _start?.notes);
  late final _bag = TextEditingController(text: _start?.bagGrams);
  late CoffeeProcess? _process = _start?.process;
  late RoastLevel? _roast = _start?.roastLevel;
  late bool _ground = _start?.ground ?? false;
  late List<String> _packNotes = _start?.packNotes ?? const [];
  late DateTime? _roastDate = _start?.roastDate;

  /// No grão novo, hoje: o pacote costuma ser cadastrado quando é aberto
  /// (#30). Dá para trocar ou limpar. No novo pacote (#106), vazia, como no
  /// mock: o pacote pode ainda estar fechado.
  late DateTime? _openedDate = switch ((widget.bean, widget.previous)) {
    (final bean?, _) => bean.openedDate,
    (null, _?) => null,
    (null, null) => DateUtils.dateOnly(_today),
  };

  /// Arquivar o pacote anterior ao salvar o novo (#106): ligado, o normal é
  /// o outro ter acabado.
  bool _archivePrevious = true;

  /// Os erros aparecem só depois da primeira tentativa de salvar.
  Set<BeanFieldProblem> _problems = const {};
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_roaster, _name, _origin, _variety, _bag, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  BeanDraft get _draft => BeanDraft(
    roaster: _roaster.text,
    name: _name.text,
    ground: _ground,
    packNotes: _packNotes,
    origin: _origin.text,
    process: _process,
    roastLevel: _roast,
    variety: _variety.text,
    roastDate: _roastDate,
    openedDate: _openedDate,
    bagGrams: _bag.text,
    notes: _notes.text,
  );

  DateTime get _today => ref.read(clockProvider)();

  /// Fechar volta à tela de onde o formulário foi aberto (o grão, o pacote
  /// anterior num novo pacote, ou a lista num grão novo), sem deixá-lo no
  /// histórico (#51).
  void _close() => context.leave(ref, switch (widget.bean ?? widget.previous) {
    final bean? => Routes.bean(bean.id),
    null => Routes.home,
  }, openedInApp: widget.openedInApp);

  Future<void> _save() async {
    final draft = _draft;
    final problems = checkBean(draft, _today);
    setState(() => _problems = problems);
    if (problems.isNotEmpty || _saving) return;
    setState(() => _saving = true);
    final actions = ref.read(beanActionsProvider);
    var id = widget.bean?.id;
    final saved = await runSave(context, () async {
      if (id == null) {
        id = await actions.create(
          draft,
          previous: widget.previous?.id,
          archivePrevious:
              _archivePrevious && !(widget.previous?.archived ?? true),
        );
      } else {
        await actions.update(id!, draft);
      }
    });
    if (!mounted) return;
    setState(() => _saving = false);
    // Um grão novo abre a tela dele, que não estava no histórico: troca a
    // entrada do formulário por ela.
    if (saved) {
      context.leave(
        ref,
        Routes.bean(id!),
        openedInApp: widget.openedInApp,
        targetIsPrevious: widget.bean != null,
      );
    }
  }

  /// Abre o calendário em [current] (ou hoje). Sem datas no futuro: o café
  /// ainda não foi torrado, nem o pacote aberto.
  Future<DateTime?> _pickDate(DateTime? current) {
    final today = _today;
    return showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
    );
  }

  Future<void> _pickRoastDate() async {
    final picked = await _pickDate(_roastDate);
    if (picked != null) setState(() => _roastDate = picked);
  }

  Future<void> _pickOpenedDate() async {
    final picked = await _pickDate(_openedDate);
    if (picked != null) setState(() => _openedDate = picked);
  }

  String? _error(BeanFieldProblem problem, String message) =>
      _problems.contains(problem) ? message : null;

  /// "Mais detalhes" aberto: o raro do pacote (#146). Abre sozinho quando
  /// há erro lá dentro.
  bool _moreOpen = false;

  Future<void> _pickOrigin(AppLocalizations l10n) async {
    final text = await pickText(
      context,
      title: l10n.beanOriginRow,
      current: _origin.text,
      suggestions: knownOrigins(widget.data),
    );
    if (text != null) setState(() => _origin.text = text);
  }

  Future<void> _pickVariety(AppLocalizations l10n) async {
    final text = await pickText(
      context,
      title: l10n.beanVarietyLabel,
      current: _variety.text,
      hint: l10n.beanVarietyHint,
      suggestions: knownVarieties(widget.data),
    );
    if (text != null) setState(() => _variety.text = text);
  }

  /// O peso do pacote na folha do número (v1.0.1): a régua de 10 em 10 g,
  /// os tamanhos de sempre num toque e o "Sem peso", que limpa e fecha.
  Future<void> _pickBag(AppLocalizations l10n) async {
    const sizes = [250, 500, 1000];
    await showNumberSheet(
      context,
      builder: (context, redraw) {
        void set(String text) {
          setState(() => _bag.text = text);
          redraw();
        }

        final grams = parseDecimal(_bag.text);
        return NumberSheet(
          title: l10n.beanBagRow,
          value: grams ?? 250,
          display: _bag.text.trim(),
          unit: 'g',
          step: 10,
          labelEvery: 10,
          format: (grams) => '${grams.round()}',
          onStep: (delta) {
            final next = (grams ?? 250) + delta * 10;
            set('${next < 0 ? 0 : next.round()}');
          },
          header: [
            Text(
              l10n.beanBagHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final size in sizes)
                  ChoiceChip(
                    label: Text(size < 1000 ? '$size g' : '${size ~/ 1000} kg'),
                    selected: grams == size,
                    onSelected: (_) => set('$size'),
                  ),
                ActionChip(
                  label: Text(l10n.bagNoWeight),
                  onPressed: () {
                    set('');
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
          field: TextField(
            controller: _bag,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
            ],
            onChanged: (_) => set(_bag.text),
            decoration: InputDecoration(
              labelText: l10n.beanBagRow,
              suffixText: 'g',
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickProcess(AppLocalizations l10n) async {
    final chosen = await pickChoice<CoffeeProcess>(
      context,
      title: l10n.beanProcessLabel,
      current: _process,
      unknown: l10n.beanProcessUnknown,
      options: [
        for (final process in CoffeeProcess.values)
          (
            value: process,
            label: process.label(l10n),
            hint: switch (process) {
              CoffeeProcess.natural => l10n.processNaturalHint,
              CoffeeProcess.washed => l10n.processWashedHint,
              CoffeeProcess.honey => l10n.processHoneyHint,
              CoffeeProcess.anaerobic => l10n.processAnaerobicHint,
              CoffeeProcess.other => l10n.processOtherHint,
            },
          ),
      ],
    );
    if (chosen != null) setState(() => _process = chosen.value);
  }

  Future<void> _pickRoast(AppLocalizations l10n) async {
    // A torra (#103): a dica de moagem do primeiro espresso (#104) parte
    // dela.
    final chosen = await pickChoice<RoastLevel>(
      context,
      title: l10n.beanRoastLabel,
      current: _roast,
      unknown: l10n.beanRoastUnknown,
      options: [
        for (final level in RoastLevel.values)
          (
            value: level,
            label: level.label(l10n),
            hint: switch (level) {
              RoastLevel.light => l10n.roastLightHint,
              RoastLevel.mediumLight => l10n.roastMediumLightHint,
              RoastLevel.medium => l10n.roastMediumHint,
              RoastLevel.mediumDark => l10n.roastMediumDarkHint,
              RoastLevel.dark => l10n.roastDarkHint,
            },
          ),
      ],
    );
    if (chosen != null) setState(() => _roast = chosen.value);
  }

  /// Uma data no rótulo: tocar abre o calendário; com data, um botão limpa.
  Widget _dateRow({
    required String label,
    required String clearTooltip,
    required DateTime? date,
    required VoidCallback onPick,
    required VoidCallback onClear,
    required String? error,
  }) {
    final l10n = context.l10n;
    final today = _today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: RecipeRow(
                label: label,
                value: date == null ? '' : formatDayMonth(l10n, date),
                detail: date == null
                    ? ''
                    : l10n.daysAgo(daysSince(date, today)),
                error: error != null,
                onTap: onPick,
              ),
            ),
            if (date != null)
              IconButton(
                tooltip: clearTooltip,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.clear, size: 18),
                onPressed: onClear,
              ),
          ],
        ),
        ?_errorText(error),
      ],
    );
  }

  Widget? _errorText(String? error) => error == null
      ? null
      : Text(
          error,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.error,
          ),
        );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const gap = SizedBox(height: 16);
    final big = AppFonts.numbers(theme.textTheme.titleLarge);
    final bagError = _error(
      BeanFieldProblem.bagGramsInvalid,
      l10n.beanBagInvalid,
    );
    final openedError = _error(
      BeanFieldProblem.openedDateInFuture,
      l10n.beanOpenedDateFuture,
    );
    final moreOpen = _moreOpen || bagError != null || openedError != null;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.actionClose,
          icon: const Icon(Icons.close),
          onPressed: _close,
        ),
        title: Text(switch ((widget.bean, widget.previous)) {
          (_?, _) => l10n.beanEditTitle,
          (null, final previous?) => l10n.beanNewPackTitle(beanTitle(previous)),
          (null, null) => l10n.beanNew,
        }),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.previous case final previous?) ...[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.content_copy_outlined,
                              size: 18,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.beanNewPackCopied(
                                  formatDayMonth(l10n, packOpenedOn(previous)),
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    gap,
                  ],
                  // O essencial em cima, em campos grandes na serifa (#146).
                  _RoasterField(
                    controller: _roaster,
                    data: widget.data,
                    style: big,
                    errorText: _error(
                      BeanFieldProblem.roasterEmpty,
                      l10n.beanRoasterEmpty,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    style: big,
                    decoration: InputDecoration(
                      labelText: l10n.beanNameLabel,
                      errorText: _error(
                        BeanFieldProblem.nameEmpty,
                        l10n.beanNameEmpty,
                      ),
                    ),
                  ),
                  gap,
                  // O rótulo, em linhas como a receita do preparo: tocar
                  // abre a escolha.
                  MenuLabel(l10n.beanFromLabel),
                  const SizedBox(height: 6),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RecipeRow(
                            label: l10n.beanOriginRow,
                            value: _origin.text.trim(),
                            onTap: () => _pickOrigin(l10n),
                          ),
                          RecipeRow(
                            label: l10n.beanProcessLabel,
                            value: _process?.label(l10n) ?? '',
                            onTap: () => _pickProcess(l10n),
                          ),
                          RecipeRow(
                            label: l10n.beanRoastLabel,
                            value: _roast?.label(l10n) ?? '',
                            onTap: () => _pickRoast(l10n),
                          ),
                          _dateRow(
                            label: l10n.beanRoastedOnRow,
                            clearTooltip: l10n.beanRoastDateClear,
                            date: _roastDate,
                            onPick: _pickRoastDate,
                            onClear: () => setState(() => _roastDate = null),
                            error: _error(
                              BeanFieldProblem.roastDateInFuture,
                              l10n.beanRoastDateFuture,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  gap,
                  // As notas do pacote (#77), na mesma roda das extrações.
                  MenuLabel(l10n.packNotesLabel),
                  const SizedBox(height: 4),
                  Text(
                    l10n.packNotesHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FlavorChips(
                    ids: _packNotes,
                    chooseLabel: l10n.packNotesChoose,
                    onChanged: (ids) => setState(() => _packNotes = ids),
                  ),
                  gap,
                  _more(l10n, moreOpen, bagError, openedError),
                  // Só quando o anterior ainda está aberto (#106).
                  if (widget.previous case final previous?
                      when !previous.archived) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(l10n.beanArchivePrevious),
                      subtitle: Text(l10n.beanArchivePreviousHint),
                      value: _archivePrevious,
                      onChanged: (archive) =>
                          setState(() => _archivePrevious = archive),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      // O botão grande embaixo, ao alcance do polegar.
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: BigButton(label: l10n.actionSave, onPressed: _save),
            ),
          ),
        ),
      ),
    );
  }

  /// "Mais detalhes": a variedade, o peso, a abertura, o pó e as notas.
  Widget _more(
    AppLocalizations l10n,
    bool open,
    String? bagError,
    String? openedError,
  ) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _moreOpen = !open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  Icon(open ? Icons.remove : Icons.add),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.shotMoreDetails,
                          style: theme.textTheme.titleSmall,
                        ),
                        if (!open) Text(l10n.beanMoreDetailsHint, style: muted),
                      ],
                    ),
                  ),
                  Icon(open ? Icons.expand_less : Icons.expand_more),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RecipeRow(
                    label: l10n.beanVarietyLabel,
                    value: _variety.text.trim(),
                    onTap: () => _pickVariety(l10n),
                  ),
                  RecipeRow(
                    label: l10n.beanBagRow,
                    value: _bag.text.trim(),
                    detail: _bag.text.trim().isEmpty ? '' : 'g',
                    error: bagError != null,
                    onTap: () => _pickBag(l10n),
                  ),
                  ?_errorText(bagError),
                  _dateRow(
                    label: l10n.beanOpenedOnRow,
                    clearTooltip: l10n.beanOpenedDateClear,
                    date: _openedDate,
                    onPick: _pickOpenedDate,
                    onClear: () => setState(() => _openedDate = null),
                    error: openedError,
                  ),
                  Text(l10n.beanOpenedDateHint, style: muted),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.beanGroundLabel),
                    subtitle: Text(l10n.beanGroundHint),
                    value: _ground,
                    onChanged: (ground) => setState(() => _ground = ground),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TextField(
                      controller: _notes,
                      minLines: 3,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.beanNotesLabel,
                        hintText: l10n.beanNotesHint,
                        alignLabelWithHint: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Uma opção da folha de escolha: o valor, o nome e uma frase.
typedef Choice<T> = ({T value, String label, String hint});

/// A folha de escolha do rótulo (#146): as opções explicadas numa frase, a
/// escolhida marcada, e "Pronto". Devolve a escolha (`value` nulo é "não
/// sei"), ou `null` se a folha foi fechada sem "Pronto".
Future<({T? value})?> pickChoice<T>(
  BuildContext context, {
  required String title,
  required T? current,
  required String unknown,
  required List<Choice<T>> options,
}) => showModalBottomSheet<({T? value})>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _ChoiceSheet<T>(
    title: title,
    current: current,
    unknown: unknown,
    options: options,
  ),
);

class _ChoiceSheet<T> extends StatefulWidget {
  const _ChoiceSheet({
    required this.title,
    required this.current,
    required this.unknown,
    required this.options,
  });

  final String title;
  final T? current;
  final String unknown;
  final List<Choice<T>> options;

  @override
  State<_ChoiceSheet<T>> createState() => _ChoiceSheetState<T>();
}

class _ChoiceSheetState<T> extends State<_ChoiceSheet<T>> {
  late T? _chosen = widget.current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget tile(T? value, String label, String? hint) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: hint == null ? null : Text(hint),
      selected: _chosen == value,
      trailing: _chosen == value ? const Icon(Icons.check) : null,
      onTap: () => setState(() => _chosen = value),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MenuLabel(widget.title),
              const SizedBox(height: 4),
              for (final option in widget.options) ...[
                tile(option.value, option.label, option.hint),
                const Divider(height: 1),
              ],
              tile(null, widget.unknown, null),
              const SizedBox(height: 12),
              BigButton(
                label: l10n.choiceDone,
                onPressed: () => Navigator.of(context).pop((value: _chosen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A folha de um texto do rótulo (#146): a origem, a variedade. O
/// teclado já aberto e as sugestões de antes. Devolve o texto, ou `null` se
/// a folha foi fechada sem "Pronto".
Future<String?> pickText(
  BuildContext context, {
  required String title,
  required String current,
  String? hint,
  List<String> suggestions = const [],
}) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _TextSheet(
    title: title,
    current: current,
    hint: hint,
    suggestions: suggestions,
  ),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.current,
    required this.hint,
    required this.suggestions,
  });

  final String title;
  final String current;
  final String? hint;
  final List<String> suggestions;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _text = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() => Navigator.of(context).pop(_text.text.trim());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typed = _text.text.trim().toLowerCase();
    // As de antes que combinam com o que foi digitado, menos a idêntica.
    final suggestions = widget.suggestions
        .where((s) => s.toLowerCase().contains(typed))
        .where((s) => s.toLowerCase() != typed)
        .take(8);
    return Padding(
      // A folha sobe junto com o teclado.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MenuLabel(widget.title),
              const SizedBox(height: 8),
              TextField(
                controller: _text,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _done(),
                decoration: InputDecoration(hintText: widget.hint),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final suggestion in suggestions)
                      ActionChip(
                        label: Text(suggestion),
                        onPressed: () => Navigator.of(context).pop(suggestion),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              BigButton(label: l10n.choiceDone, onPressed: _done),
            ],
          ),
        ),
      ),
    );
  }
}

/// Torrefação: texto livre, com sugestões das torrefações já digitadas.
class _RoasterField extends StatefulWidget {
  const _RoasterField({
    required this.controller,
    required this.data,
    required this.errorText,
    this.style,
  });

  final TextEditingController controller;
  final BrewData data;
  final String? errorText;
  final TextStyle? style;

  @override
  State<_RoasterField> createState() => _RoasterFieldState();
}

class _RoasterFieldState extends State<_RoasterField> {
  // Fica no State: um FocusNode criado no build perderia o foco a cada
  // reconstrução.
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawAutocomplete<String>(
    textEditingController: widget.controller,
    focusNode: _focus,
    optionsBuilder: (value) => roasterSuggestions(widget.data, value.text),
    fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
        TextField(
          controller: controller,
          focusNode: focusNode,
          textCapitalization: TextCapitalization.words,
          style: widget.style,
          onSubmitted: (_) => onSubmitted(),
          decoration: InputDecoration(
            labelText: context.l10n.beanRoasterLabel,
            errorText: widget.errorText,
          ),
        ),
    optionsViewBuilder: (context, onSelected, options) => Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240, maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            shrinkWrap: true,
            children: [
              for (final option in options)
                ListTile(title: Text(option), onTap: () => onSelected(option)),
            ],
          ),
        ),
      ),
    ),
  );
}

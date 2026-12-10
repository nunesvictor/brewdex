import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bean_text.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/tasting/presentation/flavor_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Novo grão ou, com [beanId], editar um grão. Tela cheia, por cima da
/// navegação.
class BeanFormPage extends StatelessWidget {
  const BeanFormPage({super.key, this.beanId, this.openedInApp = false});

  final String? beanId;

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
      return _BeanForm(data: data, bean: bean, openedInApp: openedInApp);
    },
  );
}

class _BeanForm extends ConsumerStatefulWidget {
  const _BeanForm({required this.data, this.bean, this.openedInApp = false});

  final BrewData data;
  final bool openedInApp;

  /// O grão sendo editado; `null` num grão novo.
  final Bean? bean;

  @override
  ConsumerState<_BeanForm> createState() => _BeanFormState();
}

class _BeanFormState extends ConsumerState<_BeanForm> {
  late final _roaster = TextEditingController(text: widget.bean?.roaster);
  late final _name = TextEditingController(text: widget.bean?.name);
  late final _origin = TextEditingController(text: widget.bean?.origin);
  late final _variety = TextEditingController(text: widget.bean?.variety);
  late final _notes = TextEditingController(text: widget.bean?.notes);
  late final _bag = TextEditingController(
    text: switch (widget.bean) {
      final bean? => BeanDraft.of(bean).bagGrams,
      null => null,
    },
  );
  late CoffeeProcess? _process = widget.bean?.process;
  late RoastLevel? _roast = widget.bean?.roastLevel;
  late bool _ground = widget.bean?.ground ?? false;
  late List<String> _packNotes = widget.bean?.packNotes ?? const [];
  late DateTime? _roastDate = widget.bean?.roastDate;

  /// No grão novo, hoje: o pacote costuma ser cadastrado quando é aberto
  /// (#30). Dá para trocar ou limpar.
  late DateTime? _openedDate = switch (widget.bean) {
    final bean? => bean.openedDate,
    null => DateUtils.dateOnly(_today),
  };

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

  /// Fechar volta à tela de onde o formulário foi aberto (o grão, ou a
  /// lista num grão novo), sem deixá-lo no histórico (#51).
  void _close() => context.leave(ref, switch (widget.bean) {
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
        id = await actions.create(draft);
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.actionClose,
          icon: const Icon(Icons.close),
          onPressed: _close,
        ),
        title: Text(widget.bean == null ? l10n.beanNew : l10n.beanEditTitle),
        actions: [
          TextButton(onPressed: _save, child: Text(l10n.actionSave)),
          const SizedBox(width: 8),
        ],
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
                  _RoasterField(
                    controller: _roaster,
                    data: widget.data,
                    errorText: _error(
                      BeanFieldProblem.roasterEmpty,
                      l10n.beanRoasterEmpty,
                    ),
                  ),
                  gap,
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.beanNameLabel,
                      errorText: _error(
                        BeanFieldProblem.nameEmpty,
                        l10n.beanNameEmpty,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Logo depois do nome: é o que mais muda o resto (#64).
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: Text(l10n.beanGroundLabel),
                    subtitle: Text(l10n.beanGroundHint),
                    value: _ground,
                    onChanged: (ground) => setState(() => _ground = ground),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _origin,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.beanOriginLabel,
                    ),
                  ),
                  gap,
                  DropdownButtonFormField<CoffeeProcess?>(
                    initialValue: _process,
                    decoration: InputDecoration(
                      labelText: l10n.beanProcessLabel,
                    ),
                    items: [
                      DropdownMenuItem(child: Text(l10n.beanProcessUnknown)),
                      for (final process in CoffeeProcess.values)
                        DropdownMenuItem(
                          value: process,
                          child: Text(process.label(l10n)),
                        ),
                    ],
                    onChanged: (process) => setState(() => _process = process),
                  ),
                  gap,
                  // A torra (#103): a dica de moagem do primeiro espresso
                  // (#104) parte dela.
                  DropdownButtonFormField<RoastLevel?>(
                    initialValue: _roast,
                    decoration: InputDecoration(labelText: l10n.beanRoastLabel),
                    items: [
                      DropdownMenuItem(child: Text(l10n.beanRoastUnknown)),
                      for (final level in RoastLevel.values)
                        DropdownMenuItem(
                          value: level,
                          child: Text(level.label(l10n)),
                        ),
                    ],
                    onChanged: (level) => setState(() => _roast = level),
                  ),
                  gap,
                  TextField(
                    controller: _variety,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.beanVarietyLabel,
                      hintText: l10n.beanVarietyHint,
                    ),
                  ),
                  gap,
                  _DateField(
                    label: l10n.beanRoastDateLabel,
                    clearTooltip: l10n.beanRoastDateClear,
                    date: _roastDate,
                    onPick: _pickRoastDate,
                    onClear: () => setState(() => _roastDate = null),
                    errorText: _error(
                      BeanFieldProblem.roastDateInFuture,
                      l10n.beanRoastDateFuture,
                    ),
                  ),
                  gap,
                  _DateField(
                    label: l10n.beanOpenedDateLabel,
                    clearTooltip: l10n.beanOpenedDateClear,
                    helperText: l10n.beanOpenedDateHint,
                    date: _openedDate,
                    onPick: _pickOpenedDate,
                    onClear: () => setState(() => _openedDate = null),
                    errorText: _error(
                      BeanFieldProblem.openedDateInFuture,
                      l10n.beanOpenedDateFuture,
                    ),
                  ),
                  gap,
                  TextField(
                    controller: _bag,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.beanBagLabel,
                      helperText: l10n.beanBagHint,
                      suffixText: 'g',
                      errorText: _error(
                        BeanFieldProblem.bagGramsInvalid,
                        l10n.beanBagInvalid,
                      ),
                    ),
                  ),
                  gap,
                  // As notas do pacote (#77), na mesma roda das extrações.
                  Text(l10n.packNotesLabel, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 4),
                  Text(
                    l10n.packNotesHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FlavorChips(
                    ids: _packNotes,
                    chooseLabel: l10n.packNotesChoose,
                    onChanged: (ids) => setState(() => _packNotes = ids),
                  ),
                  gap,
                  TextField(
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
                ],
              ),
            ),
          ),
        ],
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
  });

  final TextEditingController controller;
  final BrewData data;
  final String? errorText;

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

/// Uma data (torra ou abertura): abre o calendário; um botão limpa.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.clearTooltip,
    required this.date,
    required this.onPick,
    required this.onClear,
    required this.errorText,
    this.helperText,
  });

  final String label;
  final String clearTooltip;
  final String? helperText;
  final DateTime? date;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        isEmpty: date == null,
        decoration: InputDecoration(
          labelText: label,
          helperText: helperText,
          errorText: errorText,
          suffixIcon: date == null
              ? const Icon(Icons.calendar_today_outlined)
              : IconButton(
                  tooltip: clearTooltip,
                  icon: const Icon(Icons.clear),
                  onPressed: onClear,
                ),
        ),
        child: Text(date == null ? '' : formatDate(l10n, date!)),
      ),
    );
  }
}

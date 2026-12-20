import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/gordo_combination.dart';
import '../models/gordo_draw.dart';
import '../models/gordo_statistics.dart';
import '../services/combinations_store.dart';
import '../services/draw_import_parser.dart';
import '../services/draws_store.dart';
import '../services/selae_service.dart';
import '../widgets/gordo_logo.dart';

enum _GenStrategy { random, hot, cold, mixed }

class HomeScreen extends StatefulWidget {
  HomeScreen({
    super.key,
    SelaeService? service,
    CombinationsStore? combinationsStore,
    DrawsStore? drawsStore,
    Future<String> Function()? bundledHistoryLoader,
  }) : _service = service ?? SelaeService(),
       _combinationsStore = combinationsStore ?? CombinationsStore(),
       _drawsStore = drawsStore ?? DrawsStore(),
       _bundledHistoryLoader =
           bundledHistoryLoader ??
           (() => rootBundle.loadString('assets/gordo_history.csv')),
       _ownsService = service == null;

  final SelaeService _service;
  final CombinationsStore _combinationsStore;
  final DrawsStore _drawsStore;
  final Future<String> Function() _bundledHistoryLoader;
  final bool _ownsService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  GordoCombination? _currentCombination;
  Set<int> _pickerSelection = {};
  int _pickerClave = 0;
  List<GordoCombination> _savedCombinations = [];
  List<GordoDraw> _allDraws = [];
  bool _savedLoading = true;
  bool _historyLoading = false;
  bool _historyLoaded = false;
  bool _showFullHistory = false;
  HistoryPeriod _historyPeriod = HistoryPeriod.sixMonths;
  String? _savedError;
  String? _historyError;
  String? _historyNotice;
  String? _historySource;
  DateTime? _lastUpdated;

  @override
  void initState() {
    super.initState();
    _loadSavedCombinations();
    _loadHistory();
  }

  @override
  void dispose() {
    if (widget._ownsService) widget._service.close();
    super.dispose();
  }

  Future<void> _loadSavedCombinations() async {
    try {
      final saved = await widget._combinationsStore.load();
      if (!mounted) return;
      setState(() {
        _savedCombinations = saved;
        _savedLoading = false;
        _savedError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _savedLoading = false;
        _savedError = 'No se pudieron leer las combinaciones: $error';
      });
    }
  }

  Future<void> _loadHistory() async {
    if (_historyLoading) return;
    setState(() {
      _historyLoading = true;
      _historyError = null;
      _historyNotice = null;
    });

    List<GordoDraw> savedDraws;
    try {
      savedDraws = await widget._drawsStore.load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _historyLoading = false;
        _historyLoaded = true;
        _historyError = 'No se pudo leer el historial guardado: $error';
      });
      return;
    }

    if (savedDraws.isEmpty) {
      try {
        final bundledCsv = await widget._bundledHistoryLoader();
        final bundledDraws = const DrawImportParser().parse(bundledCsv);
        savedDraws = await widget._drawsStore.merge(bundledDraws);
        _historySource ??= 'Histórico incluido (Lotoideas)';
      } catch (_) {
        // Ignore bundled seed failure and fall back to online fetch.
      }
    } else {
      _historySource ??= 'Guardado en este dispositivo';
    }

    if (!mounted) return;
    setState(() {
      _allDraws = savedDraws;
      _historyLoaded = true;
    });

    try {
      final result = await widget._service.fetchHistory();
      final mergedDraws = await widget._drawsStore.merge(result.draws);
      if (!mounted) return;
      setState(() {
        _allDraws = mergedDraws;
        _historyLoading = false;
        _historyLoaded = true;
        _lastUpdated = DateTime.now();
        _historySource = result.sourceName;
        _historyError = null;
        _historyNotice = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _historyLoading = false;
        _historyLoaded = true;
        if (_allDraws.isEmpty) {
          _historyError = 'No se pudo actualizar el historial: $error';
        } else {
          _historyNotice =
              'Sin conexión para actualizar en línea. Se muestran los sorteos '
              'guardados en este dispositivo.';
        }
      });
    }
  }

  Future<void> _openSelaeHomepage() async {
    final uri = Uri.parse('https://www.loteriasyapuestas.es/es');
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir la web de SELAE.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la web de SELAE.')),
      );
    }
  }

  Future<void> _importHistory() async {
    final controller = TextEditingController();
    try {
      final contents = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Importar resultados'),
          content: SizedBox(
            width: 520,
            child: TextField(
              controller: controller,
              minLines: 6,
              maxLines: 12,
              scrollPadding: const EdgeInsets.all(24),
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                hintText: 'fecha;n1;n2;n3;n4;n5;clave\nAAAA-MM-DD;... o JSON',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Importar'),
            ),
          ],
        ),
      );
      if (contents == null) return;
      final imported = const DrawImportParser().parse(contents);
      final merged = await widget._drawsStore.merge(imported);
      if (!mounted) return;
      final recent = GordoStatistics.lastYear(merged);
      setState(() {
        _allDraws = merged;
        _historyLoaded = true;
        _historyError = null;
        _historySource = 'Importación manual';
        _historyNotice =
            'Importados ${imported.length} sorteos. '
            'Se muestran ${recent.length} del último año.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (_allDraws.isEmpty) {
          _historyError = 'No se pudo importar el archivo: $error';
          _historyLoaded = true;
        } else {
          _historyNotice = 'No se pudo importar el texto: $error';
        }
      });
    } finally {
      controller.dispose();
    }
  }

  Future<void> _saveCombination(GordoCombination? combination) async {
    if (combination == null || _savedLoading) return;
    final periodDraws = _showFullHistory
        ? _allDraws
        : GordoStatistics.lastYear(_allDraws);
    final statsDraws = periodDraws.isNotEmpty ? periodDraws : _allDraws;
    final statistics = statsDraws.isEmpty
        ? null
        : GordoStatistics.fromDraws(statsDraws);

    final toSave = combination.withStats(
      strategy: combination.strategy ?? 'Guardada',
      statistics: statistics,
    );

    if (_savedCombinations.contains(toSave)) {
      _showMessage('Esa combinación ya está guardada.');
      return;
    }
    try {
      final saved = await widget._combinationsStore.save(toSave);
      if (!mounted) return;
      setState(() => _savedCombinations = saved);
      _showMessage('Combinación guardada con todas sus características.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('No se pudo guardar la combinación: $error');
    }
  }

  Future<void> _deleteCombination(GordoCombination combination) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar combinación'),
        content: const Text('¿Quieres quitar esta combinación de Guardadas?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final saved = await widget._combinationsStore.delete(combination);
      if (!mounted) return;
      setState(() => _savedCombinations = saved);
    } catch (error) {
      if (!mounted) return;
      _showMessage('No se pudo eliminar la combinación: $error');
    }
  }

  _GenStrategy _selectedGenStrategy = _GenStrategy.random;

  Future<void> _chooseCombination() async {
    final periodDraws = _showFullHistory
        ? _allDraws
        : GordoStatistics.lastYear(_allDraws);
    final statsDraws = periodDraws.isNotEmpty ? periodDraws : _allDraws;
    final statistics = statsDraws.isEmpty
        ? null
        : GordoStatistics.fromDraws(statsDraws);

    final selected = await showModalBottomSheet<GordoCombination>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ManualCombinationPicker(
        statistics: statistics,
        initialSelection: _pickerSelection,
        initialClave: _pickerClave,
        onDraftChanged: (selection, clave) {
          _pickerSelection = selection;
          _pickerClave = clave;
        },
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _currentCombination = selected;
        _pickerSelection = {};
        _pickerClave = 0;
      });
    }
  }

  void _generateSelectedStrategy() {
    final periodDraws = _showFullHistory
        ? _allDraws
        : GordoStatistics.lastYear(_allDraws);
    final statsDraws = periodDraws.isNotEmpty ? periodDraws : _allDraws;
    final stats = statsDraws.isEmpty
        ? null
        : GordoStatistics.fromDraws(statsDraws);

    setState(() {
      _currentCombination = switch (_selectedGenStrategy) {
        _GenStrategy.random => GordoCombination.random(),
        _GenStrategy.hot =>
          stats != null
              ? GordoCombination.hot(stats)
              : GordoCombination.random(),
        _GenStrategy.cold =>
          stats != null
              ? GordoCombination.cold(stats)
              : GordoCombination.random(),
        _GenStrategy.mixed =>
          stats != null
              ? GordoCombination.mixed(stats)
              : GordoCombination.random(),
      };
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _selectTab(int index) {
    setState(() => _selectedTab = index);
    if ((index == 1 || index == 3) && !_historyLoaded) _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final periodDraws = _showFullHistory
        ? _allDraws
        : GordoStatistics.lastYear(_allDraws);
    final statsDraws = periodDraws.isNotEmpty ? periodDraws : _allDraws;
    final statistics = statsDraws.isEmpty
        ? null
        : GordoStatistics.fromDraws(statsDraws);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const GordoLogo(size: 38, showTitle: false),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'GordoSimple Pro',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (_selectedTab == 1) ...[
            IconButton(
              onPressed: _importHistory,
              tooltip: 'Pegar CSV o JSON',
              icon: const Icon(Icons.file_upload_outlined),
            ),
            IconButton(
              onPressed: _historyLoading ? null : _loadHistory,
              tooltip: 'Actualizar historial',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ],
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _GeneratorPage(
            combination: _currentCombination,
            statistics: statistics,
            showFullHistory: _showFullHistory,
            selectedStrategy: _selectedGenStrategy,
            onStrategyChanged: (strategy) {
              setState(() => _selectedGenStrategy = strategy);
            },
            onTogglePeriod: (full) {
              setState(() => _showFullHistory = full);
            },
            onGenerate: _generateSelectedStrategy,
            onGenerateHot: () {
              final stats = statistics;
              setState(() {
                _selectedGenStrategy = _GenStrategy.hot;
                _currentCombination = stats != null
                    ? GordoCombination.hot(stats)
                    : GordoCombination.random();
              });
            },
            onGenerateCold: () {
              final stats = statistics;
              setState(() {
                _selectedGenStrategy = _GenStrategy.cold;
                _currentCombination = stats != null
                    ? GordoCombination.cold(stats)
                    : GordoCombination.random();
              });
            },
            onGenerateMixed: () {
              final stats = statistics;
              setState(() {
                _selectedGenStrategy = _GenStrategy.mixed;
                _currentCombination = stats != null
                    ? GordoCombination.mixed(stats)
                    : GordoCombination.random();
              });
            },
            onChoose: _chooseCombination,
            onSave: () => _saveCombination(_currentCombination),
            onClear: () {
              setState(() => _currentCombination = null);
            },
          ),
          _HistoryPage(
            allDraws: _allDraws,
            period: _historyPeriod,
            onPeriodChanged: (period) {
              setState(() => _historyPeriod = period);
            },
            isLoading: _historyLoading,
            isLoaded: _historyLoaded,
            error: _historyError,
            notice: _historyNotice,
            sourceName: _historySource,
            lastUpdated: _lastUpdated,
            onImport: _importHistory,
            onOpenSelae: _openSelaeHomepage,
          ),
          _SavedPage(
            combinations: _savedCombinations,
            statistics: statistics,
            isLoading: _savedLoading,
            error: _savedError,
            onRetry: _loadSavedCombinations,
            onDelete: _deleteCombination,
            onUse: (combination) {
              setState(() {
                _currentCombination = combination;
                _selectedTab = 0;
              });
            },
          ),
          _VerifyPage(
            combinations: _savedCombinations,
            allDraws: _allDraws,
            isLoaded: _historyLoaded,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.casino_outlined),
            selectedIcon: Icon(Icons.casino),
            label: 'Generar',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Historial',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks),
            label: 'Guardadas',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Verificar',
          ),
        ],
      ),
    );
  }
}

class _GeneratorPage extends StatelessWidget {
  const _GeneratorPage({
    required this.combination,
    required this.statistics,
    required this.showFullHistory,
    required this.selectedStrategy,
    required this.onStrategyChanged,
    required this.onTogglePeriod,
    required this.onGenerate,
    required this.onGenerateHot,
    required this.onGenerateCold,
    required this.onGenerateMixed,
    required this.onChoose,
    required this.onSave,
    required this.onClear,
  });

  final GordoCombination? combination;
  final GordoStatistics? statistics;
  final bool showFullHistory;
  final _GenStrategy selectedStrategy;
  final ValueChanged<_GenStrategy> onStrategyChanged;
  final ValueChanged<bool> onTogglePeriod;
  final VoidCallback onGenerate;
  final VoidCallback onGenerateHot;
  final VoidCallback onGenerateCold;
  final VoidCallback onGenerateMixed;
  final VoidCallback onChoose;
  final VoidCallback onSave;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final hotNumbers =
        statistics?.mostFrequentNumbers().map((entry) => entry.key).toSet() ??
        const <int>{};
    final coldNumbers =
        statistics?.leastFrequentNumbers().map((entry) => entry.key).toSet() ??
        const <int>{};
    final hotClaves =
        statistics?.mostFrequentClaves().map((entry) => entry.key).toSet() ??
        const <int>{};
    final coldClaves =
        statistics?.leastFrequentClaves().map((entry) => entry.key).toSet() ??
        const <int>{};

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text(
          'Tu combinación',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          'Elige 5 números del 1 al 54 y una clave del 0 al 9.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
            child: combination == null
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No hay ninguna combinación generada todavía.\nPulsa un botón de abajo para generar o elegir números.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: Colors.black54),
                    ),
                  )
                : Column(
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 12,
                        children: [
                          for (final number in combination!.numbers)
                            _BallWithFrequency(
                              number: number,
                              count: statistics?.numberCounts[number],
                              temperature: _temperatureLabel(
                                number,
                                hot: hotNumbers,
                                cold: coldNumbers,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Clave',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(width: 12),
                          _BallWithFrequency(
                            number: combination!.clave,
                            isClave: true,
                            count: statistics?.claveCounts[combination!.clave],
                            temperature: _temperatureLabel(
                              combination!.clave,
                              hot: hotClaves,
                              cold: coldClaves,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: onSave,
                              icon: const Icon(
                                Icons.bookmark_add_outlined,
                                size: 18,
                              ),
                              label: const Text('Guardar'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFB3261E),
                                side: const BorderSide(
                                  color: Color(0xFFB3261E),
                                ),
                              ),
                              onPressed: onClear,
                              icon: const Icon(
                                Icons.delete_sweep_outlined,
                                size: 18,
                              ),
                              label: const Text('Vaciar generador'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Selector de estrategia',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SegmentedButton<_GenStrategy>(
          segments: const [
            ButtonSegment(
              value: _GenStrategy.random,
              label: Text('Aleatoria'),
              icon: Icon(Icons.casino_outlined, size: 16),
            ),
            ButtonSegment(
              value: _GenStrategy.hot,
              label: Text('Calientes'),
              icon: Icon(Icons.local_fire_department, size: 16),
            ),
            ButtonSegment(
              value: _GenStrategy.cold,
              label: Text('Frías'),
              icon: Icon(Icons.ac_unit, size: 16),
            ),
            ButtonSegment(
              value: _GenStrategy.mixed,
              label: Text('Mixta'),
              icon: Icon(Icons.alt_route, size: 16),
            ),
          ],
          selected: {selectedStrategy},
          onSelectionChanged: (selection) => onStrategyChanged(selection.first),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: onGenerate,
            icon: Icon(switch (selectedStrategy) {
              _GenStrategy.random => Icons.casino_outlined,
              _GenStrategy.hot => Icons.local_fire_department,
              _GenStrategy.cold => Icons.ac_unit,
              _GenStrategy.mixed => Icons.alt_route,
            }),
            label: Text(switch (selectedStrategy) {
              _GenStrategy.random => 'Generar combinación al azar',
              _GenStrategy.hot => 'Generar combinación caliente',
              _GenStrategy.cold => 'Generar combinación fría',
              _GenStrategy.mixed => 'Generar combinación mixta',
            }),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB3261E),
                  side: const BorderSide(color: Color(0xFFB3261E)),
                ),
                onPressed: onGenerateHot,
                icon: const Icon(Icons.local_fire_department, size: 18),
                label: const Text('Calientes'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1565C0),
                  side: const BorderSide(color: Color(0xFF1565C0)),
                ),
                onPressed: onGenerateCold,
                icon: const Icon(Icons.ac_unit, size: 18),
                label: const Text('Fríos'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF8B2433),
                  side: const BorderSide(color: Color(0xFF8B2433)),
                ),
                onPressed: onGenerateMixed,
                icon: const Icon(Icons.alt_route, size: 18),
                label: const Text('Mixtos'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: onChoose,
          icon: const Icon(Icons.tune),
          label: const Text('Elegir mis números'),
        ),
        if (statistics != null) ...[
          const SizedBox(height: 22),
          Text(
            'Números calientes y fríos',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Último año')),
              ButtonSegment(value: true, label: Text('Histórico completo')),
            ],
            selected: {showFullHistory},
            onSelectionChanged: (selection) => onTogglePeriod(selection.first),
          ),
          const SizedBox(height: 12),
          _StatisticsCard(
            statistics: statistics!,
            showFullHistory: showFullHistory,
            title: 'Calientes y fríos · ${statistics!.drawCount} sorteos',
          ),
        ],
        const SizedBox(height: 22),
        const Center(
          child: Text(
            'La combinación se guarda solo en este dispositivo. '
            'El azar no predice ni aumenta la probabilidad de ganar.',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  static _NumberTemperature? _temperatureLabel(
    int value, {
    required Set<int> hot,
    required Set<int> cold,
  }) {
    if (hot.contains(value)) return _NumberTemperature.hot;
    if (cold.contains(value)) return _NumberTemperature.cold;
    return null;
  }
}

enum _NumberTemperature { hot, cold }

class _BallWithFrequency extends StatelessWidget {
  const _BallWithFrequency({
    required this.number,
    this.isClave = false,
    this.count,
    this.temperature,
    this.temperatureAsBadge = false,
  });

  final int number;
  final bool isClave;
  final int? count;
  final _NumberTemperature? temperature;
  final bool temperatureAsBadge;

  @override
  Widget build(BuildContext context) {
    final tempColor = switch (temperature) {
      _NumberTemperature.hot => const Color(0xFFB3261E),
      _NumberTemperature.cold => const Color(0xFF1565C0),
      null => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    final tempText = switch (temperature) {
      _NumberTemperature.hot => 'Caliente',
      _NumberTemperature.cold => 'Frío',
      null => null,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _NumberBall(number: number, isClave: isClave),
        if (count != null) ...[
          const SizedBox(height: 6),
          Text(
            _formatCount(count!),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(fontWeight: FontWeight.w600, color: tempColor),
          ),
          if (tempText != null) ...[
            const SizedBox(height: 4),
            if (temperatureAsBadge)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: tempColor.withAlpha(22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tempColor.withAlpha(70)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      temperature == _NumberTemperature.hot
                          ? Icons.local_fire_department_rounded
                          : Icons.ac_unit_rounded,
                      size: 11,
                      color: tempColor,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      tempText,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: tempColor,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                tempText,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: tempColor,
                ),
              ),
          ],
        ],
      ],
    );
  }

  static String _formatCount(int count) =>
      count == 1 ? '1 vez' : '$count veces';
}

class _HistoryPage extends StatelessWidget {
  const _HistoryPage({
    required this.allDraws,
    required this.period,
    required this.onPeriodChanged,
    required this.isLoading,
    required this.isLoaded,
    required this.error,
    required this.notice,
    required this.sourceName,
    required this.lastUpdated,
    required this.onImport,
    required this.onOpenSelae,
  });

  final List<GordoDraw> allDraws;
  final HistoryPeriod period;
  final ValueChanged<HistoryPeriod> onPeriodChanged;
  final bool isLoading;
  final bool isLoaded;
  final String? error;
  final String? notice;
  final String? sourceName;
  final DateTime? lastUpdated;
  final VoidCallback onImport;
  final VoidCallback onOpenSelae;

  @override
  Widget build(BuildContext context) {
    if (isLoading && allDraws.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Consultando el historial de sorteos...'),
          ],
        ),
      );
    }
    if (error != null && allDraws.isEmpty) {
      return _MessageState(
        icon: Icons.cloud_off_outlined,
        message: error!,
        actionLabel: 'Pegar CSV o JSON',
        onAction: onImport,
      );
    }
    if (isLoaded && allDraws.isEmpty) {
      return _MessageState(
        icon: Icons.event_busy_outlined,
        message:
            'No hay sorteos guardados. Pega el contenido de '
            'un archivo CSV o JSON con los resultados y sus fechas.',
        actionLabel: 'Pegar resultados',
        onAction: onImport,
      );
    }
    if (!isLoaded) {
      return const Center(
        child: Text('Abre Historial para consultar los sorteos.'),
      );
    }

    final draws = GordoStatistics.filterByPeriod(allDraws, period);
    final statistics = GordoStatistics.fromDraws(
      draws.isNotEmpty ? draws : allDraws,
    );

    final titlePeriodText = switch (period) {
      HistoryPeriod.oneMonth => 'Historial (Último mes)',
      HistoryPeriod.threeMonths => 'Historial (Últimos 3 meses)',
      HistoryPeriod.sixMonths => 'Historial (Últimos 6 meses)',
      HistoryPeriod.oneYear => 'Historial (Último año)',
      HistoryPeriod.full => 'Histórico completo',
    };

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: draws.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titlePeriodText,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                lastUpdated == null
                    ? '${allDraws.length} sorteos guardados · Fuente: ${sourceName ?? 'Local'}'
                    : 'Actualizado ${_formatTime(lastUpdated!)} · Fuente: ${sourceName ?? 'Lotoideas'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (notice != null) ...[
                const SizedBox(height: 4),
                Text(notice!, style: Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: onOpenSelae,
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Página oficial de SELAE'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: SegmentedButton<HistoryPeriod>(
                  segments: const [
                    ButtonSegment(
                      value: HistoryPeriod.oneMonth,
                      label: Text('1 mes'),
                    ),
                    ButtonSegment(
                      value: HistoryPeriod.threeMonths,
                      label: Text('3 meses'),
                    ),
                    ButtonSegment(
                      value: HistoryPeriod.sixMonths,
                      label: Text('6 meses'),
                    ),
                    ButtonSegment(
                      value: HistoryPeriod.oneYear,
                      label: Text('1 año'),
                    ),
                    ButtonSegment(
                      value: HistoryPeriod.full,
                      label: Text('Todo'),
                    ),
                  ],
                  selected: {period},
                  onSelectionChanged: (selection) =>
                      onPeriodChanged(selection.first),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Sorteos (${draws.length})',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (draws.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'No hay sorteos en este periodo. Cambia de filtro para consultar otros sorteos.',
                  ),
                ),
            ],
          );
        }
        return _DrawCard(draw: draws[index - 1], statistics: statistics);
      },
    );
  }

  String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}

class _StatisticsCard extends StatelessWidget {
  const _StatisticsCard({
    required this.statistics,
    required this.showFullHistory,
    this.title,
  });

  final GordoStatistics statistics;
  final bool showFullHistory;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title ?? 'Frecuencias · ${statistics.drawCount} sorteos',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              showFullHistory
                  ? 'Top 20 números más y menos frecuentes desde 2005.'
                  : 'Top 20 números más y menos frecuentes en el último año.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _FrequencyGroup(
              title: '🔥 Top 20 Números calientes (más salen)',
              entries: statistics.mostFrequentNumbers(limit: 20),
              isHot: true,
            ),
            const SizedBox(height: 18),
            _FrequencyGroup(
              title: '❄️ Top 20 Números fríos (menos salen)',
              entries: statistics.leastFrequentNumbers(limit: 20),
              isHot: false,
            ),
            const SizedBox(height: 18),
            _FrequencyGroup(
              title: '🔥 Claves calientes (más salen)',
              entries: statistics.mostFrequentClaves(limit: 5),
              isClave: true,
              isHot: true,
            ),
            const SizedBox(height: 18),
            _FrequencyGroup(
              title: '❄️ Claves frías (menos salen)',
              entries: statistics.leastFrequentClaves(limit: 5),
              isClave: true,
              isHot: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _FrequencyGroup extends StatelessWidget {
  const _FrequencyGroup({
    required this.title,
    required this.entries,
    this.isClave = false,
    this.isHot = true,
  });

  final String title;
  final List<MapEntry<int, int>> entries;
  final bool isClave;
  final bool isHot;

  @override
  Widget build(BuildContext context) {
    final color = isHot ? const Color(0xFFB3261E) : const Color(0xFF1565C0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w700, color: color),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 14,
          children: [
            for (final entry in entries)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _NumberBall(
                    number: entry.key,
                    isClave: isClave,
                    compact: true,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${entry.value} ${entry.value == 1 ? 'vez' : 'veces'}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _DrawCard extends StatelessWidget {
  const _DrawCard({required this.draw, this.statistics});

  final GordoDraw draw;
  final GordoStatistics? statistics;

  @override
  Widget build(BuildContext context) {
    final hotNumbers =
        statistics
            ?.mostFrequentNumbers(limit: 20)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};
    final coldNumbers =
        statistics
            ?.leastFrequentNumbers(limit: 20)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};
    final hotClaves =
        statistics
            ?.mostFrequentClaves(limit: 5)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};
    final coldClaves =
        statistics
            ?.leastFrequentClaves(limit: 5)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    draw.formattedDate,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B2433).withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Sorteo ${draw.id}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF8B2433),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 14,
              children: [
                for (final number in draw.combination.numbers)
                  _BallWithFrequency(
                    number: number,
                    count: statistics?.numberCounts[number],
                    temperature: _temperatureLabel(
                      number,
                      hot: hotNumbers,
                      cold: coldNumbers,
                    ),
                    temperatureAsBadge: true,
                  ),
                _BallWithFrequency(
                  number: draw.combination.clave,
                  isClave: true,
                  count: statistics?.claveCounts[draw.combination.clave],
                  temperature: _temperatureLabel(
                    draw.combination.clave,
                    hot: hotClaves,
                    cold: coldClaves,
                  ),
                  temperatureAsBadge: true,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'La última bola dorada es la clave.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }

  static _NumberTemperature? _temperatureLabel(
    int value, {
    required Set<int> hot,
    required Set<int> cold,
  }) {
    if (hot.contains(value)) return _NumberTemperature.hot;
    if (cold.contains(value)) return _NumberTemperature.cold;
    return null;
  }
}

class _SavedPage extends StatelessWidget {
  const _SavedPage({
    required this.combinations,
    this.statistics,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onDelete,
    required this.onUse,
  });

  final List<GordoCombination> combinations;
  final GordoStatistics? statistics;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<GordoCombination> onDelete;
  final ValueChanged<GordoCombination> onUse;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return _MessageState(
        icon: Icons.bookmark_border,
        message: error!,
        actionLabel: 'Reintentar',
        onAction: onRetry,
      );
    }
    if (combinations.isEmpty) {
      return const _MessageState(
        icon: Icons.bookmarks_outlined,
        message: 'Aún no tienes combinaciones guardadas.',
        detail: 'Genera o elige una combinación y pulsa «Guardar combinación».',
      );
    }

    final hotNumbers =
        statistics
            ?.mostFrequentNumbers(limit: 20)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};
    final coldNumbers =
        statistics
            ?.leastFrequentNumbers(limit: 20)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};
    final hotClaves =
        statistics
            ?.mostFrequentClaves(limit: 5)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};
    final coldClaves =
        statistics
            ?.leastFrequentClaves(limit: 5)
            .map((entry) => entry.key)
            .toSet() ??
        const <int>{};

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          'Combinaciones guardadas (${combinations.length})',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Guardadas con sus características estadísticas (calientes, fríos y frecuencias).',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        for (final combination in combinations)
          Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _strategyColor(combination.strategy)
                              .withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _strategyLabel(combination.strategy),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _strategyColor(combination.strategy),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (combination.createdAt != null)
                        Text(
                          _formatDate(combination.createdAt!),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      IconButton(
                        tooltip: 'Eliminar combinación',
                        onPressed: () => onDelete(combination),
                        icon: const Icon(Icons.delete_outline, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 14,
                    children: [
                      for (final number in combination.numbers)
                        _BallWithFrequency(
                          number: number,
                          count:
                              combination.savedNumberCounts?[number] ??
                              statistics?.numberCounts[number],
                          temperature: _temperatureLabel(
                            number,
                            hot: hotNumbers,
                            cold: coldNumbers,
                          ),
                        ),
                      _BallWithFrequency(
                        number: combination.clave,
                        isClave: true,
                        count:
                            combination.savedClaveCount ??
                            statistics?.claveCounts[combination.clave],
                        temperature: _temperatureLabel(
                          combination.clave,
                          hot: hotClaves,
                          cold: coldClaves,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => onUse(combination),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Cargar en el Generador'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static String _strategyLabel(String? strategy) => switch (strategy) {
    'Caliente' => '🔥 Estrategia Caliente',
    'Fría' => '❄️ Estrategia Fría',
    'Mixta' => '🔀 Estrategia Mixta',
    'Aleatoria' => '🎲 Combinación Aleatoria',
    'Manual' => '✏️ Selección Manual',
    _ => '⭐ Combinación Guardada',
  };

  static Color _strategyColor(String? strategy) => switch (strategy) {
    'Caliente' => const Color(0xFFB3261E),
    'Fría' => const Color(0xFF1565C0),
    'Mixta' => const Color(0xFF8B2433),
    _ => const Color(0xFFC79A34),
  };

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static _NumberTemperature? _temperatureLabel(
    int value, {
    required Set<int> hot,
    required Set<int> cold,
  }) {
    if (hot.contains(value)) return _NumberTemperature.hot;
    if (cold.contains(value)) return _NumberTemperature.cold;
    return null;
  }
}

class _VerifyPage extends StatelessWidget {
  const _VerifyPage({
    required this.combinations,
    required this.allDraws,
    required this.isLoaded,
  });

  final List<GordoCombination> combinations;
  final List<GordoDraw> allDraws;
  final bool isLoaded;

  @override
  Widget build(BuildContext context) {
    if (!isLoaded) {
      return const Center(
        child: Text('Abre Historial para consultar los sorteos.'),
      );
    }
    if (combinations.isEmpty) {
      return const _MessageState(
        icon: Icons.fact_check_outlined,
        message: 'Aún no tienes combinaciones guardadas para verificar.',
        detail: 'Guarda una combinación en el Generador y después comprueba aquí sus sorteos futuros.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          'Verificar apuestas guardadas',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Cada combinación se compara con los sorteos posteriores a su fecha de guardado.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        for (final combination in combinations)
          _VerifyCombinationCard(combination: combination, allDraws: allDraws),
      ],
    );
  }
}

class _VerifyResult {
  const _VerifyResult({
    required this.draw,
    required this.matches,
    required this.claveMatch,
  });

  final GordoDraw draw;
  final int matches;
  final bool claveMatch;
}

class _VerifyCombinationCard extends StatelessWidget {
  const _VerifyCombinationCard({
    required this.combination,
    required this.allDraws,
  });

  final GordoCombination combination;
  final List<GordoDraw> allDraws;

  @override
  Widget build(BuildContext context) {
    final createdAt = combination.createdAt;
    final futureDraws = allDraws.where((draw) {
      return createdAt == null || draw.date.isAfter(createdAt);
    }).toList();

    final results =
        futureDraws
            .map(
              (draw) => _VerifyResult(
                draw: draw,
                matches: combination.numbers
                    .where(draw.combination.numbers.contains)
                    .length,
                claveMatch: combination.clave == draw.combination.clave,
              ),
            )
            .toList()
          ..sort((a, b) {
            final scoreA = a.matches + (a.claveMatch ? 1 : 0);
            final scoreB = b.matches + (b.claveMatch ? 1 : 0);
            return scoreB != scoreA
                ? scoreB.compareTo(scoreA)
                : b.draw.date.compareTo(a.draw.date);
          });
    final hits = results
        .where((result) => result.matches > 0 || result.claveMatch)
        .toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final number in combination.numbers)
                  _NumberBall(number: number, compact: true),
                _NumberBall(
                  number: combination.clave,
                  isClave: true,
                  compact: true,
                ),
              ],
            ),
            if (createdAt != null) ...[
              const SizedBox(height: 12),
              Text(
                'Guardada el ${_formatDate(createdAt)}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Revisados ${futureDraws.length} sorteos posteriores al guardado.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (hits.isEmpty)
              const Text('Sin coincidencias en los sorteos posteriores.'),
            for (final result in hits.take(10)) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${result.draw.formattedDate} · Sorteo ${result.draw.id}',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${result.matches}/5 números',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: result.matches >= 3
                          ? const Color(0xFF8B2433)
                          : null,
                    ),
                  ),
                  if (result.claveMatch) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: Color(0xFF8B2433),
                    ),
                    const SizedBox(width: 2),
                    const Text(
                      'Clave',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8B2433),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (hits.length > 10) ...[
              const SizedBox(height: 8),
              const Text(
                'Mostrando los 10 mejores resultados.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class _ManualCombinationPicker extends StatefulWidget {
  const _ManualCombinationPicker({
    this.statistics,
    required this.initialSelection,
    required this.initialClave,
    required this.onDraftChanged,
  });

  final GordoStatistics? statistics;
  final Set<int> initialSelection;
  final int initialClave;
  final void Function(Set<int> selection, int clave) onDraftChanged;

  @override
  State<_ManualCombinationPicker> createState() =>
      _ManualCombinationPickerState();
}

class _ManualCombinationPickerState extends State<_ManualCombinationPicker> {
  late final Set<int> _selected;
  late int _clave;

  @override
  void initState() {
    super.initState();
    _selected = Set<int>.of(widget.initialSelection);
    _clave = widget.initialClave;
  }

  void _updateDraft(VoidCallback mutate) {
    setState(() {
      mutate();
      widget.onDraftChanged(Set<int>.of(_selected), _clave);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hotNumbers =
        widget.statistics?.mostFrequentNumbers().map((e) => e.key).toSet() ??
        const <int>{};
    final coldNumbers =
        widget.statistics?.leastFrequentNumbers().map((e) => e.key).toSet() ??
        const <int>{};

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Elige tus números y clave',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Seleccionados: ${_selected.length}/5. Conoce estadísticas y frecuencias mientras los eliges.',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_selected.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFB3261E),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _updateDraft(() => _selected.clear()),
                        icon: const Icon(Icons.refresh_outlined, size: 16),
                        label: const Text('Limpiar'),
                      ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.close),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                itemCount: 54,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, index) {
                  final number = index + 1;
                  final selected = _selected.contains(number);
                  final count = widget.statistics?.numberCounts[number];
                  final accentColor = hotNumbers.contains(number)
                      ? const Color(0xFFB3261E)
                      : coldNumbers.contains(number)
                      ? const Color(0xFF1565C0)
                      : Theme.of(context).colorScheme.outline;

                  return _PickerCell(
                    key: ValueKey('picker_numero_$number'),
                    label: '$number',
                    countLabel: count != null ? '$count vcs' : null,
                    selected: selected,
                    accentColor: accentColor,
                    onTap: () => _updateDraft(() {
                      if (selected) {
                        _selected.remove(number);
                      } else if (_selected.length < 5) {
                        _selected.add(number);
                      }
                    }),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Elige la Clave (0-9)',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 10,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.0,
              ),
              itemBuilder: (context, key) => _PickerCell(
                key: ValueKey('picker_clave_$key'),
                label: '$key',
                countLabel: '${widget.statistics?.claveCounts[key] ?? 0}',
                selected: _clave == key,
                accentColor: const Color(0xFF8B2433),
                onTap: () => _updateDraft(() => _clave = key),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _selected.length == 5
                    ? () {
                        Navigator.pop(
                          context,
                          GordoCombination(
                            numbers: _selected.toList(),
                            clave: _clave,
                            strategy: 'Manual con estadísticas',
                          ).withStats(
                            strategy: 'Manual con estadísticas',
                            statistics: widget.statistics,
                          ),
                        );
                      }
                    : null,
                child: const Text('Usar esta combinación'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerCell extends StatelessWidget {
  const _PickerCell({
    super.key,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
    this.countLabel,
  });

  final String label;
  final String? countLabel;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? Theme.of(context).colorScheme.onPrimaryContainer
        : Colors.black87;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primaryContainer
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : accentColor.withAlpha(90),
            width: selected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: foreground,
                ),
              ),
              if (countLabel != null) ...[
                const SizedBox(height: 1),
                Text(
                  countLabel!,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: selected ? foreground : accentColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberBall extends StatelessWidget {
  const _NumberBall({
    required this.number,
    this.isClave = false,
    this.compact = false,
  });

  final int number;
  final bool isClave;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 40.0 : 52.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isClave ? const Color(0xFFD8B355) : Colors.white,
        border: Border.all(
          color: isClave ? const Color(0xFFAA7D1E) : const Color(0xFFD6C7A4),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        number.toString().padLeft(2, '0'),
        style: TextStyle(
          color: const Color(0xFF61212B),
          fontWeight: FontWeight.w800,
          fontSize: compact ? 14 : 18,
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    this.detail,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: const Color(0xFF8B2433)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Text(detail!, textAlign: TextAlign.center),
            ],
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/accountant_tool_dialog_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Modal Quick Accounting Calculator with a running paper-tape log and full
/// keyboard input support.
class TapeCalculatorDialog extends StatefulWidget {
  const TapeCalculatorDialog({super.key});

  @override
  State<TapeCalculatorDialog> createState() => _TapeCalculatorDialogState();
}

class _TapeCalculatorDialogState extends State<TapeCalculatorDialog> {
  final TapeCalculatorEngine _engine = TapeCalculatorEngine();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final char = event.character;

    if (char != null && RegExp(r'^[0-9.]$').hasMatch(char)) {
      setState(() => _engine.inputDigit(char));
      return KeyEventResult.handled;
    }
    if (char == '+') {
      setState(() => _engine.setOperator('+'));
      return KeyEventResult.handled;
    }
    if (char == '-') {
      setState(() => _engine.setOperator('-'));
      return KeyEventResult.handled;
    }
    if (char == '*' || char == 'x' || char == 'X') {
      setState(() => _engine.setOperator('×'));
      return KeyEventResult.handled;
    }
    if (char == '/') {
      setState(() => _engine.setOperator('÷'));
      return KeyEventResult.handled;
    }
    if (char == '%') {
      setState(() => _engine.applyPercent());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        char == '=') {
      setState(() => _engine.equals());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace) {
      setState(() => _engine.backspace());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.delete) {
      setState(() => _engine.clearAll());
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _reset() {
    setState(() {
      _engine.clearAll();
      _engine.clearTape();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: AccountantToolDialogShell(
        dialogKey: const ValueKey('tool_dialog_tape_calculator'),
        icon: Icons.calculate_outlined,
        title: l10n.toolTapeCalculator,
        subtitle: l10n.toolTapeSubtitle,
        maxWidth: 680,
        maxHeight: 620,
        onReset: _reset,
        onCopyResult: () {
          final tapeText = _engine.tape.isEmpty
              ? _engine.display
              : _engine.tape.reversed
                    .map((e) => '${e.expression} = ${e.result}')
                    .join('\n');
          copyToolResult(context, tapeText);
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 520;
            final keypad = _buildKeypad(tokens, colorScheme);
            final tapePanel = _buildTapePanel(l10n, tokens);

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: keypad),
                  const SizedBox(width: BkSpace.lg),
                  Expanded(flex: 4, child: tapePanel),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                keypad,
                const SizedBox(height: BkSpace.lg),
                tapePanel,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildKeypad(Map<String, Color> tokens, ColorScheme colorScheme) {
    final pendingHint = _engine.pendingOperator != null
        ? '${_engine.accumulator ?? ''} ${_engine.pendingOperator}'
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Display screen
        Container(
          padding: const EdgeInsets.all(BkSpace.md),
          decoration: BoxDecoration(
            color: tokens['surfaceAlt']!,
            borderRadius: BorderRadius.circular(BkRadius.md),
            border: Border.all(
              color: tokens['border']!,
              width: BkBorderWidth.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                height: 18,
                child: Text(
                  pendingHint,
                  style: TextStyle(
                    fontSize: BkFontSize.caption,
                    color: tokens['muted']!,
                  ),
                ),
              ),
              SelectableText(
                _engine.display,
                key: const ValueKey('tape_calc_display'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: tokens['text']!,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
        const SizedBox(height: BkSpace.md),
        _buttonRow(
          [
            _CalcButtonSpec(
              label: 'C',
              isSecondary: true,
              onTap: () => setState(() => _engine.clearAll()),
            ),
            _CalcButtonSpec(
              label: 'CE',
              isSecondary: true,
              onTap: () => setState(() => _engine.clearEntry()),
            ),
            _CalcButtonSpec(
              label: '%',
              isSecondary: true,
              onTap: () => setState(() => _engine.applyPercent()),
            ),
            _CalcButtonSpec(
              label: '÷',
              isOperator: true,
              onTap: () => setState(() => _engine.setOperator('÷')),
            ),
          ],
          tokens,
          colorScheme,
        ),
        const SizedBox(height: BkSpace.xs),
        _buttonRow(
          [
            _CalcButtonSpec(
              label: '7',
              onTap: () => setState(() => _engine.inputDigit('7')),
            ),
            _CalcButtonSpec(
              label: '8',
              onTap: () => setState(() => _engine.inputDigit('8')),
            ),
            _CalcButtonSpec(
              label: '9',
              onTap: () => setState(() => _engine.inputDigit('9')),
            ),
            _CalcButtonSpec(
              label: '×',
              isOperator: true,
              onTap: () => setState(() => _engine.setOperator('×')),
            ),
          ],
          tokens,
          colorScheme,
        ),
        const SizedBox(height: BkSpace.xs),
        _buttonRow(
          [
            _CalcButtonSpec(
              label: '4',
              onTap: () => setState(() => _engine.inputDigit('4')),
            ),
            _CalcButtonSpec(
              label: '5',
              onTap: () => setState(() => _engine.inputDigit('5')),
            ),
            _CalcButtonSpec(
              label: '6',
              onTap: () => setState(() => _engine.inputDigit('6')),
            ),
            _CalcButtonSpec(
              label: '-',
              isOperator: true,
              onTap: () => setState(() => _engine.setOperator('-')),
            ),
          ],
          tokens,
          colorScheme,
        ),
        const SizedBox(height: BkSpace.xs),
        _buttonRow(
          [
            _CalcButtonSpec(
              label: '1',
              onTap: () => setState(() => _engine.inputDigit('1')),
            ),
            _CalcButtonSpec(
              label: '2',
              onTap: () => setState(() => _engine.inputDigit('2')),
            ),
            _CalcButtonSpec(
              label: '3',
              onTap: () => setState(() => _engine.inputDigit('3')),
            ),
            _CalcButtonSpec(
              label: '+',
              isOperator: true,
              onTap: () => setState(() => _engine.setOperator('+')),
            ),
          ],
          tokens,
          colorScheme,
        ),
        const SizedBox(height: BkSpace.xs),
        _buttonRow(
          [
            _CalcButtonSpec(
              label: '±',
              isSecondary: true,
              onTap: () => setState(() => _engine.toggleSign()),
            ),
            _CalcButtonSpec(
              label: '0',
              onTap: () => setState(() => _engine.inputDigit('0')),
            ),
            _CalcButtonSpec(
              label: '.',
              onTap: () => setState(() => _engine.inputDigit('.')),
            ),
            _CalcButtonSpec(
              label: '=',
              isPrimary: true,
              onTap: () => setState(() => _engine.equals()),
            ),
          ],
          tokens,
          colorScheme,
        ),
      ],
    );
  }

  Widget _buttonRow(
    List<_CalcButtonSpec> specs,
    Map<String, Color> tokens,
    ColorScheme colorScheme,
  ) {
    return Row(
      children: [
        for (var i = 0; i < specs.length; i++) ...[
          if (i > 0) const SizedBox(width: BkSpace.xs),
          Expanded(
            child: SizedBox(
              height: 44,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: specs[i].isPrimary
                      ? colorScheme.primary
                      : specs[i].isOperator
                      ? colorScheme.primary.withValues(alpha: 0.14)
                      : specs[i].isSecondary
                      ? tokens['surfaceAlt']!
                      : tokens['surface']!,
                  foregroundColor: specs[i].isPrimary
                      ? colorScheme.onPrimary
                      : specs[i].isOperator
                      ? colorScheme.primary
                      : tokens['text']!,
                  side: specs[i].isPrimary
                      ? BorderSide.none
                      : BorderSide(
                          color: tokens['border']!,
                          width: BkBorderWidth.hairline,
                        ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BkRadius.md),
                  ),
                ),
                onPressed: specs[i].onTap,
                child: Text(
                  specs[i].label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTapePanel(AppLocalizations l10n, Map<String, Color> tokens) {
    return Container(
      height: 316,
      padding: const EdgeInsets.all(BkSpace.md),
      decoration: BoxDecoration(
        color: tokens['surfaceAlt']!,
        borderRadius: BorderRadius.circular(BkRadius.md),
        border: Border.all(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.toolTapeHistoryTitle,
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    fontWeight: FontWeight.w700,
                    color: tokens['text']!,
                  ),
                ),
              ),
              if (_engine.tape.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _engine.clearTape()),
                  child: Text(l10n.toolTapeClearHistory),
                ),
            ],
          ),
          Divider(height: 1, color: tokens['border']!),
          const SizedBox(height: BkSpace.xs),
          Expanded(
            child: _engine.tape.isEmpty
                ? Center(
                    child: Text(
                      l10n.toolTapeEmpty,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: BkFontSize.caption,
                        color: tokens['muted']!,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _engine.tape.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 8, color: tokens['border']!),
                    itemBuilder: (context, index) {
                      final entry = _engine.tape[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            entry.expression,
                            style: TextStyle(
                              fontSize: BkFontSize.caption,
                              color: tokens['muted']!,
                            ),
                          ),
                          Text(
                            '= ${entry.result}',
                            style: TextStyle(
                              fontSize: BkFontSize.body,
                              fontWeight: FontWeight.w700,
                              color: tokens['text']!,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CalcButtonSpec {
  final String label;
  final bool isPrimary;
  final bool isOperator;
  final bool isSecondary;
  final VoidCallback onTap;

  const _CalcButtonSpec({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
    this.isOperator = false,
    this.isSecondary = false,
  });
}

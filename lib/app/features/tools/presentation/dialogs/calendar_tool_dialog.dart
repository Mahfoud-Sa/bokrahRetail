import 'dart:convert';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_calendar_table.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CalendarToolDialog extends StatefulWidget {
  const CalendarToolDialog({super.key});

  @override
  State<CalendarToolDialog> createState() => _CalendarToolDialogState();
}

class _CalendarToolDialogState extends State<CalendarToolDialog> {
  static const _storageKey = 'home_calendar_notes_v1';

  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  Map<String, List<String>> _notes = {};
  bool _isLoading = true;
  bool _isSaving = false;

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final json = preferences.getString(_storageKey);
      if (json != null) {
        final decoded = jsonDecode(json) as Map<String, dynamic>;
        _notes = decoded.map(
          (date, values) => MapEntry(
            date,
            (values as List<dynamic>).map((value) => value.toString()).toList(),
          ),
        );
      }
    } catch (_) {
      // Keep the calendar usable if saved notes are unavailable or malformed.
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveNotes(Map<String, List<String>> updatedNotes) async {
    setState(() => _isSaving = true);
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _storageKey,
        jsonEncode(updatedNotes),
      );
      if (!mounted) return;
      if (!saved) throw StateError('Could not persist calendar notes.');
      setState(() {
        _notes = updatedNotes;
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.calendarNoteSaveError),
        ),
      );
    }
  }

  Future<void> _addNote() async {
    final note = _noteController.text.trim();
    if (note.isEmpty || _isSaving) return;
    final key = _dateKey(_selectedDate);
    final updatedNotes = Map<String, List<String>>.from(_notes);
    updatedNotes[key] = [...?updatedNotes[key], note];
    await _saveNotes(updatedNotes);
    if (mounted && _notes[key]?.contains(note) == true) {
      _noteController.clear();
    }
  }

  Future<void> _deleteNote(int index) async {
    final key = _dateKey(_selectedDate);
    final currentNotes = _notes[key];
    if (currentNotes == null || index >= currentNotes.length) return;
    final updatedForDate = [...currentNotes]..removeAt(index);
    final updatedNotes = Map<String, List<String>>.from(_notes);
    if (updatedForDate.isEmpty) {
      updatedNotes.remove(key);
    } else {
      updatedNotes[key] = updatedForDate;
    }
    await _saveNotes(updatedNotes);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final selectedNotes = _notes[_dateKey(_selectedDate)] ?? const <String>[];

    return Dialog(
      key: const ValueKey('tool_dialog_calendar'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 760),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.toolCalendar,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('calendar_close_button'),
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              HomeCalendarTable(
                selectedDate: _selectedDate,
                onDateSelected: (date) => setState(() => _selectedDate = date),
                markedDateKeys: _notes.keys.toSet(),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.calendarNotesForDate(
                  DateFormat.yMMMMd(locale).format(_selectedDate),
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('calendar_note_field'),
                      controller: _noteController,
                      enabled: !_isSaving && !_isLoading,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: l10n.calendarNoteHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _isSaving || _isLoading ? null : _addNote,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.calendarAddNote),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (selectedNotes.isEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
                  child: Text(l10n.calendarNoNotes),
                )
              else
                for (var index = 0; index < selectedNotes.length; index++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.sticky_note_2_outlined),
                    title: Text(selectedNotes[index]),
                    trailing: IconButton(
                      tooltip: l10n.calendarDeleteNote,
                      onPressed: _isSaving ? null : () => _deleteNote(index),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

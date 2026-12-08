// lib/presentation/screens/chatbot/widgets/ai_knowledge_sheet.dart
//
// Bottom sheet khusus SUPER_ADMIN untuk mengelola Basis Pengetahuan AI
// (`/api/v1/ai/documents`) dan Persona AI (`/api/v1/ai/config`).

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../../data/data_providers.dart';

class AiKnowledgeSheet extends StatefulWidget {
  const AiKnowledgeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SojuColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const AiKnowledgeSheet(),
    );
  }

  @override
  State<AiKnowledgeSheet> createState() => _AiKnowledgeSheetState();
}

class _AiKnowledgeSheetState extends State<AiKnowledgeSheet> {
  int _tab = 0; // 0: Dokumen, 1: Persona
  bool _loading = true;
  bool _saving = false;
  List<Map<String, Object?>> _docs = const <Map<String, Object?>>[];

  final TextEditingController _docTitleCtrl = TextEditingController();
  final TextEditingController _docContentCtrl = TextEditingController();
  String _docType = 'SOP';

  String _personaTone = 'ramah_profesional';
  final TextEditingController _personaInstructionsCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _docTitleCtrl.dispose();
    _docContentCtrl.dispose();
    _personaInstructionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final List<Map<String, Object?>> docs = await DataProviders.fetchAiDocuments();
      final Map<String, Object?> cfg = await DataProviders.fetchAiPersonaConfig();
      if (!mounted) return;
      setState(() {
        _docs = docs;
        final String tone = cfg['tone']?.toString() ?? 'ramah_profesional';
        _personaTone = tone.isNotEmpty ? tone : 'ramah_profesional';
        _personaInstructionsCtrl.text =
            cfg['customInstructions']?.toString() ?? '';
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: error ? SojuColors.expense : SojuColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _addDoc() async {
    final String title = _docTitleCtrl.text.trim();
    final String content = _docContentCtrl.text.trim();
    if (title.isEmpty || content.isEmpty) {
      _snack('Judul dan isi dokumen wajib diisi.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await DataProviders.createAiDocument(
        title: title,
        content: content,
        sourceType: _docType,
      );
      _docTitleCtrl.clear();
      _docContentCtrl.clear();
      await _loadAll();
      _snack('Dokumen pengetahuan AI ditambahkan dan diindeks.');
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteDoc(int id) async {
    try {
      await DataProviders.deleteAiDocument(id);
      await _loadAll();
      _snack('Dokumen dihapus.');
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _savePersona() async {
    setState(() => _saving = true);
    try {
      await DataProviders.saveAiPersonaConfig(
        tone: _personaTone,
        customInstructions: _personaInstructionsCtrl.text.trim(),
      );
      _snack('Persona Asisten AI berhasil disimpan.');
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Kelola Pengetahuan & Persona AI',
                    style: TextStyle(
                      fontFamily: AppTypography.family,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: SojuColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(CupertinoIcons.xmark, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: ChoiceChip(
                    label: Text('Dokumen (${_docs.length})'),
                    selected: _tab == 0,
                    onSelected: (_) => setState(() => _tab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Persona AI'),
                    selected: _tab == 1,
                    onSelected: (_) => setState(() => _tab = 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: SojuColors.primary),
                ),
              )
            else if (_tab == 0)
              Expanded(
                child: ListView(
                  children: <Widget>[
                    TextField(
                      controller: _docTitleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Judul SOP / FAQ / Catatan',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _docType,
                      decoration: const InputDecoration(
                        labelText: 'Kategori Dokumen',
                        border: OutlineInputBorder(),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'SOP', child: Text('SOP')),
                        DropdownMenuItem(value: 'FAQ', child: Text('FAQ')),
                        DropdownMenuItem(value: 'MANUAL', child: Text('Manual')),
                      ],
                      onChanged: (String? v) {
                        if (v != null) setState(() => _docType = v);
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _docContentCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Isi Panduan (tanpa data pribadi)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _saving ? null : _addDoc,
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.primary,
                      ),
                      icon: const Icon(CupertinoIcons.add, size: 16),
                      label: Text(_saving ? 'Menyimpan…' : 'Tambah Dokumen AI'),
                    ),
                    const SizedBox(height: 14),
                    for (final Map<String, Object?> doc in _docs)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SojuColors.field,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    doc['title']?.toString() ?? 'Dokumen',
                                    style: const TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    doc['sourceType']?.toString() ?? 'MANUAL',
                                    style: const TextStyle(
                                      fontFamily: AppTypography.family,
                                      fontSize: 11.5,
                                      color: SojuColors.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (doc['sourceType']?.toString() != 'PRODUK' &&
                                doc['sourceType']?.toString() != 'CMS')
                              IconButton(
                                onPressed: () {
                                  final int? id = int.tryParse('${doc['id']}');
                                  if (id != null) _deleteDoc(id);
                                },
                                icon: const Icon(
                                  CupertinoIcons.trash,
                                  size: 18,
                                  color: SojuColors.expense,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              )
            else
              Expanded(
                child: ListView(
                  children: <Widget>[
                    DropdownButtonFormField<String>(
                      value: const <String>[
                        'ramah_profesional',
                        'singkat_tegas',
                        'santai_akrab',
                      ].contains(_personaTone)
                          ? _personaTone
                          : 'ramah_profesional',
                      decoration: const InputDecoration(
                        labelText: 'Gaya Bahasa Asisten AI',
                        border: OutlineInputBorder(),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(
                          value: 'ramah_profesional',
                          child: Text('Ramah & Profesional'),
                        ),
                        DropdownMenuItem(
                          value: 'singkat_tegas',
                          child: Text('Singkat & Langsung Inti'),
                        ),
                        DropdownMenuItem(
                          value: 'santai_akrab',
                          child: Text('Santai & Akrab'),
                        ),
                      ],
                      onChanged: (String? v) {
                        if (v != null) setState(() => _personaTone = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _personaInstructionsCtrl,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Instruksi Khusus untuk Asisten AI SOJU',
                        hintText:
                            'Contoh: Selalu jawab dengan bahasa sederhana untuk pemilik usaha frozen food.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _saving ? null : _savePersona,
                      style: FilledButton.styleFrom(
                        backgroundColor: SojuColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(_saving ? 'Menyimpan…' : 'Simpan Persona AI'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

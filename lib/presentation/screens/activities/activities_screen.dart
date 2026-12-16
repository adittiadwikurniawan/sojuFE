// lib/presentation/screens/activities/activities_screen.dart
//
// Halaman "Lihat Semua" untuk aktivitas. Untuk saat ini halaman ini hanya
// menampilkan daftar baca-saja; detail aktivitas belum menjadi bagian alur.
// Widget tidak memanggil HTTP dan hanya menerima data tampilan.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/themes/app_typography.dart';
import '../../../core/themes/soju_colors.dart';
import '../../models/activity_view_data.dart';
import '../../widgets/activity_tile.dart';
import 'widgets/activities_top_bar.dart';

/// Daftar lengkap aktivitas yang dibuka dari tautan "Lihat Semua".
class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({
    super.key,
    this.activities = ActivityViewData.sample,
    this.loader,
    this.onBack,
    this.onActivityTap,
  });

  final List<ActivityData> activities;
  final Future<List<ActivityData>> Function()? loader;
  final VoidCallback? onBack;

  /// Aksi opsional saat satu baris dibuka. Bila `null`, tombol Detail
  /// disembunyikan karena halaman ini hanya menyediakan mode lihat.
  final ValueChanged<ActivityData>? onActivityTap;

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

enum _ActivityFilter { all, create, update, delete }

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  List<ActivityData>? _loadedActivities;
  bool _loading = false;
  String? _errorMessage;
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  void initState() {
    super.initState();
    if (widget.loader != null) {
      _load();
    }
  }

  Future<void> _load() async {
    final Future<List<ActivityData>> Function()? loader = widget.loader;
    if (loader == null) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final List<ActivityData> result = await loader();
      if (!mounted) return;
      setState(() {
        _loadedActivities = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat riwayat aktivitas. Tarik ke bawah untuk coba lagi.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<ActivityData> allActivities =
        widget.loader != null
            ? (_loadedActivities ?? const <ActivityData>[])
            : widget.activities;
    final List<ActivityData> effectiveList = switch (_filter) {
      _ActivityFilter.all => allActivities,
      _ActivityFilter.create => allActivities
          .where((ActivityData e) => e.badge.toLowerCase().contains('tambah'))
          .toList(growable: false),
      _ActivityFilter.update => allActivities
          .where((ActivityData e) => e.badge.toLowerCase().contains('ubah'))
          .toList(growable: false),
      _ActivityFilter.delete => allActivities
          .where((ActivityData e) => e.badge.toLowerCase().contains('hapus'))
          .toList(growable: false),
    };

    return Scaffold(
      backgroundColor: SojuColors.homeBackground,
      body: SafeArea(
        bottom: true,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = math.min(constraints.maxWidth, 480);
            final double scale = width / 430;
            final double topInset = MediaQuery.paddingOf(context).top;
            final double bottomInset = MediaQuery.paddingOf(context).bottom;

            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                child: Column(
                  children: <Widget>[
                    ActivitiesTopBar(
                      scale: scale,
                      topInset: topInset,
                      onBack: widget.onBack,
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        color: SojuColors.primary,
                        onRefresh: widget.loader != null
                            ? _load
                            : () async {},
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            16 * scale,
                            20 * scale,
                            16 * scale,
                            24 * scale + bottomInset,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              _ListHeader(
                                scale: scale,
                                count: effectiveList.length,
                              ),
                              SizedBox(height: 10 * scale),
                              _FilterChipsBar(
                                scale: scale,
                                selected: _filter,
                                totalCount: allActivities.length,
                                createCount: allActivities
                                    .where((ActivityData e) =>
                                        e.badge.toLowerCase().contains('tambah'))
                                    .length,
                                updateCount: allActivities
                                    .where((ActivityData e) =>
                                        e.badge.toLowerCase().contains('ubah'))
                                    .length,
                                deleteCount: allActivities
                                    .where((ActivityData e) =>
                                        e.badge.toLowerCase().contains('hapus'))
                                    .length,
                                onChanged: (_ActivityFilter next) {
                                  setState(() => _filter = next);
                                },
                              ),
                              SizedBox(height: 12 * scale),
                              if (_loading && _loadedActivities == null)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 48),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: SojuColors.primary,
                                    ),
                                  ),
                                )
                              else if (_errorMessage != null &&
                                  effectiveList.isEmpty)
                                Container(
                                  padding: EdgeInsets.all(20 * scale),
                                  decoration: BoxDecoration(
                                    color: SojuColors.surface,
                                    borderRadius:
                                        BorderRadius.circular(18 * scale),
                                  ),
                                  child: Column(
                                    children: <Widget>[
                                      Text(
                                        _errorMessage!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: AppTypography.family,
                                          fontSize: 13 * scale,
                                          color: SojuColors.inkMuted,
                                        ),
                                      ),
                                      SizedBox(height: 12 * scale),
                                      FilledButton(
                                        onPressed: _load,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: SojuColors.primary,
                                        ),
                                        child: const Text('Coba Lagi'),
                                      ),
                                    ],
                                  ),
                                )
                              else if (effectiveList.isEmpty)
                                _EmptyState(scale: scale)
                              else
                                _ActivityList(
                                  scale: scale,
                                  activities: effectiveList,
                                  onActivityTap: widget.onActivityTap,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.scale, required this.count});

  final double scale;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Semua Aktivitas',
            style: TextStyle(
              fontFamily: AppTypography.wordmarkFamily,
              fontSize: 18 * scale,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 10 * scale,
            vertical: 4 * scale,
          ),
          decoration: BoxDecoration(
            color: SojuColors.infoSoft,
            borderRadius: BorderRadius.circular(20 * scale),
          ),
          child: Text(
            '$count aktivitas',
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 11 * scale,
              fontWeight: FontWeight.w600,
              color: SojuColors.badgeBlue,
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChipsBar extends StatelessWidget {
  const _FilterChipsBar({
    required this.scale,
    required this.selected,
    required this.totalCount,
    required this.createCount,
    required this.updateCount,
    required this.deleteCount,
    required this.onChanged,
  });

  final double scale;
  final _ActivityFilter selected;
  final int totalCount;
  final int createCount;
  final int updateCount;
  final int deleteCount;
  final ValueChanged<_ActivityFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          _chip('Semua ($totalCount)', _ActivityFilter.all),
          SizedBox(width: 8 * scale),
          _chip('Tambah ($createCount)', _ActivityFilter.create),
          SizedBox(width: 8 * scale),
          _chip('Ubah ($updateCount)', _ActivityFilter.update),
          SizedBox(width: 8 * scale),
          _chip('Hapus ($deleteCount)', _ActivityFilter.delete),
        ],
      ),
    );
  }

  Widget _chip(String label, _ActivityFilter value) {
    final bool isSelected = selected == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 12 * scale,
          vertical: 7 * scale,
        ),
        decoration: BoxDecoration(
          color: isSelected ? SojuColors.brandNavy : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? SojuColors.brandNavy : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.family,
            fontSize: 12 * scale,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : SojuColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({
    required this.scale,
    required this.activities,
    required this.onActivityTap,
  });

  final double scale;
  final List<ActivityData> activities;
  final ValueChanged<ActivityData>? onActivityTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('activities_list'),
      children: <Widget>[
        for (int i = 0; i < activities.length; i++) ...<Widget>[
          if (i > 0) SizedBox(height: 10 * scale),
          ActivityTile(
            scale: scale,
            data: activities[i],
            showDetailAction: onActivityTap != null,
            onDetail: () => onActivityTap != null
                ? onActivityTap!(activities[i])
                : showActivityDetailSheet(context, activities[i]),
          ),
        ],
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 18 * scale,
        vertical: 32 * scale,
      ),
      decoration: BoxDecoration(
        color: SojuColors.surface,
        borderRadius: BorderRadius.circular(18 * scale),
      ),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.history_rounded,
            size: 34 * scale,
            color: SojuColors.analyticsMuted,
          ),
          SizedBox(height: 8 * scale),
          Text(
            'Belum ada aktivitas',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.family,
              fontSize: 13 * scale,
              fontWeight: FontWeight.w600,
              color: SojuColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

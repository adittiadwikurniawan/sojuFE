// lib/presentation/screens/profile/profile_account_screen.dart
//
// Layar Akun Saya (frame Figma `546:5592`).
//
// Profil memakai endpoint backend yang tersedia; foto hanya dapat diubah
// apabila backend menyediakan endpoint penyimpanan.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/themes/soju_colors.dart';
import '../../../domain/entities/profile_entity.dart';
import '../../providers/profile/profile_controller.dart';
import '../../widgets/profile/profile_avatar.dart';
import '../../widgets/profile/profile_buttons.dart';
import '../../widgets/profile/profile_field_card.dart';
import '../../widgets/profile/profile_message_banner.dart';
import '../../widgets/profile/profile_top_bar.dart';

/// Layar edit data akun admin/super admin.
class ProfileAccountScreen extends StatefulWidget {
  const ProfileAccountScreen({
    super.key,
    required this.controllerFactory,
    this.onBack,
    this.onSaved,
  });

  final ProfileController Function() controllerFactory;
  final VoidCallback? onBack;
  final ValueChanged<ProfileEntity>? onSaved;

  @override
  State<ProfileAccountScreen> createState() => _ProfileAccountScreenState();
}

class _ProfileAccountScreenState extends State<ProfileAccountScreen> {
  late final ProfileController _controller;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;

  bool _fieldsSynced = false;
  String? _syncedProfileId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _controller = widget.controllerFactory();
    _controller.addListener(_onControllerChanged);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) {
      return;
    }
    final ProfileEntity? profile = _controller.state.profile;
    if (profile != null && (!_fieldsSynced || _syncedProfileId != profile.id)) {
      _nameController.text = profile.name;
      _emailController.text = profile.email;
      _fieldsSynced = true;
      _syncedProfileId = profile.id;
    }
    setState(() {});
  }

  Future<void> _save() async {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final ProfileUpdateDraft draft = ProfileUpdateDraft(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: '',
    );
    final bool saved = await _controller.save(draft);
    if (!mounted) {
      return;
    }
    if (saved) {
      final ProfileEntity? profile = _controller.state.profile;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
      if (profile != null) {
        widget.onSaved?.call(profile);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _controller.state.errorMessage ?? 'Profil gagal disimpan.',
          ),
        ),
      );
    }
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama wajib diisi.';
    }
    if (value.trim().length < 2) {
      return 'Nama minimal 2 karakter.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final String email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email wajib diisi.';
    }
    final RegExp pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('profile_account_screen'),
      backgroundColor: SojuColors.profileBackground,
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = math.min(constraints.maxWidth, 480);
          final double scale = width / 430;
          final double topInset = MediaQuery.paddingOf(context).top;
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (BuildContext context, Widget? child) {
                  return _body(
                    context,
                    scale: scale,
                    topInset: topInset,
                    state: _controller.state,
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _body(
    BuildContext context, {
    required double scale,
    required double topInset,
    required ProfileState state,
  }) {
    final ProfileEntity? profile = state.profile;
    final String name = profile?.name ?? _nameController.text;
    final String initials = profile?.initials ?? _initialsOf(name);

    return Column(
      children: <Widget>[
        ProfileTopBar(
          scale: scale,
          topInset: topInset,
          title: 'Akun Saya',
          onBack: widget.onBack,
        ),
        if (state.isSaving || state.isUploadingPhoto)
          LinearProgressIndicator(
            minHeight: 2 * scale,
            color: SojuColors.primary,
            backgroundColor: SojuColors.profileDivider,
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              22 * scale,
              28 * scale,
              22 * scale,
              32 * scale + MediaQuery.paddingOf(context).bottom,
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                children: <Widget>[
                  ProfileAvatar(
                    key: const Key('profile_avatar_edit'),
                    size: 108 * scale,
                    scale: scale,
                    initials: initials,
                    showEditBadge: false,
                  ),
                  SizedBox(height: 24 * scale),
                  if (state.errorMessage != null) ...<Widget>[
                    ProfileMessageBanner(
                      scale: scale,
                      message: state.errorMessage!,
                    ),
                    SizedBox(height: 16 * scale),
                  ],
                  ProfileFieldCard(
                    scale: scale,
                    label: 'Nama',
                    fieldKey: const Key('profile_name_field'),
                    controller: _nameController,
                    hint: 'Masukkan nama',
                    textInputAction: TextInputAction.next,
                    validator: _validateName,
                  ),
                  SizedBox(height: 18 * scale),
                  ProfileFieldCard(
                    scale: scale,
                    label: 'Email',
                    fieldKey: const Key('profile_email_field'),
                    controller: _emailController,
                    hint: 'Masukkan email',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    validator: _validateEmail,
                  ),
                  SizedBox(height: 30 * scale),
                  ProfilePrimaryButton(
                    key: const Key('profile_save_button'),
                    scale: scale,
                    label: 'Simpan',
                    isLoading: state.isSaving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _initialsOf(String name) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}

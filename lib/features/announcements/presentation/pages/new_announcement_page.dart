import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_filter_chips.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/announcement.dart';
import '../blocs/announcement_form_bloc.dart';
import '../blocs/announcement_form_event.dart';
import '../blocs/announcement_form_state.dart';

/// ANN-1, ANN-2: post to one place, or to all places (general admin only).
/// Also edits [existing]. Reached from News with [placeId] null for the
/// scope selector, or from a place with [placeId] set.
class NewAnnouncementPage extends StatelessWidget {
  const NewAnnouncementPage({super.key, this.placeId, this.existing});
  final String? placeId;
  final Announcement? existing;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (ctx) {
      final auth = ctx.read<AuthBloc>().state;
      final canPostAll =
          auth is Authenticated &&
          sl<Permissions>().canPostAnnouncement(auth.user, null);
      return sl<AnnouncementFormBloc>()..add(
        AnnouncementFormStarted(
          placeId: placeId,
          existing: existing,
          canPostAll: canPostAll,
        ),
      );
    },
    child: _Form(placeId: placeId, existing: existing),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.placeId, required this.existing});
  final String? placeId;
  final Announcement? existing;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _body = TextEditingController(text: widget.existing?.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _send(BuildContext context) {
    if (!ensureOnline(context)) return;
    context.read<AnnouncementFormBloc>().add(
      AnnouncementSubmitted(title: _title.text, body: _body.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final canPostAll =
        auth is Authenticated &&
        sl<Permissions>().canPostAnnouncement(auth.user, null);

    return BlocConsumer<AnnouncementFormBloc, AnnouncementFormState>(
      listener: (context, s) {
        if (s.done) context.pop();
      },
      builder: (context, s) {
        if (s.loading) {
          return const AppPage(
            title: 'New announcement',
            children: [SkeletonList()],
          );
        }
        return AppPage(
          title: s.editing ? 'Edit announcement' : 'New announcement',
          bottom: OnlineBuilder(
            builder: (_, online) => FilledButton(
              onPressed: s.busy || !online ? null : () => _send(context),
              child: Text(s.editing ? 'Save' : 'Post'),
            ),
          ),
          children: [
            const OfflineBanner(),
            if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
            _Destination(
              state: s,
              placeId: widget.placeId,
              canPostAll: canPostAll,
            ),
            AppTextField(label: 'Title', controller: _title),
            AppTextField(
              label: 'Message',
              controller: _body,
              minLines: 5,
              maxLines: 10,
            ),
          ],
        );
      },
    );
  }
}

/// Editing keeps its original target. Place-scoped compose keeps the two-way
/// segmented control. News compose gets a scope selector (ANN-1, ANN-2).
class _Destination extends StatelessWidget {
  const _Destination({
    required this.state,
    required this.placeId,
    required this.canPostAll,
  });

  final AnnouncementFormState state;
  final String? placeId;
  final bool canPostAll;

  @override
  Widget build(BuildContext context) {
    final s = state;
    if (s.editing) {
      return Text(
        s.existing!.placeId == null
            ? 'Sent to all places'
            : 'Sent to ${s.placeName ?? 'this place'}',
        style: context.text.bodyMedium?.copyWith(color: context.colors.muted),
      );
    }
    if (placeId != null) {
      if (!canPostAll) {
        return Text(
          'Sending to ${s.placeName ?? 'this place'}',
          style: context.text.bodyMedium?.copyWith(color: context.colors.muted),
        );
      }
      return AppFilterChips<bool>(
        expand: true,
        selected: s.allPlaces,
        options: [
          AppFilterOption(value: false, label: s.placeName ?? 'This place'),
          const AppFilterOption(value: true, label: 'All places'),
        ],
        onSelected: (v) => context.read<AnnouncementFormBloc>().add(
          AnnouncementTargetChanged(v),
        ),
      );
    }

    final choices = <DropdownMenuItem<String>>[
      if (canPostAll)
        const DropdownMenuItem(value: '', child: Text('All places')),
      for (final p in s.places)
        DropdownMenuItem(value: p.id, child: Text(p.displayName)),
    ];
    if (choices.isEmpty) {
      return Text(
        'You do not manage a place yet.',
        style: context.text.bodyMedium?.copyWith(color: context.colors.muted),
      );
    }
    final selected = s.allPlaces ? '' : s.placeId;
    final hasSelected =
        selected != null && choices.any((c) => c.value == selected);
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Send to'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: hasSelected ? selected : null,
          items: choices,
          onChanged: (v) {
            if (v == null) return;
            context.read<AnnouncementFormBloc>().add(
              AnnouncementDestinationChanged(v.isEmpty ? null : v),
            );
          },
        ),
      ),
    );
  }
}

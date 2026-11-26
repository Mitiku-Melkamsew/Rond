import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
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

/// ANN-1, ANN-2: post to one place, or to all places (general admin only). Also edits [existing].
class NewAnnouncementPage extends StatelessWidget {
  const NewAnnouncementPage({super.key, this.placeId, this.existing});
  final String? placeId;
  final Announcement? existing;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        sl<AnnouncementFormBloc>()
          ..add(AnnouncementFormStarted(placeId: placeId, existing: existing)),
    child: _Form(existing: existing),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.existing});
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
    final canTargetAll =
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
            if (!s.editing && s.placeId != null && canTargetAll)
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(s.placeName ?? 'This place'),
                  ),
                  const ButtonSegment(value: true, label: Text('All places')),
                ],
                selected: {s.allPlaces},
                onSelectionChanged: (v) => context
                    .read<AnnouncementFormBloc>()
                    .add(AnnouncementTargetChanged(v.first)),
              )
            else
              Text(
                s.editing
                    ? (s.existing!.placeId == null
                          ? 'Sent to all places'
                          : 'Sent to ${s.placeName ?? 'this place'}')
                    : (s.placeId == null
                          ? 'Sending to all places'
                          : 'Sending to ${s.placeName ?? 'this place'}'),
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.muted,
                ),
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

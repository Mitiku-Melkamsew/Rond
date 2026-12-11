import 'package:get_it/get_it.dart';

import '../../features/announcements/data/datasources/announcements_local_datasource.dart';
import '../../features/announcements/data/datasources/announcements_remote_datasource.dart';
import '../../features/announcements/data/repositories/announcements_repository_impl.dart';
import '../../features/announcements/domain/repositories/announcements_repository.dart';
import '../../features/announcements/domain/usecases/delete_announcement.dart';
import '../../features/announcements/domain/usecases/post_announcement.dart';
import '../../features/announcements/domain/usecases/update_announcement.dart';
import '../../features/announcements/domain/usecases/watch_announcement_feed.dart';
import '../../features/announcements/domain/usecases/watch_announcements.dart';
import '../../features/announcements/domain/usecases/watch_postable_places.dart';
import '../../features/announcements/presentation/blocs/announcement_form_bloc.dart';
import '../../features/announcements/presentation/blocs/news_bloc.dart';

void registerAnnouncementsDependencies(GetIt sl) {
  sl
    ..registerLazySingleton<AnnouncementsLocalDataSource>(
      () => DriftAnnouncementsLocalDataSource(sl()),
    )
    ..registerLazySingleton<AnnouncementsRemoteDataSource>(
      () => SupabaseAnnouncementsRemoteDataSource(sl()),
    )
    ..registerLazySingleton<AnnouncementsRepository>(
      () => AnnouncementsRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<WatchAnnouncements>(() => WatchAnnouncements(sl()))
    ..registerLazySingleton<WatchAnnouncementFeed>(
      () => WatchAnnouncementFeed(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchPostablePlaces>(
      () => WatchPostablePlaces(sl(), sl(), sl()),
    )
    ..registerLazySingleton<PostAnnouncement>(
      () => PostAnnouncement(sl(), sl(), sl()),
    )
    ..registerLazySingleton<UpdateAnnouncement>(
      () => UpdateAnnouncement(sl(), sl()),
    )
    ..registerLazySingleton<DeleteAnnouncement>(
      () => DeleteAnnouncement(sl(), sl()),
    )
    ..registerFactory<NewsBloc>(() => NewsBloc(sl(), sl()))
    ..registerFactory<AnnouncementFormBloc>(
      () => AnnouncementFormBloc(sl(), sl(), sl(), watchPostablePlaces: sl()),
    );
}

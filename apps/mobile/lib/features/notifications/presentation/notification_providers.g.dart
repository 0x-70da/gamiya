// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the notification repository used by notification screens.

@ProviderFor(notificationRepository)
final notificationRepositoryProvider = NotificationRepositoryProvider._();

/// Provides the notification repository used by notification screens.

final class NotificationRepositoryProvider
    extends
        $FunctionalProvider<
          NotificationRepository,
          NotificationRepository,
          NotificationRepository
        >
    with $Provider<NotificationRepository> {
  /// Provides the notification repository used by notification screens.
  NotificationRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationRepositoryHash();

  @$internal
  @override
  $ProviderElement<NotificationRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationRepository create(Ref ref) {
    return notificationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationRepository>(value),
    );
  }
}

String _$notificationRepositoryHash() =>
    r'2195459d416cc5ee8e8bf302349845a637209a06';

/// Provides the FCM gateway, or a no-op when Firebase is not initialized.

@ProviderFor(messagingGateway)
final messagingGatewayProvider = MessagingGatewayProvider._();

/// Provides the FCM gateway, or a no-op when Firebase is not initialized.

final class MessagingGatewayProvider
    extends
        $FunctionalProvider<
          MessagingGateway,
          MessagingGateway,
          MessagingGateway
        >
    with $Provider<MessagingGateway> {
  /// Provides the FCM gateway, or a no-op when Firebase is not initialized.
  MessagingGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'messagingGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$messagingGatewayHash();

  @$internal
  @override
  $ProviderElement<MessagingGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MessagingGateway create(Ref ref) {
    return messagingGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MessagingGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MessagingGateway>(value),
    );
  }
}

String _$messagingGatewayHash() => r'09934e42fbfbe944c39f7e0422746290865cc25a';

/// Provides the foreground local-notification presenter.

@ProviderFor(localNotificationPresenter)
final localNotificationPresenterProvider =
    LocalNotificationPresenterProvider._();

/// Provides the foreground local-notification presenter.

final class LocalNotificationPresenterProvider
    extends
        $FunctionalProvider<
          LocalNotificationPresenter,
          LocalNotificationPresenter,
          LocalNotificationPresenter
        >
    with $Provider<LocalNotificationPresenter> {
  /// Provides the foreground local-notification presenter.
  LocalNotificationPresenterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localNotificationPresenterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localNotificationPresenterHash();

  @$internal
  @override
  $ProviderElement<LocalNotificationPresenter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalNotificationPresenter create(Ref ref) {
    return localNotificationPresenter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalNotificationPresenter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalNotificationPresenter>(value),
    );
  }
}

String _$localNotificationPresenterHash() =>
    r'74b9713fda276504e99e2e3a63173903ffc5ed90';

/// Owns messaging subscriptions for the app's lifetime.

@ProviderFor(messagingCoordinator)
final messagingCoordinatorProvider = MessagingCoordinatorProvider._();

/// Owns messaging subscriptions for the app's lifetime.

final class MessagingCoordinatorProvider
    extends
        $FunctionalProvider<
          MessagingCoordinator,
          MessagingCoordinator,
          MessagingCoordinator
        >
    with $Provider<MessagingCoordinator> {
  /// Owns messaging subscriptions for the app's lifetime.
  MessagingCoordinatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'messagingCoordinatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$messagingCoordinatorHash();

  @$internal
  @override
  $ProviderElement<MessagingCoordinator> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MessagingCoordinator create(Ref ref) {
    return messagingCoordinator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MessagingCoordinator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MessagingCoordinator>(value),
    );
  }
}

String _$messagingCoordinatorHash() =>
    r'4ac5f9cab31e72e2d298a3e1523fe2ac9138182b';

/// Streams the signed-in user's notifications, newest first.

@ProviderFor(myNotifications)
final myNotificationsProvider = MyNotificationsProvider._();

/// Streams the signed-in user's notifications, newest first.

final class MyNotificationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<NotificationItem>>,
          List<NotificationItem>,
          Stream<List<NotificationItem>>
        >
    with
        $FutureModifier<List<NotificationItem>>,
        $StreamProvider<List<NotificationItem>> {
  /// Streams the signed-in user's notifications, newest first.
  MyNotificationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myNotificationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myNotificationsHash();

  @$internal
  @override
  $StreamProviderElement<List<NotificationItem>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<NotificationItem>> create(Ref ref) {
    return myNotifications(ref);
  }
}

String _$myNotificationsHash() => r'3c2b3476a34a2cd9353a24601de3aec3295aba57';

/// Loads the signed-in user's notification preferences.

@ProviderFor(notificationPreferences)
final notificationPreferencesProvider = NotificationPreferencesProvider._();

/// Loads the signed-in user's notification preferences.

final class NotificationPreferencesProvider
    extends
        $FunctionalProvider<
          AsyncValue<NotificationPreferences>,
          NotificationPreferences,
          FutureOr<NotificationPreferences>
        >
    with
        $FutureModifier<NotificationPreferences>,
        $FutureProvider<NotificationPreferences> {
  /// Loads the signed-in user's notification preferences.
  NotificationPreferencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPreferencesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPreferencesHash();

  @$internal
  @override
  $FutureProviderElement<NotificationPreferences> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<NotificationPreferences> create(Ref ref) {
    return notificationPreferences(ref);
  }
}

String _$notificationPreferencesHash() =>
    r'5686610823f7a6d557b6b0721724553818aa6792';

part of 'home_bloc.dart';

final class HomeState extends Equatable {
  const HomeState({
    this.status = ViewStatus.initial,
    this.content,
    this.builtAt,
    this.failure,
  });

  /// The menu decides it. Banners or codes that failed only leave their
  /// block out of [content].
  final ViewStatus status;

  /// Set only when [status] has content.
  final HomeContent? content;

  /// When [content] was worked out, so the cards show prices at the same
  /// time. Set with [content].
  final DateTime? builtAt;

  /// Why the menu could not be shown. Set only with no [content].
  final Failure? failure;

  @override
  List<Object?> get props => [status, content, builtAt, failure];
}

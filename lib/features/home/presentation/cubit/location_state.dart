part of 'location_cubit.dart';

final class LocationState extends Equatable {
  const LocationState({this.saved, this.issue});

  final Location? saved;
  final LocationIssue? issue;

  LocationState copyWith({
    Location? saved,
    LocationIssue? issue,
    bool clearIssue = false,
  }) => LocationState(
    saved: saved ?? this.saved,
    issue: clearIssue ? null : issue ?? this.issue,
  );

  @override
  List<Object?> get props => [saved, issue];
}

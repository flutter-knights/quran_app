part of 'location_cubit.dart';

final class LocationState extends Equatable {
  const LocationState({this.saved, this.issue, this.finding = false});

  final Location? saved;
  final LocationIssue? issue;
  final bool finding;

  LocationState copyWith({
    Location? saved,
    LocationIssue? issue,
    bool clearIssue = false,
    bool finding = false,
  }) => LocationState(
    saved: saved ?? this.saved,
    issue: clearIssue ? null : issue ?? this.issue,
    finding: finding,
  );

  @override
  List<Object?> get props => [saved, issue, finding];
}

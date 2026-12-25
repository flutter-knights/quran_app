import 'package:equatable/equatable.dart';

class RecentSearch extends Equatable {
  const RecentSearch(this.query, {this.total});

  final String query;
  final int? total;

  @override
  List<Object?> get props => [query, total];
}

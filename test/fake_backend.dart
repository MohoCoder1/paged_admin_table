import 'dart:async';

import 'package:paged_admin_table/paged_admin_table.dart';

class Person {
  const Person(this.id, this.name, this.age);
  final int id;
  final String name;
  final int age;

  Person copyWith({String? name}) => Person(id, name ?? this.name, age);

  @override
  String toString() => 'Person($id, $name)';
}

/// In-memory backend that records every request.
class FakeBackend {
  FakeBackend({int count = 45, this.reportTotal = true})
      : rows = [
          for (var i = 1; i <= count; i++) Person(i, 'Person $i', 20 + i % 30),
        ];

  List<Person> rows;
  bool reportTotal;
  final List<PageRequest> requests = [];
  Object? failWith;
  Duration delay = Duration.zero;

  Future<PageResult<Person>> fetch(PageRequest r) async {
    requests.add(r);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failWith != null) throw failWith!;
    var list = rows.where((p) => p.name.contains(r.search)).toList();
    final minAge = r.filters['minAge'];
    if (minAge is int) list = list.where((p) => p.age >= minAge).toList();
    final sort = r.sort;
    if (sort != null && sort.columnId == 'age') {
      list.sort((a, b) => sort.ascending ? a.age - b.age : b.age - a.age);
    }
    final page = list.skip(r.offset).take(r.pageSize).toList();
    return PageResult(
      items: page,
      totalCount: reportTotal ? list.length : null,
    );
  }
}

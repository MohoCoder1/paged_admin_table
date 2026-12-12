import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:paged_admin_table/paged_admin_table.dart';

void main() => runApp(const DemoApp());

class DemoApp extends StatefulWidget {
  const DemoApp({super.key});

  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  Locale _locale = const Locale('fa');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('fa'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        extensions: const [PagedTableTheme(rowHeight: 48)],
      ),
      home: UsersPage(
        locale: _locale,
        onLocaleChanged: (locale) => setState(() => _locale = locale),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// A fake REST API. Replace with your own repository.
// ---------------------------------------------------------------------------

enum Role { admin, editor, viewer }

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.active,
    required this.joined,
  });

  final int id;
  final String name;
  final String email;
  final Role role;
  final bool active;
  final DateTime joined;

  User copyWith({String? name, Role? role, bool? active}) => User(
        id: id,
        name: name ?? this.name,
        email: email,
        role: role ?? this.role,
        active: active ?? this.active,
        joined: joined,
      );
}

class FakeUserApi {
  FakeUserApi() {
    final random = Random(7);
    const first = ['Sara', 'Ali', 'Reza', 'Mina', 'Omid', 'Neda', 'Hadi'];
    const last = ['Ahmadi', 'Karimi', 'Rahimi', 'Moradi', 'Jafari'];
    _users = List.generate(237, (i) {
      final name = '${first[i % first.length]} ${last[i % last.length]}';
      return User(
        id: i + 1,
        name: name,
        email: 'user${i + 1}@example.com',
        role: Role.values[random.nextInt(3)],
        active: random.nextBool(),
        joined: DateTime(2024, 1, 1).add(Duration(days: random.nextInt(900))),
      );
    });
  }

  late List<User> _users;

  Future<PageResult<User>> fetch(PageRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    var rows = _users.where((u) {
      final q = request.search.toLowerCase();
      return q.isEmpty ||
          u.name.toLowerCase().contains(q) ||
          u.email.contains(q);
    });
    final role = request.filters['role'];
    if (role is Role) rows = rows.where((u) => u.role == role);
    if (request.filters['active'] == true) rows = rows.where((u) => u.active);

    final list = rows.toList();
    final sort = request.sort;
    if (sort != null) {
      int compare(User a, User b) => switch (sort.columnId) {
            'name' => a.name.compareTo(b.name),
            'joined' => a.joined.compareTo(b.joined),
            _ => a.id.compareTo(b.id),
          };
      list.sort((a, b) => sort.ascending ? compare(a, b) : compare(b, a));
    }
    return PageResult(
      items: list.skip(request.offset).take(request.pageSize).toList(),
      totalCount: list.length,
    );
  }

  Future<User> save(User user) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _users = [for (final u in _users) u.id == user.id ? user : u];
    return user;
  }
}

// ---------------------------------------------------------------------------

class UsersPage extends StatefulWidget {
  const UsersPage({
    super.key,
    required this.locale,
    required this.onLocaleChanged,
  });

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _api = FakeUserApi();
  late final _controller = PagedTableController<User>(
    fetcher: _api.fetch,
    pageSize: 15,
    rowKey: (user) => user.id,
    searchMinLength: 2,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _fa => widget.locale.languageCode == 'fa';

  String _roleLabel(Role role) => _fa
      ? const {
          Role.admin: 'مدیر',
          Role.editor: 'ویرایشگر',
          Role.viewer: 'بیننده'
        }[role]!
      : role.name;

  Future<void> _edit(User user) async {
    final role = await showDialog<Role>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(user.name),
        children: [
          for (final r in Role.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, r),
              child: Text(_roleLabel(r)),
            ),
        ],
      ),
    );
    if (role == null) return;
    final saved = await _api.save(user.copyWith(role: role));
    // Update the row in place: no reload, page and scroll position stay.
    _controller.updateItem(saved);
  }

  @override
  Widget build(BuildContext context) {
    final digits = TableLocale.resolve(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('paged_admin_table'),
        actions: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'fa', label: Text('فا')),
              ButtonSegment(value: 'ar', label: Text('عر')),
              ButtonSegment(value: 'en', label: Text('EN')),
            ],
            selected: {widget.locale.languageCode},
            onSelectionChanged: (s) => widget.onLocaleChanged(Locale(s.first)),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: PagedTable<User>(
          controller: _controller,
          title: _fa ? 'کاربران' : 'Users',
          pageSizeOptions: const [15, 30, 50],
          onRowTap: _edit,
          actions: [
            FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.add),
              label: Text(_fa ? 'افزودن' : 'Add'),
            ),
          ],
          filters: [
            TableFilter.choice<Role>(
              id: 'role',
              label: _fa ? 'نقش' : 'Role',
              options: Role.values,
              labelOf: _roleLabel,
            ),
            TableFilter.toggle(
              id: 'active',
              label: _fa ? 'فقط فعال‌ها' : 'Active only',
            ),
          ],
          columns: [
            TableColumn<User>.text(
              id: 'id',
              title: '#',
              width: 72,
              valueOf: (u) => digits.digits(u.id),
            ),
            TableColumn<User>.text(
              id: 'name',
              title: _fa ? 'نام' : 'Name',
              flex: 2,
              sortable: true,
              valueOf: (u) => u.name,
            ),
            TableColumn<User>.text(
              id: 'email',
              title: _fa ? 'ایمیل' : 'Email',
              width: 220,
              flex: 2,
              valueOf: (u) => u.email,
            ),
            TableColumn<User>(
              id: 'role',
              title: _fa ? 'نقش' : 'Role',
              width: 140,
              cellBuilder: (context, u) => Chip(
                label: Text(_roleLabel(u.role)),
                visualDensity: VisualDensity.compact,
              ),
            ),
            TableColumn<User>(
              id: 'active',
              title: _fa ? 'وضعیت' : 'Status',
              width: 100,
              alignment: Alignment.center,
              cellBuilder: (context, u) => Icon(
                u.active ? Icons.check_circle : Icons.remove_circle_outline,
                color: u.active ? Colors.green : Colors.grey,
                size: 20,
              ),
            ),
            TableColumn<User>.text(
              id: 'joined',
              title: _fa ? 'تاریخ عضویت' : 'Joined',
              width: 140,
              sortable: true,
              valueOf: (u) => digits.digits(
                '${u.joined.year}-${u.joined.month.toString().padLeft(2, '0')}'
                '-${u.joined.day.toString().padLeft(2, '0')}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

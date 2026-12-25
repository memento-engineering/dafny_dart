/// Reads the source of the trie: no node may change once it is built.
@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

final _class = RegExp(r'^(?:\w+ )*class (\w+)');
final _late = RegExp(r'\blate\b');

/// An assignment, plain or compound, to an indexed element or to a length.
final _write = RegExp(
  r'(?:\]|\.length)\s*(?:(?:[-+*/%&|^]|~/|<<|>>>?|\?\?)?=(?![=>])|\+\+|--)',
);

final _mutator = RegExp(
  r'\.(?:add|addAll|insert|insertAll|remove|removeAt|removeLast|clear|sort'
  r'|setAll|setRange|fillRange)\(',
);

/// What in [source] could let a node change after it is built.
///
/// It relies on the form that `dart format` gives: members have an indentation
/// of two spaces, and a class ends with a line that is a bracket alone.
List<String> _faults(String source) {
  final faults = <String>[];
  String? current;
  var hasConst = false;
  for (final line in source.split('\n')) {
    if (line.trimLeft().startsWith('//')) continue;
    if (_late.hasMatch(line)) faults.add('late: $line');
    if (_write.hasMatch(line)) faults.add('write: $line');
    if (_mutator.hasMatch(line)) faults.add('mutator: $line');
    if (_class.firstMatch(line) case final match?) {
      current = match.group(1);
      hasConst = false;
    } else if (current != null && line == '}') {
      if (!hasConst) faults.add('no const constructor: $current');
      current = null;
    } else if (current != null && RegExp(r'^  \w').hasMatch(line)) {
      if (RegExp('^  const $current[.(]').hasMatch(line)) hasConst = true;
      // What stands before an initializer; a method has a parenthesis there.
      final declared = line.split(RegExp(' =(?!>)|;')).first;
      final isField = !declared.contains('(') && !declared.contains(' get ');
      if (isField && !line.startsWith('  final ')) {
        faults.add('field is not final: $line');
      }
    }
  }
  return faults;
}

void main() {
  test('no node of the trie can change after its constructor', () {
    final source = File('lib/src/hash_trie.dart').readAsStringSync();
    expect(source, contains('\nfinal class _Branch extends _Node {\n'));
    expect(_faults(source), isEmpty);
  });

  test('the check sees each kind of fault', () {
    String inClass(String member) =>
        'final class A {\n  const A(this.items);\n$member\n}\n';
    expect(_faults(inClass('  final List<int> items;')), isEmpty);
    for (final member in [
      '  int next;',
      '  int next = start();',
      '  List<int> items = [];',
      '  late final int next;',
      '    items[0] = 1;',
      '    items[0] += 1;',
      '    items[0]++;',
      '    items.length = 0;',
      '    items.add(1);',
      '    items..sort();',
    ]) {
      expect(_faults(inClass(member)), isNotEmpty, reason: member);
    }
    expect(_faults('final class A {\n  A();\n}\n'), hasLength(1));
  });
}

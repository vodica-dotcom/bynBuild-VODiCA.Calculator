import 'dart:ui';
import 'package:flutter/material.dart';

void main() => runApp(const VodicaApp());

class VodicaApp extends StatelessWidget {
  const VodicaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'VODiCA Calculator',
        theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, fontFamily: null),
        home: const CalculatorPage(),
      );
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  String expression = '';
  String result = '0';
  String? error;
  final List<String> history = [];

  bool get _endsWithOperator => expression.isNotEmpty && '+−×÷'.contains(expression.characters.last);

  void tap(String value) {
    setState(() {
      error = null;
      if (value == 'AC') { expression = ''; result = '0'; return; }
      if (value == '⌫') {
        if (expression.isNotEmpty) expression = expression.substring(0, expression.length - 1);
        _preview(); return;
      }
      if (value == '=') { _calculate(); return; }
      if (value == '%') {
        if (expression.isNotEmpty && !_endsWithOperator) {
          final match = RegExp(r'(\d+(?:\.\d+)?)$').firstMatch(expression);
          if (match != null) expression = expression.replaceRange(match.start, null, (double.parse(match.group(0)!) / 100).toString());
        }
        _preview(); return;
      }
      if (value == '+/−') {
        final m = RegExp(r'(\d+(?:\.\d+)?)$').firstMatch(expression);
        if (m != null) {
          final n = m.group(0)!;
          expression = expression.replaceRange(m.start, null, n.startsWith('-') ? n.substring(1) : '-$n');
        }
        _preview(); return;
      }
      if ('+−×÷'.contains(value)) {
        if (expression.isEmpty) { if (value == '−') expression = '−'; return; }
        if (_endsWithOperator) expression = expression.substring(0, expression.length - 1);
        expression += value;
      } else {
        if (value == '.') {
          final part = expression.split(RegExp(r'[+−×÷]')).last;
          if (part.contains('.')) return;
          if (part.isEmpty) expression += '0';
        }
        expression += value;
      }
      _preview();
    });
  }

  void _preview() {
    if (expression.isEmpty || _endsWithOperator) { result = '0'; return; }
    try { result = _format(_eval(expression)); } catch (_) { result = '0'; }
  }

  void _calculate() {
    if (expression.isEmpty || _endsWithOperator) return;
    try {
      final answer = _eval(expression);
      final formatted = _format(answer);
      history.insert(0, '$expression = $formatted');
      if (history.length > 30) history.removeLast();
      expression = formatted;
      result = formatted;
    } catch (_) { error = 'عملية غير صحيحة'; }
  }

  String _format(double n) {
    if (!n.isFinite) throw const FormatException();
    if (n.abs() < 1e-10) n = 0;
    return n == n.roundToDouble() ? n.toInt().toString() : n.toStringAsPrecision(10).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  double _eval(String input) {
    final s = input.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-');
    final tokens = RegExp(r'\d+(?:\.\d+)?|[+\-*/()]').allMatches(s).map((m) => m.group(0)!).toList();
    if (tokens.join() != s.replaceAll(' ', '')) throw const FormatException();
    final values = <double>[]; final ops = <String>[];
    int precedence(String op) => (op == '+' || op == '-') ? 1 : 2;
    void apply() {
      if (values.length < 2 || ops.isEmpty) throw const FormatException();
      final b = values.removeLast(), a = values.removeLast(), op = ops.removeLast();
      values.add(switch (op) {'+' => a + b, '-' => a - b, '*' => a * b, '/' => b == 0 ? double.nan : a / b, _ => throw const FormatException()});
    }
    bool expectNumber = true;
    for (int i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      if (double.tryParse(t) != null) { if (!expectNumber) throw const FormatException(); values.add(double.parse(t)); expectNumber = false; }
      else if (t == '(') { if (!expectNumber) throw const FormatException(); ops.add(t); }
      else if (t == ')') { while (ops.isNotEmpty && ops.last != '(') { apply(); } if (ops.isEmpty || expectNumber) throw const FormatException(); ops.removeLast(); expectNumber = false; }
      else {
        if (expectNumber && t == '-') { values.add(0); }
        else if (expectNumber) throw const FormatException();
        while (ops.isNotEmpty && ops.last != '(' && precedence(ops.last) >= precedence(t)) { apply(); }
        ops.add(t); expectNumber = true;
      }
    }
    if (expectNumber) throw const FormatException();
    while (ops.isNotEmpty) { if (ops.last == '(') throw const FormatException(); apply(); }
    if (values.length != 1 || !values.single.isFinite) throw const FormatException();
    return values.single;
  }

  void showHistory() => showModalBottomSheet<void>(
        context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
        builder: (ctx) => _GlassPanel(child: SafeArea(child: Padding(
          padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [const Expanded(child: Text('سجل العمليات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))), IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close))]),
            if (history.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Text('لا توجد عمليات سابقة', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)))
            else ...history.take(12).map((h) => Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Text(h, textAlign: TextAlign.end, style: const TextStyle(fontSize: 16)))),
            if (history.isNotEmpty) TextButton(onPressed: () { setState(history.clear); Navigator.pop(ctx); }, child: const Text('مسح السجل'))
          ]),
        )))),
      );

  @override
  Widget build(BuildContext context) {
    final keys = [
      ['AC', '+/−', '%', '÷'], ['7', '8', '9', '×'], ['4', '5', '6', '−'], ['1', '2', '3', '+'], ['⌫', '0', '.', '=']
    ];
    return Directionality(textDirection: TextDirection.ltr, child: Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/profile.jpg', fit: BoxFit.cover, alignment: Alignment.topCenter),
        Container(color: const Color(0xB9000712)),
        BackdropFilter(filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2), child: Container(color: Colors.black.withOpacity(.18))),
        SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 18), child: Column(children: [
          Row(children: [
            _circleButton(Icons.history, showHistory),
            const Spacer(),
            const Column(children: [Text('VODiCA', style: TextStyle(letterSpacing: 3, fontSize: 18, fontWeight: FontWeight.w800)), Text('CALCULATOR', style: TextStyle(letterSpacing: 2.4, fontSize: 9, color: Colors.white70))]),
            const Spacer(), _circleButton(Icons.backspace_outlined, () => tap('⌫')),
          ]),
          const Spacer(flex: 2),
          _GlassPanel(child: Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(expression.isEmpty ? 'ابدأ الحساب' : expression, textAlign: TextAlign.end, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 25, color: Colors.white70, fontWeight: FontWeight.w400)),
            const SizedBox(height: 12),
            Text(error ?? result, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 42, fontWeight: FontWeight.w600, color: error == null ? Colors.white : Colors.redAccent)),
          ]))),
          const SizedBox(height: 18),
          Expanded(
            flex: 6,
            child: Column(
              children: [
                for (final row in keys)
                  Expanded(
                    child: Row(
                      children: [
                        for (final k in row)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(5),
                              child: _Key(label: k, onTap: () => tap(k)),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('Designed with Liquid Glass  •  VODiCA', style: TextStyle(fontSize: 10, color: Colors.white54, letterSpacing: 1)),
        ]))),
      ]),
    ));
  }

  Widget _circleButton(IconData icon, VoidCallback action) => ClipRRect(borderRadius: BorderRadius.circular(30), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: Material(color: Colors.white.withOpacity(.13), child: InkWell(onTap: action, child: SizedBox(width: 44, height: 44, child: Icon(icon, color: Colors.white, size: 20))))));
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  const _GlassPanel({required this.child});
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(28), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(.13), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white.withOpacity(.25), width: 1)), child: child)));
}

class _Key extends StatelessWidget {
  final String label; final VoidCallback onTap;
  const _Key({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final isOperator = '+−×÷='.contains(label);
    final isUtility = ['AC', '+/−', '%', '⌫'].contains(label);
    final color = label == '=' ? const Color(0xFF8CCBFF).withOpacity(.85) : isOperator ? Colors.white.withOpacity(.23) : isUtility ? Colors.white.withOpacity(.16) : Colors.white.withOpacity(.11);
    return ClipRRect(borderRadius: BorderRadius.circular(23), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: Material(color: color, child: InkWell(onTap: onTap, child: Container(decoration: BoxDecoration(border: Border.all(color: Colors.white.withOpacity(.19)), borderRadius: BorderRadius.circular(23)), alignment: Alignment.center, child: Text(label, style: TextStyle(fontSize: label.length > 2 ? 18 : 26, fontWeight: FontWeight.w500, color: label == '=' ? const Color(0xFF061525) : Colors.white))))));
  }
}

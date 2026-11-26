import 'dart:js_interop';

@JS('window.print')
external void _windowPrint();

/// Web: opens the browser's print dialog (Save as PDF / printer).
bool get canPrintPage => true;
void printPage() => _windowPrint();

#!/bin/sh
# IVF CARE demo – one-time setup (macOS / Linux). Safe to re-run.
set -e
flutter --version
flutter create --platforms=web,android --project-name ivf_care --org com.demo.ivfcare .
rm -f test/widget_test.dart   # generated counter-app test, not used
M=android/app/src/main/AndroidManifest.xml
[ -f "$M" ] && sed -i.bak 's/android:label="ivf_care"/android:label="IVF CARE"/' "$M" && rm -f "$M.bak"
I=web/index.html
[ -f "$I" ] && sed -i.bak 's#<title>ivf_care</title>#<title>IVF CARE – Fertility \&amp; Embryology ERP (Demo)</title>#' "$I" && rm -f "$I.bak"
flutter pub get
echo ""
echo "Done. Run:  flutter run -d chrome    or    flutter run -d <android-device-id>"

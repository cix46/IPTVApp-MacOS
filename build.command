#!/bin/bash
# IPTV İzleyici için uygulama paketi üretir. Xcode IDE gerekmez.
# Gereken: Komut Satırı Araçları (xcode-select --install).
# Çıktı: bu klasörde IPTVApp.app

set -e
cd "$(dirname "$0")"

echo "==> Araçlar kontrol ediliyor"
if ! command -v swiftc >/dev/null 2>&1 || ! command -v iconutil >/dev/null 2>&1; then
    echo "Swift derleyicisi bulunamadı. Şu komutu çalıştırın:"
    echo "    xcode-select --install"
    read -r -p "Kapatmak için Enter'a basın..."
    exit 1
fi

APP="IPTVApp.app"
BUILD="build"
ASSETS="IPTVApp/Assets.xcassets"

echo "==> Eski derleme temizleniyor"
rm -rf "$APP" "$BUILD"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$BUILD/AppIcon.iconset"

echo "==> Simge hazırlanıyor"
cp "$ASSETS"/AppIcon.appiconset/*.png "$BUILD/AppIcon.iconset/"
iconutil -c icns "$BUILD/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"

echo "==> Logo kopyalanıyor"
cp "$ASSETS/Logo.imageset/logo@2x.png" "$APP/Contents/Resources/logo.png"

echo "==> Bilgi dosyası kopyalanıyor"
cp Info.plist "$APP/Contents/Info.plist"

echo "==> Kaynak kodu derleniyor (birkaç dakika sürebilir)"
swiftc -parse-as-library -O \
    -target arm64-apple-macos14.0 \
    -o "$APP/Contents/MacOS/IPTVApp" \
    $(find IPTVApp -name '*.swift')

echo "==> İzinler uygulanıyor"
codesign --force --sign - --entitlements IPTVApp.entitlements "$APP"

rm -rf "$BUILD"
echo ""
echo "Tamam: $(pwd)/$APP"
echo "Bunu Uygulamalar klasörüne sürükleyip çift tıklayarak açabilirsiniz."
read -r -p "Kapatmak için Enter'a basın..."

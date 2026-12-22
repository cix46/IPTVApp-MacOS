#Terminal'de bir kez şunu çalıştırın:

sudo xcode-select -s /Applications/Xcode.app/Contents/Developer

#Mac şifrenizi isteyecek. Ardından Xcode'un lisansını kabul etmek gerekebilir. Terminal bir uyarı verirse şunu çalıştırın:

sudo xcodebuild -license accept

#Sonra derlemeyi yeniden başlatın:

cd ~/Downloads/IPTVApp && ./build.command

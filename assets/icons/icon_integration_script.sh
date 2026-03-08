#!/bin/bash
# OyaSave Icon Integration Script

echo "🎨 Integrating OyaSave Custom Icon..."

# Source icon (512x512)
SOURCE_ICON="assets/icons/oyasave_icon.png"

# Android launcher icons - create different sizes
echo "📱 Creating Android launcher icons..."

# You'll need to resize the icon to these sizes:
# 192x192 - xxxhdpi (already copied)
# 144x144 - xxhdpi  
# 96x96 - xhdpi
# 72x72 - hdpi
# 48x48 - mdpi

# Copy to other sizes (you'll need to resize manually first)
# cp oyasave_icon_resized_144.png android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
# cp oyasave_icon_resized_96.png android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
# cp oyasave_icon_resized_72.png android/app/src/main/res/mipmap-hdpi/ic_launcher.png
# cp oyasave_icon_resized_48.png android/app/src/main/res/mipmap-mdpi/ic_launcher.png

# Web icons
echo "🌐 Creating web icons..."
# cp oyasave_icon_resized_192.png web/icons/Icon-192.png
# cp oyasave_icon_resized_512.png web/icons/Icon-512.png
# cp oyasave_icon_resized_32.png web/favicon.png

# iOS icons (manual process needed)
echo "📱 iOS icons need manual replacement in:"
echo "   ios/Runner/Assets.xcassets/AppIcon.appiconset/"

echo "✅ Icon integration started!"
echo "📋 Next steps:"
echo "   1. Resize icon to all required sizes"
echo "   2. Copy to Android mipmap folders"
echo "   3. Update iOS Assets.xcassets"
echo "   4. Update web icons"
echo "   5. Test app with new icon"

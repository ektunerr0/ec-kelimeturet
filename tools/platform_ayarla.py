"""`flutter create` sonrası Android/iOS ayarlarını yapar (GitHub derlemesi ve Mac'teki kurulum.sh kullanır).

- Uygulama adı: Harf Kaydır
- AdMob uygulama kimliği (ŞU AN TEST KİMLİĞİ — gerçeğiyle değiştir)
- Android minSdk 23, iOS en az 13.0
"""
import os, plistlib, re

APP_NAME = "Harf Kaydır"
ADMOB_ANDROID_APP_ID = "ca-app-pub-3940256099942544~3347511713"  # TEST
ADMOB_IOS_APP_ID = "ca-app-pub-9208170252328590~8825474554"      # Harf Kaydır (gerçek)


def patch_android():
    m = "android/app/src/main/AndroidManifest.xml"
    if not os.path.exists(m):
        return
    s = open(m, encoding="utf-8").read()
    s = re.sub(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', s, count=1)
    if "com.google.android.gms.ads.APPLICATION_ID" not in s:
        s = s.replace("</application>",
                      f'    <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" '
                      f'android:value="{ADMOB_ANDROID_APP_ID}"/>\n    </application>', 1)
    open(m, "w", encoding="utf-8").write(s)
    for g in ("android/app/build.gradle.kts", "android/app/build.gradle"):
        if os.path.exists(g):
            t = open(g, encoding="utf-8").read()
            t = re.sub(r"minSdk(Version)?\s*=?\s*flutter\.minSdkVersion",
                       lambda mm: "minSdk = 23" if g.endswith(".kts") else "minSdkVersion 23", t)
            # Yayın derlemesindeki lint denetimi bazı araç sürümlerinde çöküyor
            if "checkReleaseBuilds" not in t:
                block = ("    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n"
                         if g.endswith(".kts") else
                         "    lintOptions {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n")
                t = re.sub(r"^android\s*\{\s*\n", lambda mm: mm.group(0) + block, t, count=1, flags=re.M)
            open(g, "w", encoding="utf-8").write(t)
    # R8 (kod küçültücü) reklam SDK'sının kullandığı WorkManager/Room sınıflarını silmesin
    with open("android/app/proguard-rules.pro", "w", encoding="utf-8") as f:
        f.write(
            "-keep class androidx.work.** { *; }\n"
            "-keep class * extends androidx.room.RoomDatabase { <init>(); }\n"
            "-keep class androidx.room.** { *; }\n"
            "-keep class androidx.startup.** { *; }\n"
            "-keep class com.google.android.gms.ads.** { *; }\n"
            "-dontwarn com.google.android.gms.**\n"
        )
    gp = "android/gradle.properties"
    if os.path.exists(gp):
        t = open(gp, encoding="utf-8").read()
        if "android.enableR8.fullMode" not in t:
            t = t.rstrip("\n") + "\nandroid.enableR8.fullMode=false\n"
            open(gp, "w", encoding="utf-8").write(t)
    print("Android ayarlandı")


def patch_ios():
    p = "ios/Runner/Info.plist"
    if not os.path.exists(p):
        return
    with open(p, "rb") as f:
        d = plistlib.load(f)
    d["CFBundleDisplayName"] = APP_NAME
    d["CFBundleName"] = APP_NAME
    d["UIRequiresFullScreen"] = True
    d["ITSAppUsesNonExemptEncryption"] = False
    d["GADApplicationIdentifier"] = ADMOB_IOS_APP_ID
    d["SKAdNetworkItems"] = [{"SKAdNetworkIdentifier": "cstr6suwn9.skadnetwork"}]
    d["NSUserTrackingUsageDescription"] = "Sana daha uygun reklamlar gösterebilmek için kullanılır."
    with open(p, "wb") as f:
        plistlib.dump(d, f)
    pod = "ios/Podfile"
    if os.path.exists(pod):
        t = open(pod, encoding="utf-8").read()
        t = re.sub(r"^#?\s*platform :ios, '[0-9.]+'", "platform :ios, '13.0'", t, flags=re.M)
        open(pod, "w", encoding="utf-8").write(t)
    print("iOS ayarlandı")


patch_android()
patch_ios()

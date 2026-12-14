"""Подставляет облегчённый движок в шаблон сборки Android (android_source.zip)
и включает R8 (ужимает Java-код Android и библиотек рекламы).

python3 patch_template.py <android_source.zip> <libgodot_android.so>

В android_source.zip движок лежит внутри libs/release/godot-lib.template_release.aar
(jni/<архитектура>/libgodot_android.so). Свой движок только arm64, поэтому папки
других архитектур из aar убираются.
"""
import io
import sys
import zipfile


def patch_aar(data: bytes, so: bytes) -> bytes:
	src = zipfile.ZipFile(io.BytesIO(data))
	out = io.BytesIO()
	dst = zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED)
	replaced = False
	for info in src.infolist():
		name = info.filename
		if name.startswith("jni/") and not name.startswith("jni/arm64-v8a/"):
			continue
		if name == "jni/arm64-v8a/libgodot_android.so":
			dst.writestr(info, so)
			replaced = True
		else:
			dst.writestr(info, src.read(name))
	dst.close()
	if not replaced:
		sys.exit("в aar нет jni/arm64-v8a/libgodot_android.so")
	return out.getvalue()


# Код Godot и плагинов (org.godotengine.*) вызывается из движка по именам через JNI: его R8 не трогает.
PROGUARD = """-keep class org.godotengine.** { *; }
-keepclassmembers class * { @org.godotengine.godot.plugin.UsedByGodot *; }
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,SourceFile,LineNumberTable
-ignorewarnings
"""

GRADLE_FROM = """        release {
            // Signing and zip-aligning are skipped for prebuilt builds, but"""
GRADLE_TO = """        release {
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-godot.pro'
            // Signing and zip-aligning are skipped for prebuilt builds, but"""


# Языки ресурсов Android: только те, на которых есть название игры (project.godot, config/name_localized)
# и английский. Переводы библиотек рекламы и AndroidX на остальные языки не нужны.
LOCALES = ["en", "ru", "uk", "be", "kk", "uz", "ky", "tg", "hy", "az", "tk"]
GRADLE_TAIL = "\nandroid { defaultConfig { resourceConfigurations += %s } }  // last-lighthouse\n" % str(LOCALES).replace("'", '"')


def main() -> None:
	zpath, so_path = sys.argv[1], sys.argv[2]
	so = open(so_path, "rb").read()
	src = zipfile.ZipFile(zpath)
	out = io.BytesIO()
	dst = zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED)
	done = 0
	for info in src.infolist():
		if info.filename == "proguard-godot.pro":
			continue
		data = src.read(info.filename)
		if info.filename == "build.gradle":
			text = data.decode()
			if GRADLE_TO in text:
				text = text.replace(GRADLE_TO, GRADLE_FROM, 1)  # шаблон уже правили: правим заново
			if GRADLE_FROM not in text:
				sys.exit("в build.gradle шаблона не найден блок release")
			text = text.replace(GRADLE_FROM, GRADLE_TO, 1)
			if GRADLE_TAIL not in text:
				text += GRADLE_TAIL
			data = text.encode()
			done += 1
			print("R8 и языки ресурсов в build.gradle")
		if info.filename.startswith("libs/release/") and info.filename.endswith(".aar"):
			data = patch_aar(data, so)
			done += 1
			print("движок подставлен в", info.filename)
		dst.writestr(info, data)
	dst.writestr("proguard-godot.pro", PROGUARD)
	dst.close()
	src.close()
	if done != 2:
		sys.exit("шаблон не тот: ждали build.gradle и libs/release/*.aar")
	open(zpath, "wb").write(out.getvalue())


main()

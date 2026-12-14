"""Подставляет облегчённый движок в шаблон сборки Android (android_source.zip).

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


def main() -> None:
	zpath, so_path = sys.argv[1], sys.argv[2]
	so = open(so_path, "rb").read()
	src = zipfile.ZipFile(zpath)
	out = io.BytesIO()
	dst = zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED)
	done = 0
	for info in src.infolist():
		data = src.read(info.filename)
		if info.filename.startswith("libs/release/") and info.filename.endswith(".aar"):
			data = patch_aar(data, so)
			done += 1
			print("движок подставлен в", info.filename)
		dst.writestr(info, data)
	dst.close()
	src.close()
	if done == 0:
		sys.exit("в шаблоне нет libs/release/*.aar")
	open(zpath, "wb").write(out.getvalue())


main()

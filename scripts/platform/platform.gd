class_name Platform
## Narrow platform interface: browser/native differences stay out of gameplay code.

static func is_web() -> bool:
	return OS.has_feature("web")

static func e2e_enabled() -> bool:
	return is_web() and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('e2e')", true))

static func publish_debug(d: Dictionary) -> void:
	if is_web():
		JavaScriptBridge.eval("window.__hh=" + JSON.stringify(d), true)

static func export_text(filename: String, text: String) -> void:
	if is_web():
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), filename, "application/json")
	else:
		var path := OS.get_user_data_dir().path_join(filename)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(text)
		OS.shell_open(OS.get_user_data_dir())

static var _import_cb: JavaScriptObject
static var _import_ref: Callable

static func request_import(on_text: Callable) -> void:
	## Calls on_text(String) with the chosen file's contents (web file picker, native file dialog).
	if is_web():
		_import_ref = on_text
		_import_cb = JavaScriptBridge.create_callback(func(args: Array) -> void: _import_ref.call(str(args[0])))
		var win := JavaScriptBridge.get_interface("window")
		win.__hh_import = _import_cb
		JavaScriptBridge.eval("(()=>{const i=document.createElement('input');i.type='file';i.accept='.json,application/json';i.onchange=()=>{const r=new FileReader();r.onload=()=>window.__hh_import(String(r.result));r.readAsText(i.files[0]);};i.click();})()", true)
	else:
		DisplayServer.file_dialog_show("Import save", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
			PackedStringArray(["*.json"]), func(ok: bool, paths: PackedStringArray, _f: int) -> void:
				if ok and paths.size() > 0:
					on_text.call(FileAccess.get_file_as_string(paths[0])))

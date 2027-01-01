class_name Platform
## Narrow platform interface: browser/native differences stay out of gameplay code.

static func is_web() -> bool:
	return OS.has_feature("web")

static func e2e_enabled() -> bool:
	return is_web() and OS.has_feature("hh_test") and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('e2e') === '1'", true))

static func cloud_enabled() -> bool:
	return is_web() and OS.has_feature("hh_standalone_cloud") and bool(JavaScriptBridge.eval("Boolean(window.HHCloud)", true))

static func cloud_dispatch(request_id: int, action: String, args: Dictionary) -> bool:
	if not cloud_enabled():
		return false
	var envelope := JSON.stringify({"id": request_id, "action": action, "args": args})
	return bool(JavaScriptBridge.eval("window.HHCloud.dispatchPayload(%s)" % JSON.stringify(envelope), true))

static func cloud_poll() -> Array:
	if not cloud_enabled():
		return []
	var raw := str(JavaScriptBridge.eval("window.HHCloud.poll()", true))
	var parsed: Variant = JSON.parse_string(raw)
	return parsed if parsed is Array else []

static var _visibility_cb: JavaScriptObject

static func watch_visibility(on_visible: Callable) -> void:
	if not is_web():
		return
	var doc := JavaScriptBridge.get_interface("document")
	_visibility_cb = JavaScriptBridge.create_callback(func(_args: Array) -> void: on_visible.call(not bool(doc.hidden)))
	doc.addEventListener("visibilitychange", _visibility_cb)
	on_visible.call(not bool(doc.hidden))

static func stop_watching_visibility() -> void:
	if _visibility_cb != null:
		JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _visibility_cb)
		_visibility_cb = null

static func publish_debug(d: Dictionary) -> void:
	if is_web():
		JavaScriptBridge.eval("window.__hh=" + JSON.stringify(d), true)

static func release_sample(stream_id: int) -> void:
	## Drop a decoded track from the browser's memory. Godot 4.8 keeps every sample for the life of the page and
	## only unloads from C++, so this reaches the engine's driver (local eval scope). Harmless if it ever moves.
	if is_web():
		JavaScriptBridge.eval("(()=>{try{GodotAudio.sample_driver.removeStream('%d')}catch(e){console.warn('sample release failed',e)}})()" % stream_id, false)

static func export_text(filename: String, text: String) -> void:
	if is_web():
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), filename, "application/json")
	else:
		var path := OS.get_user_data_dir().path_join(filename)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(text)
		OS.shell_open(OS.get_user_data_dir())

static var _import_keepalive: Array = []

static func request_import(on_text: Callable, on_cancel: Callable = Callable()) -> void:
	## Calls on_text(String) with the chosen file's contents, or on_cancel() when the picker is dismissed.
	if is_web():
		# Bind each picker's callbacks to its own request: an older picker's late result
		# must never reach a newer picker's handler.
		var text_cb := JavaScriptBridge.create_callback(func(args: Array) -> void: on_text.call(str(args[0])))
		var cancel_cb := JavaScriptBridge.create_callback(func(_args: Array) -> void:
			if on_cancel.is_valid():
				on_cancel.call())
		_import_keepalive.append([text_cb, cancel_cb])
		if _import_keepalive.size() > 16:
			_import_keepalive.pop_front()
		var win := JavaScriptBridge.get_interface("window")
		win.__hh_import = text_cb
		win.__hh_import_cancel = cancel_cb
		JavaScriptBridge.eval("""(()=>{
const onText=window.__hh_import;
const onCancel=window.__hh_import_cancel;
document.querySelectorAll('input[data-hh-import]').forEach(el=>el.remove());
const i=document.createElement('input');i.type='file';i.accept='.json,application/json';i.style.display='none';
i.dataset.hhImport='1';
document.body.appendChild(i);
let finished=false;
let cancelNotified=false;
let focusTimer=0;
const cleanup=()=>{
  if(focusTimer){clearTimeout(focusTimer);focusTimer=0;}
  window.removeEventListener('focus',onFocus);
};
const notifyCancel=()=>{
  if(cancelNotified)return;
  cancelNotified=true;
  onCancel();
};
const cancel=()=>{
  if(finished)return;
  finished=true;
  cleanup();
  i.remove();
  notifyCancel();
};
const onFocus=()=>{
  focusTimer=setTimeout(()=>{
    focusTimer=0;
    if(finished)return;
    if(!i.files||i.files.length===0){
      // Focus regained without files: report cancel, but keep listening for a late change.
      notifyCancel();
    }
  },400);
};
i.addEventListener('cancel',cancel);
i.onchange=()=>{
  if(finished)return;
  const f=i.files&&i.files[0];
  if(!f){cancel();return;}
  finished=true;
  cleanup();
  i.remove();
  const r=new FileReader();
  r.onload=()=>onText(String(r.result));
  r.onerror=()=>notifyCancel();
  r.onabort=()=>notifyCancel();
  r.readAsText(f);
};
window.addEventListener('focus',onFocus,{once:true});
i.click();
})()""", true)
	else:
		DisplayServer.file_dialog_show("Import save", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
			PackedStringArray(["*.json"]), func(ok: bool, paths: PackedStringArray, _f: int) -> void:
				if ok and paths.size() > 0:
					on_text.call(FileAccess.get_file_as_string(paths[0]))
				elif on_cancel.is_valid():
					on_cancel.call())

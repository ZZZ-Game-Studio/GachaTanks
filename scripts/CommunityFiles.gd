class_name CommunityFiles
extends Node
const Media=preload("res://scripts/CommunityMedia.gd")

signal received(field:String,value:String)
signal status(message:String)
var _dialog:FileDialog
var _input:Variant
var _file:Variant
var _on_change:Variant
var _on_done:Variant
var _field:=""
var _text:=""
var image_note:=""

func cancel()->void:

	if OS.has_feature("web"):
		if _input!=null: _input.onchange=null
		if _file!=null:
			_file.onload=null
			_file.onerror=null
			if _file.readyState==1: _file.abort()
	_input=null
	_file=null
	_on_change=null
	_on_done=null
	if is_instance_valid(_dialog):
		_dialog.hide()
		_dialog.queue_free()
	_dialog=null
	_text=""
	_field=""
	image_note=""

func _exit_tree()->void:
	cancel()

func dropped(key:String,path:String)->void:
	cancel()
	_field=key
	_desktop_selected(path)

func save_share(text:String,name_hint:String)->void:
	cancel()
	var filename:="GT-"+name_hint.validate_filename().left(40)+".json"
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(),filename,"application/json")
		status.emit("已请求下载    /    "+filename)
	else:
		_text=text
		_desktop("",filename)

func choose(key:="")->void:
	cancel()
	_field=key
	if OS.has_feature("web"):
		var doc=JavaScriptBridge.get_interface("document")
		_input=doc.createElement("input")
		_input.type="file"
		_input.accept="image/png,image/jpeg,image/webp,image/gif,.png,.jpg,.jpeg,.webp,.gif" if key!="" else "application/json,.json"
		_on_change=JavaScriptBridge.create_callback(_web_chosen)
		_input.onchange=_on_change
		_input.click()
	else:
		_desktop(key,"")

func _desktop(key:String,filename:String)->void:
	if is_instance_valid(_dialog): _dialog.queue_free()
	var dlg:=FileDialog.new()
	_dialog=dlg
	add_child(dlg)
	dlg.access=FileDialog.ACCESS_FILESYSTEM
	dlg.file_mode=FileDialog.FILE_MODE_SAVE_FILE if filename!="" else FileDialog.FILE_MODE_OPEN_FILE
	dlg.title="导出作品" if filename!="" else "导入作品" if key=="" else "选择静态图或 GIF"
	dlg.filters=PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp,*.gif ; PNG   JPG   WebP   GIF"]) if key!="" else PackedStringArray(["*.json ; JSON"])
	dlg.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	dlg.current_file=filename
	dlg.file_selected.connect(_export if filename!="" else _desktop_selected)
	dlg.popup_centered_ratio(.73)

func _export(path:String)->void:
	if path.get_extension().to_lower()!="json": path+=".json"
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if not f or not f.store_string(_text):
		status.emit("文件保存失败，请检查目录权限")
		return
	f.close()
	_text=""
	status.emit("已导出    /    "+path.get_file())

func _fits(n:int)->bool:
	if n<=0 or n>(Media.LOCAL_BYTES if _field!="" else CommunityCatalog.MAX_BYTES):
		status.emit("不能导入空文件" if n<=0 else (Media.LOCAL_HINT if _field!="" else "作品包最多 12 MB"))
		return false
	return true

func _desktop_selected(path:String)->void:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f:
		status.emit("无法读取文件")
		return
	if not _fits(f.get_length()): return
	if _field=="": received.emit("",f.get_as_text())
	else: _image(f.get_buffer(f.get_length()))

func _image(data:PackedByteArray)->void:
	var result:=Media.prepare_local(data)
	if result.has("error"):
		status.emit(result.error)
		return
	image_note=result.get("note","")
	received.emit(_field,Marshalls.raw_to_base64(result.bytes))
	image_note=""

func _web_chosen(_args:Array)->void:
	if _input.files.length<1: return
	var f=_input.files.item(0)
	if not _fits(int(f.size)): return
	_file=JavaScriptBridge.create_object("FileReader")
	_on_done=JavaScriptBridge.create_callback(_loaded)
	_file.onload=_on_done
	_file.onerror=_on_done
	if _field=="": _file.readAsText(f)
	else: _file.readAsDataURL(f)

func _loaded(_args:Array)->void:
	if _file.error!=null:
		status.emit("无法读取文件")
		return
	var data:=str(_file.result)
	if _field=="": received.emit("",data)
	else: _image(Marshalls.base64_to_raw(data.get_slice(",",1)))

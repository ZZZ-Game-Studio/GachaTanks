class_name PerformanceSheet
extends Control

var item:Dictionary

static func open(host:Control,info:Dictionary,pilot:Dictionary,action:Callable=Callable(),caption:="") -> PerformanceSheet:
	var sheet := PerformanceSheet.new()
	sheet.item = info
	sheet.name = "PerformanceSheet"
	host.add_child(sheet)
	sheet.size = Vector2(1280,720)
	sheet.position = -host.get_global_transform().origin
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.z_index = 30
	sheet._build(pilot,action,caption)
	return sheet

func _build(pilot:Dictionary,action:Callable,caption:String) -> void:
	ArtUI.box(self,Rect2(0,0,1280,720),Color("#020813cd"))
	var h := 480 if item.skill else 636
	var p := ArtUI.layer(self,Rect2(236,(720-h)/2.,808,h))
	p.mouse_filter = MOUSE_FILTER_STOP
	ArtUI.box(p,Rect2(0,0,808,h),ArtUI.LINE)
	ArtUI.box(p,Rect2(1,1,806,h-2),Color("#0b1928"))
	ArtUI.fade(p,Rect2(1,2,806,111),[Color("#1e3b4d"),Color("#0c1b2b")],[0.,1.])
	ArtUI.box(p,Rect2(0,0,808,3),ArtUI.OCEAN)
	var icon := Rect2(28,18,82,82)
	var reg:GameDataRegistry = get_node("/root/DataRegistry")
	if item.skill:
		ArtUI.skill_image(p,icon,item.id,pilot)
	else:
		SortieLoadout.shell_image(p,icon,reg,pilot,item.id)
	ArtUI.label(p,Rect2(126,13,570,34),item.kind+"    /    性能详情",16,ArtUI.OCEAN,"bold")
	ArtUI.label(p,Rect2(124,41,584,56),item.name,32,ArtUI.LIGHT,"bold")
	ArtUI.button(p,Rect2(727,26,54,52),"×",dismiss,false,28)
	var fields:Array = item.fields
	for i in fields.size():
		var x := 32+(i%2)*382
		var y := 126+(i/2)*48
		ArtUI.label(p,Rect2(x,y,147,44),fields[i][0],17,ArtUI.DIM)
		ArtUI.label(p,Rect2(x+128,y,222,44),fields[i][1],19,ArtUI.GOLD if i<2 else ArtUI.LIGHT,"bold",HORIZONTAL_ALIGNMENT_RIGHT)
		ArtUI.box(p,Rect2(x,y+45,351,1),ArtUI.LINE)
	var top := 141+(fields.size()/2)*48
	ArtUI.label(p,Rect2(32,top,747,83),item.description,18,ArtUI.LIGHT,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.label(p,Rect2(32,h-157,747,75),item.notes,16,ArtUI.DIM,"",HORIZONTAL_ALIGNMENT_LEFT,true)
	ArtUI.button(p,Rect2(32,h-73,165,50),"返回",dismiss,false,18)
	if action.is_valid():
		ArtUI.button(p,Rect2(487,h-73,288,50),caption,func():
			dismiss()
			action.call()
		,true,18)

func dismiss() -> void:
	hide()
	queue_free()

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		dismiss()

func _input(event:InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			dismiss()

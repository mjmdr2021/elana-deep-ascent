extends Control
# Only the look of the two books. Your own code fills in the pages.
signal tab_pressed(id: String)
signal prev_pressed
signal next_pressed
signal close_pressed

@export_dir var folder: String

func _ready() -> void:
	for n in get_children():
		if n.name.begins_with("Tab_") and n.name.ends_with("_closed"):
			var id := String(n.name).trim_prefix("Tab_").trim_suffix("_closed")
			n.pressed.connect(func(): tab_pressed.emit(id))
	$PrevButton.pressed.connect(func(): prev_pressed.emit())
	$NextButton.pressed.connect(func(): next_pressed.emit())
	$CloseButton.pressed.connect(func(): close_pressed.emit())

# Closed tabs sit behind the book, the open one lies on top of the page.
func open_tab(id: String) -> void:
	for n in get_children():
		if n.name.begins_with("Tab_"):
			var is_open := String(n.name).ends_with("_open")
			var mine := String(n.name).trim_prefix("Tab_").trim_suffix("_open").trim_suffix("_closed") == id
			n.visible = mine == is_open

# Grays out PREV on the first page and NEXT on the last one.
func set_page(page: int, count: int) -> void:
	$PageCount.text = "%d / %d" % [page, count]
	$PrevButton.disabled = page <= 1
	$NextButton.disabled = page >= count
	$LabelPrev.add_theme_color_override("font_color", Color("a5824f") if page <= 1 else Color("2e1a0c"))
	$LabelNext.add_theme_color_override("font_color", Color("a5824f") if page >= count else Color("2e1a0c"))

class_name PageDesk
extends RefCounted
## Opens everything that lies over the hall, one thing over the other. While a page is there the
## tools step back: what cannot be used is not shown.

var _shell: Shell
var _layer: Node
var _pages: Array[Page] = []


func _init(shell: Shell, layer: Node) -> void:
	_shell = shell
	_layer = layer


func open(overlay: Control) -> void:
	var page: Page = overlay as Page
	if page != null and page.hides_tools:
		_pages.append(page)
		page.tree_exiting.connect(_on_closed.bind(page))
		_shell.step_back(true)
	UiOverlay.open(_shell, overlay, _layer)


func is_empty() -> bool:
	return _pages.is_empty()


func _on_closed(page: Page) -> void:
	_pages.erase(page)
	# The next page of the evening comes at once. Nothing is to flash between two of them.
	(
		(func() -> void:
			if _pages.is_empty() and is_instance_valid(_shell):
				_shell.step_back(false))
		. call_deferred()
	)

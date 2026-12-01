extends CanvasLayer
## Einfaches HUD: Spieltitel, Steuerungshinweis und Anzahl der Krümel in der Szene.

@onready var _crumb_label: Label = %CrumbLabel


func _ready() -> void:
	# Einen Frame warten, damit alle Krümel der Hauptszene geladen sind.
	await get_tree().process_frame
	_update_crumb_count()


func _update_crumb_count() -> void:
	var count := get_tree().get_nodes_in_group("crumbs").size()
	_crumb_label.text = "Krümel auf dem Teppich: %d" % count

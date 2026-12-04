class_name StatsText
extends RefCounted
## Statistik-Zeilen für Pausenmenü und Abspann (alle Texte übersetzt, Zahlen formatiert).


static func lines() -> Array[String]:
	var minutes: int = int(Game.play_time / 60.0)
	var finds: int = 0
	for id in Game.found_items:
		finds += int(Game.found_items[id])
	var total: float = 0.0
	for id in Game.fields:
		var f: CrumbField = Game.fields[id]
		total += float(f.initial_per_cell * f.counts.size())
	var clean: String = "–"
	if total > 0.0:
		var pct: float = (1.0 - float(Game.total_remaining()) / total) * 100.0
		clean = "%.1f" % pct if pct < 10.0 else "%d" % int(pct)
		if NumberFormat.is_german():
			clean = clean.replace(".", ",")
	var out: Array[String] = [
		TranslationServer.translate("STATS_TIME") % ("%d:%02d h" % [minutes / 60, minutes % 60]),
		TranslationServer.translate("STATS_CRUMBS") % NumberFormat.format(Game.crumbs_collected),
		TranslationServer.translate("STATS_EARNED") % NumberFormat.format(Game.get_stat("total_earned")),
		TranslationServer.translate("STATS_INCOME") % NumberFormat.format(Game.income_per_min),
		TranslationServer.translate("STATS_PAYOUTS") % NumberFormat.format(Game.get_stat("bag_emptied")),
		TranslationServer.translate("STATS_FINDS") % NumberFormat.format(finds),
		TranslationServer.translate("STATS_COOKIES") % NumberFormat.format(Game.get_stat("golden_cookies")),
		TranslationServer.translate("STATS_ROBBIES") % NumberFormat.format(Game.get_stat("robbies_freed")),
		TranslationServer.translate("STATS_UPGRADES") % NumberFormat.format(Game.get_stat("upgrades_bought")),
		TranslationServer.translate("STATS_ACHIEVEMENTS") % [Achievements.unlocked_count(), Achievements.total_count()],
	]
	if not Game.fields.is_empty():
		out.insert(3, TranslationServer.translate("STATS_CLEAN") % clean)
	return out

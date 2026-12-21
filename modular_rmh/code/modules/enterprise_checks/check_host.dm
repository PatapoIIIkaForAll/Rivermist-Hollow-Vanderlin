/datum/enterprise_check/host_panel
	name = "Host panel: tavern levels of the round's players and direct edits"
	name_ru = "Панель хоста: уровни таверны у игроков раунда и прямые правки"
	var/player_key = "enterprisecheckhost"

/datum/enterprise_check/host_panel/conduct()
	forget_player()
	GLOB.player_details[player_key] = new /datum/player_details(player_key)
	var/datum/enterprise_host_panel/panel = new
	var/mob/living/carbon/human/host = stage.hire(null, enterprise.ledgers[1])
	CHECK_THAT(!is_enterprise_host(null) && !is_enterprise_host(host.client), "Someone without the host rank is taken for the host")
	CHECK_THAT(!use_at_once(panel, host, "set_level", list("ckey" = player_key, "house" = enterprise.name, "level" = 2)), "The panel obeys someone who is not the host")
	CHECK_SAME(get_saved()["earned"], 0, "The earnings after an edit by someone who is not the host")
	check_view(panel, host)
	check_edits(panel, host)
	check_owner(panel, host)
	qdel(panel)
	forget_player()

/datum/enterprise_check/host_panel/proc/check_view(datum/enterprise_host_panel/panel, mob/living/carbon/human/host)
	var/list/static_data = json_decode(json_encode(panel.ui_static_data(host)))
	var/list/house = find_by_id(static_data["houses"], enterprise.name)
	CHECK_NEEDED(house, "The panel does not list the house")
	CHECK_SAME(length(house["thresholds"]), length(enterprise.prestige_thresholds) + 1, "The levels the panel offers")
	CHECK_SAME(length(static_data["grades"]), ENTERPRISE_MAX_LEVEL - ENTERPRISE_LEVEL_IRON + 1, "The saved upgrades the panel offers")
	var/list/row = read_row(panel, host)
	CHECK_NEEDED(row, "The panel does not list a player of the round")
	CHECK_SAME(row["level"], 0, "The level of a player who never kept a tavern")
	CHECK_SAME(row["earned"], 0, "The earnings of a player who never kept a tavern")
	CHECK_THAT(!row["owner"], "A player who keeps no tavern is shown as its keeper")
	CHECK_THAT(!fexists(get_save_path()), "Looking at a player writes a save for them")

/datum/enterprise_check/host_panel/proc/check_edits(datum/enterprise_host_panel/panel, mob/living/carbon/human/host)
	CHECK_THAT(edit(panel, host, "set_level", list("level" = 2)), "The host cannot set the level")
	CHECK_SAME(get_saved()["earned"], enterprise.prestige_thresholds[2], "The earnings after the level was set to 2")
	CHECK_THAT(length(GLOB.admin_log) && findtext(GLOB.admin_log[length(GLOB.admin_log)], "prestige of [player_key]: level 0 -> 2"), "The edit is not in the admin log")
	var/list/row = read_row(panel, host)
	CHECK_SAME(row?["level"], 2, "The level the panel shows after the edit")
	CHECK_THAT(!edit(panel, host, "set_level", list("level" = 2)), "The level the player already has is set again")
	CHECK_THAT(edit(panel, host, "set_earned", list("value" = 100)), "The host cannot set the earnings")
	CHECK_THAT(!edit(panel, host, "set_earned", list("value" = 200), FALSE), "An edit goes through twice within two seconds")
	CHECK_SAME(get_saved()["earned"], 100, "The earnings after a second quick edit")
	var/logged = length(GLOB.admin_log)
	CHECK_THAT(!edit(panel, host, "set_earned", list("value" = "a lot")), "The earnings are set to words")
	CHECK_SAME(length(GLOB.admin_log), logged, "Lines in the admin log after a refused edit")
	CHECK_THAT(edit(panel, host, "set_earned", list("value" = 1e12)), "The host cannot set huge earnings")
	CHECK_SAME(get_saved()["earned"], panel.ui_static_data(host)["earned_max"], "Huge earnings are not cut to the limit")
	CHECK_THAT(edit(panel, host, "set_earned", list("value" = -50)), "The host cannot set negative earnings")
	CHECK_SAME(get_saved()["earned"], 0, "Negative earnings are not cut to zero")
	CHECK_THAT(edit(panel, host, "toggle_grade", list("grade" = ENTERPRISE_LEVEL_IRON)), "The host cannot give a saved upgrade")
	CHECK_THAT(ENTERPRISE_LEVEL_IRON in get_saved()["grades"], "The saved upgrade is not in the save")
	CHECK_THAT(edit(panel, host, "toggle_grade", list("grade" = ENTERPRISE_LEVEL_IRON)), "The host cannot take a saved upgrade away")
	CHECK_THAT(!(ENTERPRISE_LEVEL_IRON in get_saved()["grades"]), "The taken upgrade stays in the save")
	CHECK_THAT(!edit(panel, host, "toggle_grade", list("grade" = ENTERPRISE_LEVEL_WOOD)), "A level that is no saved upgrade is given")
	CHECK_THAT(!edit(panel, host, "set_level", list("level" = length(enterprise.prestige_thresholds) + 1)), "A level above the highest is set")
	CHECK_THAT(!edit(panel, host, "set_level", list("level" = 1.5)), "A broken level is set")
	CHECK_THAT(!edit(panel, host, "set_level", list("ckey" = "enterprisechecknobody", "level" = 1)), "A player who never joined the round is edited")
	CHECK_THAT(!edit(panel, host, "set_level", list("ckey" = 1, "level" = 1)), "A number is taken for a player")
	CHECK_THAT(!edit(panel, host, "set_level", list("house" = "nowhere", "level" = 1)), "An unknown house is edited")
	CHECK_THAT(!edit(panel, host, "nonsense"), "The panel takes an unknown action")
	CHECK_THAT(edit(panel, host, "refresh"), "The panel cannot be refreshed")
	CHECK_SAME(get_saved()["earned"], 0, "The earnings after the refused edits")

/datum/enterprise_check/host_panel/proc/check_owner(datum/enterprise_host_panel/panel, mob/living/carbon/human/host)
	var/old_ckey = enterprise.owner_ckey
	var/old_earned = enterprise.owner_earned
	var/list/old_grades = enterprise.owner_grades
	enterprise.owner_ckey = player_key
	CHECK_THAT(edit(panel, host, "set_level", list("level" = 1)), "The host cannot set the level of the keeper on duty")
	CHECK_SAME(enterprise.owner_level, 1, "The level of the keeper on duty after the edit")
	CHECK_SAME(enterprise.owner_earned, enterprise.prestige_thresholds[1], "The earnings of the keeper on duty after the edit")
	CHECK_THAT(edit(panel, host, "toggle_grade", list("grade" = ENTERPRISE_LEVEL_SILVER)), "The host cannot give the keeper on duty a saved upgrade")
	CHECK_THAT(ENTERPRISE_LEVEL_SILVER in enterprise.owner_grades, "The keeper on duty did not get the saved upgrade")
	var/list/row = read_row(panel, host)
	CHECK_THAT(row?["owner"], "The panel does not mark the keeper on duty")
	enterprise.owner_ckey = old_ckey
	enterprise.owner_earned = old_earned
	enterprise.owner_grades = old_grades
	enterprise.set_owner_level(owner_level)

/datum/enterprise_check/host_panel/proc/edit(datum/enterprise_host_panel/panel, mob/user, action, list/params, fresh = TRUE)
	if(fresh)
		panel.pressed -= user.ckey
	var/list/full = list("ckey" = player_key, "house" = enterprise.name)
	for(var/key in params)
		full[key] = params[key]
	return panel.host_act(user, action, full)

/datum/enterprise_check/host_panel/proc/read_row(datum/enterprise_host_panel/panel, mob/user)
	var/list/data = read_window(panel, user)
	for(var/list/player as anything in data["players"])
		if(player["ckey"] == player_key)
			return find_by_id(player["houses"], enterprise.name)
	return null

/datum/enterprise_check/host_panel/proc/find_by_id(list/entries, id)
	for(var/list/entry as anything in entries)
		if(entry["id"] == id)
			return entry
	return null

/datum/enterprise_check/host_panel/proc/get_saved()
	return enterprise.peek_prestige(player_key)

/datum/enterprise_check/host_panel/proc/get_save_path()
	return "data/player_saves/[copytext(player_key, 1, 2)]/[player_key]/persistent_data/enterprises.sav"

/datum/enterprise_check/host_panel/proc/forget_player()
	GLOB.player_details -= player_key
	var/datum/save_manager/manager = GLOB.player_save_managers[player_key]
	if(manager)
		GLOB.player_save_managers -= player_key
		manager.auto_save = FALSE
	fdel("data/player_saves/[copytext(player_key, 1, 2)]/[player_key]/")

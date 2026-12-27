#define ENTERPRISE_HOST_EARNED_MAX 10000000

GLOBAL_DATUM_INIT(enterprise_host_state, /datum/ui_state/enterprise_host, new)
GLOBAL_PROTECT(enterprise_host_state)
GLOBAL_DATUM(enterprise_host_panel, /datum/enterprise_host_panel)
GLOBAL_PROTECT(enterprise_host_panel)

/proc/is_enterprise_host(client/user)
	var/datum/admin_rank/rank = user?.holder?.rank
	return !!rank && (rank.can_edit_rights & R_EVERYTHING) == R_EVERYTHING

/proc/message_enterprise_hosts(text)
	var/message = span_admin("[span_prefix("HOST LOG: ")]<span class=\"message linkify\">[text]</span>")
	for(var/client/admin in GLOB.admins)
		if(is_enterprise_host(admin))
			to_chat(admin, message)

/client/add_admin_verbs()
	. = ..()
	if(is_enterprise_host(src))
		add_verb(src, /client/proc/enterprise_host_panel)

/client/remove_admin_verbs()
	. = ..()
	remove_verb(src, /client/proc/enterprise_host_panel)

/client/proc/enterprise_host_panel()
	set name = "Tavern Prestige"
	set category = "Admin"
	if(!is_enterprise_host(src))
		return
	if(!GLOB.enterprise_host_panel)
		GLOB.enterprise_host_panel = new
	GLOB.enterprise_host_panel.open(mob)

/datum/ui_state/enterprise_host/can_use_topic(src_object, mob/user)
	return is_enterprise_host(user?.client) ? UI_INTERACTIVE : UI_CLOSE

/datum/enterprise/proc/get_host_data(ckey)
	var/list/saved = peek_prestige(ckey)
	var/earned = isnum(saved["earned"]) ? saved["earned"] : 0
	var/owner = owner_ckey == ckey
	return list(
		"id" = name,
		"earned" = earned,
		"level" = get_prestige_level(earned),
		"grades" = saved["grades"],
		"owner" = owner,
		"round" = owner ? earned_round : 0,
	)

/datum/enterprise/proc/set_host_prestige(ckey, earned, list/grades)
	if(!save_prestige(ckey, earned, grades))
		return FALSE
	if(owner_ckey != ckey)
		return TRUE
	owner_earned = earned
	owner_grades = grades.Copy()
	var/reached = get_prestige_level(earned)
	set_owner_level(owner_level > keeper_level ? max(owner_level, reached) : reached, reached)
	SStgui.update_uis(src)
	return TRUE

/datum/enterprise_host_panel
	var/list/pressed = list()

/datum/enterprise_host_panel/proc/open(mob/user)
	ui_interact(user)
	note(user, "opened the tavern prestige panel.")

/datum/enterprise_host_panel/ui_state(mob/user)
	return GLOB.enterprise_host_state

/datum/enterprise_host_panel/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "EnterpriseHost")
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/enterprise_host_panel/ui_static_data(mob/user)
	var/list/houses = list()
	for(var/datum/enterprise/enterprise as anything in get_houses())
		houses += list(list(
			"id" = enterprise.name,
			"thresholds" = list(0) + enterprise.prestige_thresholds,
		))
	return list(
		"language" = get_preferred_ui_language(user),
		"houses" = houses,
		"grades" = get_grade_levels(),
		"earned_max" = ENTERPRISE_HOST_EARNED_MAX,
	)

/datum/enterprise_host_panel/ui_data(mob/user)
	var/list/datum/enterprise/houses = get_houses()
	var/list/players = list()
	for(var/ckey in get_ckeys())
		players += list(get_player_data(ckey, houses))
	return list("players" = players)

/datum/enterprise_host_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!is_enterprise_host(ui.user?.client))
		return FALSE
	return host_act(ui.user, action, params)

/datum/enterprise_host_panel/proc/host_act(mob/user, action, list/params)
	if(action == "refresh")
		return press(user, action)
	var/ckey = params["ckey"]
	var/datum/enterprise/enterprise = find_house(params["house"])
	if(!istext(ckey) || !GLOB.player_details[ckey] || !enterprise || !press(user, "[action] [ckey] [enterprise.name]"))
		return FALSE
	var/list/saved = enterprise.peek_prestige(ckey)
	var/earned = isnum(saved["earned"]) ? saved["earned"] : 0
	switch(action)
		if("set_earned")
			var/value = params["value"]
			if(!isnum(value))
				return FALSE
			return set_earned(user, enterprise, ckey, earned, clamp(round(value), 0, ENTERPRISE_HOST_EARNED_MAX), saved["grades"])
		if("set_level")
			var/level = params["level"]
			if(!isnum(level) || level != round(level) || level < 0 || level > length(enterprise.prestige_thresholds) || level == enterprise.get_prestige_level(earned))
				return FALSE
			return set_earned(user, enterprise, ckey, earned, level ? enterprise.prestige_thresholds[level] : 0, saved["grades"])
		if("toggle_grade")
			return toggle_grade(user, enterprise, ckey, earned, saved["grades"], params["grade"])
	return FALSE

/datum/enterprise_host_panel/proc/set_earned(mob/user, datum/enterprise/enterprise, ckey, earned, value, list/grades)
	if(value == earned || !enterprise.set_host_prestige(ckey, value, grades))
		return FALSE
	note(user, "set the [enterprise.name] prestige of [ckey]: level [enterprise.get_prestige_level(earned)] -> [enterprise.get_prestige_level(value)], earned [earned] -> [value].")
	return TRUE

/datum/enterprise_host_panel/proc/toggle_grade(mob/user, datum/enterprise/enterprise, ckey, earned, list/grades, grade)
	if(!isnum(grade) || !(grade in get_grade_levels()))
		return FALSE
	var/had = (grade in grades)
	if(had)
		grades -= grade
	else
		grades += grade
	if(!enterprise.set_host_prestige(ckey, earned, sortList(grades, GLOBAL_PROC_REF(cmp_numeric_asc))))
		return FALSE
	note(user, "[had ? "removed" : "added"] the saved [enterprise.name] upgrade of level [grade] [had ? "from" : "to"] [ckey].")
	return TRUE

/datum/enterprise_host_panel/proc/note(mob/user, text)
	log_admin("[key_name(user)] [text]")
	message_enterprise_hosts("[key_name_admin(user)] [text]")

/datum/enterprise_host_panel/proc/press(mob/user, action)
	var/who = user?.ckey
	if(!who)
		return TRUE
	var/list/times = pressed[who]
	if(!times)
		times = list()
		pressed[who] = times
	if(world.time < times[action])
		return FALSE
	times[action] = world.time + ENTERPRISE_PRESS_COOLDOWN
	return TRUE

/datum/enterprise_host_panel/proc/get_houses()
	var/list/datum/enterprise/houses = list()
	for(var/enterprise_type in SSenterprises.enterprises)
		var/datum/enterprise/enterprise = SSenterprises.enterprises[enterprise_type]
		if(!QDELETED(enterprise))
			houses += enterprise
	return houses

/datum/enterprise_host_panel/proc/find_house(id)
	for(var/datum/enterprise/enterprise as anything in get_houses())
		if(enterprise.name == id)
			return enterprise
	return null

/datum/enterprise_host_panel/proc/get_grade_levels()
	var/list/levels = list()
	for(var/level in ENTERPRISE_LEVEL_IRON to ENTERPRISE_MAX_LEVEL)
		levels += level
	return levels

/datum/enterprise_host_panel/proc/get_ckeys()
	var/list/online = list()
	var/list/offline = list()
	for(var/ckey in GLOB.player_details)
		if(GLOB.directory[ckey])
			online += ckey
		else
			offline += ckey
	return sortList(online) + sortList(offline)

/datum/enterprise_host_panel/proc/get_player_data(ckey, list/datum/enterprise/houses)
	var/client/player = GLOB.directory[ckey]
	var/list/house_data = list()
	for(var/datum/enterprise/enterprise as anything in houses)
		house_data += list(enterprise.get_host_data(ckey))
	return list(
		"ckey" = ckey,
		"key" = player?.key || ckey,
		"online" = !!player,
		"name" = get_character_name(player, GLOB.player_details[ckey]),
		"houses" = house_data,
	)

/datum/enterprise_host_panel/proc/get_character_name(client/player, datum/player_details/details)
	var/mob/living/body = player?.mob
	if(istype(body) && body.real_name)
		return body.real_name
	var/list/names = details?.played_names
	return length(names) ? names[length(names)] : ""

#undef ENTERPRISE_HOST_EARNED_MAX

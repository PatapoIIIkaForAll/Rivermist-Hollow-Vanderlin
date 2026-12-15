/datum/enterprise
	var/list/kitchen_buffs = list(
		/datum/status_effect/buff/enterprise_kitchen,
		/datum/status_effect/buff/enterprise_kitchen/iron,
		/datum/status_effect/buff/enterprise_kitchen/silver,
		/datum/status_effect/buff/enterprise_kitchen/gold,
	)
	var/list/kitchen_stats = list(
		"Constitution +1, Endurance +1",
		"Constitution +2, Endurance +2",
		"Constitution +2, Endurance +2, and Strength +1 at a table in the hall",
		"Constitution +2, Endurance +2, and Strength +1 and Fortune +1 at a table in the hall",
	)
	var/list/kitchen_stats_ru = list(
		"Стойкость +1, Воля +1",
		"Стойкость +2, Воля +2",
		"Стойкость +2, Воля +2, а за столом в зале ещё Сила +1",
		"Стойкость +2, Воля +2, а за столом в зале ещё Сила +1 и Удача +1",
	)

/datum/enterprise_room_template/kitchen/get_effect(datum/enterprise_room/room, level, russian)
	var/datum/enterprise/enterprise = room.enterprise
	if(level > ENTERPRISE_MAX_LEVEL)
		return null
	if(level < ENTERPRISE_LEVEL_WOOD)
		return russian ? "Кухня без отделки: еда за столом ничего сверх сытости не даёт." : "A bare kitchen: a meal at a table gives nothing beyond a full belly."
	var/minutes = round(ENTERPRISE_KITCHEN_BUFF_TIME / (1 MINUTES))
	var/stats = enterprise.get_level_value(russian ? enterprise.kitchen_stats_ru : enterprise.kitchen_stats, level)
	return russian \
		? "Кто ест сидя за столом в заведении, на [minutes] минут получает: [stats]." \
		: "Whoever eats seated at a table here gets for [minutes] minutes: [stats]."

/datum/enterprise_room_template/kitchen/on_house_meal(datum/enterprise_room/room, mob/living/eater, datum/enterprise_seating/seating)
	if(room.level < ENTERPRISE_LEVEL_WOOD || !eater.mind?.key)
		return FALSE
	var/datum/enterprise/enterprise = room.enterprise
	enterprise.check_rooms(room.get_members())
	if(!room.is_in_order())
		return FALSE
	var/tier = seating.room?.template?.seats_patrons ? room.level : min(room.level, ENTERPRISE_LEVEL_IRON)
	return enterprise.give_kitchen_buff(eater, tier)

/datum/enterprise/proc/give_kitchen_buff(mob/living/eater, tier)
	var/buff_type = get_level_value(kitchen_buffs, tier)
	if(!buff_type)
		return FALSE
	var/datum/status_effect/present = eater.has_status_effect(buff_type)
	var/present_tier = present ? kitchen_buffs.Find(present.type) : 0
	if(present_tier > tier)
		return FALSE
	if(present_tier && present_tier < tier)
		eater.remove_status_effect(buff_type)
	eater.apply_status_effect(buff_type)
	return TRUE

/datum/status_effect/buff/enterprise_kitchen
	tick_interval = STATUS_EFFECT_NO_TICK
	id = "enterprise_kitchen"
	alert_type = /atom/movable/screen/alert/status_effect/buff/enterprise_kitchen
	effectedstats = list(STAT_CONSTITUTION = 1, STAT_ENDURANCE = 1)
	duration = ENTERPRISE_KITCHEN_BUFF_TIME

/datum/status_effect/buff/enterprise_kitchen/iron
	effectedstats = list(STAT_CONSTITUTION = 2, STAT_ENDURANCE = 2)

/datum/status_effect/buff/enterprise_kitchen/silver
	effectedstats = list(STAT_STRENGTH = 1, STAT_CONSTITUTION = 2, STAT_ENDURANCE = 2)

/datum/status_effect/buff/enterprise_kitchen/gold
	effectedstats = list(STAT_STRENGTH = 1, STAT_CONSTITUTION = 2, STAT_ENDURANCE = 2, STAT_FORTUNE = 1)

/atom/movable/screen/alert/status_effect/buff/enterprise_kitchen
	name = "Tavern Fare"
	desc = span_nicegreen("A meal at a proper table keeps me going.")
	icon_state = "foodbuff"

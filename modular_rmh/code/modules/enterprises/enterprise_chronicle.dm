#define ENTERPRISE_DAY_LENGTH (24 HOURS)

/datum/enterprise
	var/list/chronicle = list()
	var/chronicle_seq = 0

/datum/enterprise/proc/note_chronicle(kind, list/fields)
	var/list/entry = list(
		"id" = ++chronicle_seq,
		"kind" = kind,
		"time" = station_time_timestamp("hh:mm"),
	)
	if(length(fields))
		entry += fields
	chronicle.Insert(1, list(entry))
	if(length(chronicle) > ENTERPRISE_CHRONICLE_MAX)
		chronicle.Cut(ENTERPRISE_CHRONICLE_MAX + 1)

/datum/enterprise/proc/note_room_chronicle(kind, datum/enterprise_room/room, list/fields)
	var/datum/enterprise_room/head = room?.get_leader()
	if(!head)
		return
	var/list/room_fields = list(
		"room" = head.uid,
		"room_name" = head.name,
		"purpose" = head.template?.id,
		"grouped" = length(head.get_members()) > 1,
	)
	if(length(fields))
		room_fields += fields
	note_chronicle(kind, room_fields)

/datum/enterprise_room/proc/get_team_damaged()
	var/total = 0
	for(var/datum/enterprise_room/member as anything in get_members())
		total += member.damaged
	return total

/datum/enterprise/proc/get_day_data()
	var/list/starts = list(
		"dawn" = SSnightshift.nightshift_dawn_start,
		"day" = SSnightshift.nightshift_day_start,
		"dusk" = SSnightshift.nightshift_dusk_start,
		"night" = SSnightshift.nightshift_start_time,
	)
	var/static/list/following = list(
		"dawn" = "day",
		"day" = "dusk",
		"dusk" = "night",
		"night" = "dawn",
	)
	var/part = GLOB.tod
	if(!istext(part) || !(part in starts))
		return null
	var/next = following[part]
	var/left = starts[next] - station_time()
	if(left < 0)
		left += ENTERPRISE_DAY_LENGTH
	var/rate = SSticker.station_time_rate_multiplier
	return list(
		"part" = part,
		"next" = next,
		"left" = rate > 0 ? round(left / rate) : null,
	)

/datum/enterprise/proc/get_level_perks()
	var/list/perks = list()
	for(var/level in 0 to owner_level)
		perks += list(list(
			"id" = level,
			"threshold" = level ? prestige_thresholds[level] : 0,
			"player_limit" = get_player_limit(level),
			"rent_share" = get_patron_rent_percent(level),
			"eviction" = get_eviction_time(level),
			"menu_places" = get_menu_places(level),
			"whim_chance" = get_whim_chance(level),
			"order_tier" = get_order_max_tier(level),
			"order_wait" = get_order_wait(level),
			"bar_wait" = get_bar_wait(level),
			"morning_chance" = get_order_morning_chance(level),
			"leave_chance" = get_order_leave_chance(level),
			"water" = level >= ENTERPRISE_HOUSE_WATER_LEVEL,
		))
	return perks

/datum/enterprise/proc/get_guest_kinds_data()
	var/renown = get_renown()
	var/list/kinds = list()
	for(var/mob/living/simple_animal/enterprise_patron/patron_type as anything in guest_kinds)
		var/weight = get_guest_weight(patron_type, renown)
		if(weight <= 0)
			continue
		kinds += list(list(
			"id" = initial(patron_type.guest_kind),
			"status" = initial(patron_type.guest_status),
			"weight" = weight,
		))
	return kinds

/datum/enterprise/proc/get_lodging_data()
	var/total = 0
	var/taken = 0
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		if(!room.template?.lodges_patrons)
			continue
		total++
		if(room.get_patron())
			taken++
	return list(
		"rooms" = total,
		"taken" = taken,
		"cap" = round(total / 2),
	)

#undef ENTERPRISE_DAY_LENGTH

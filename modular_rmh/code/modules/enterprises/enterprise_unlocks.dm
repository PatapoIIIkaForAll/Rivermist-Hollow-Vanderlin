/datum/enterprise
	var/list/feature_levels = list()
	var/list/department_features = list(
		ENTERPRISE_MENU_KITCHEN = ENTERPRISE_FEATURE_KITCHEN,
	)
	var/list/page_features = list(
		"commissions" = ENTERPRISE_FEATURE_COMMISSIONS,
	)

/datum/enterprise/tavern
	feature_levels = list(
		ENTERPRISE_FEATURE_KITCHEN = 1,
		ENTERPRISE_FEATURE_COMMISSIONS = 1,
		ENTERPRISE_FEATURE_GRADES = 1,
		ENTERPRISE_FEATURE_STORES = 2,
		ENTERPRISE_FEATURE_MOOD = 2,
		ENTERPRISE_FEATURE_TROUBLE = 3,
		ENTERPRISE_FEATURE_GOLD = 4,
	)

/datum/enterprise/proc/has_feature(feature, level = owner_level)
	return !feature || level >= feature_levels[feature]

/datum/enterprise/proc/has_department(department)
	return has_feature(department_features[department])

/datum/enterprise/proc/get_departments(list/wanted)
	var/list/departments = list()
	for(var/department in wanted)
		if(has_department(department))
			departments += department
	return departments

/datum/enterprise/proc/get_pages(mob/user)
	var/list/pages = is_owner(user) ? ledger_pages.Copy() : ledger_pages - owner_pages
	for(var/page in page_features)
		if(!has_feature(page_features[page]))
			pages -= page
	return pages

/datum/enterprise/proc/get_features_data()
	var/list/features = list()
	for(var/feature in feature_levels)
		if(has_feature(feature))
			features += feature
	return features

/datum/enterprise/proc/get_max_room_level(level = owner_level)
	return has_feature(ENTERPRISE_FEATURE_GOLD, level) ? ENTERPRISE_MAX_LEVEL : ENTERPRISE_MAX_LEVEL - 1

/datum/enterprise/proc/can_upgrade_to(level)
	return level <= get_max_room_level()

/datum/enterprise/proc/can_carry_grade(level)
	return has_feature(ENTERPRISE_FEATURE_GRADES, keeper_level) && level <= min(keeper_level + 1, get_max_room_level(keeper_level))

/datum/enterprise/proc/set_owner_level(level, own_level = level)
	level = clamp(round(level), 0, length(prestige_thresholds))
	own_level = clamp(round(own_level), 0, level)
	if(own_level != keeper_level)
		keeper_level = own_level
		player_money = 0
		note_totals()
	if(level == owner_level)
		return FALSE
	owner_level = level
	trim_menu()
	schedule_evictions()
	for(var/datum/enterprise_room/room as anything in rooms)
		room.template?.on_survey(room)
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		if(shift.active && !has_feature(shift.feature))
			shift.close()
	for(var/datum/enterprise_hand/hand as anything in hands.Copy())
		if(has_feature(hand.feature))
			continue
		if(hand.applicant)
			qdel(hand)
		else
			hand.stop_work()
	applicants_day = -1
	commissions_day = -1
	update_static_data_for_all_viewers()
	push_room_windows()
	return TRUE

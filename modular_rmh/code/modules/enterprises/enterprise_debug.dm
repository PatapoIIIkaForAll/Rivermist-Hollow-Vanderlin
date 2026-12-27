#ifdef TAVERN_TEST
/datum/enterprise/proc/get_debug_data(mob/user)
	var/list/kinds = list()
	for(var/mob/living/simple_animal/enterprise_patron/patron_type as anything in typesof(/mob/living/simple_animal/enterprise_patron))
		kinds += initial(patron_type.name)
	return list(
		"bank" = get_bank_balance(user),
		"owner_level" = owner_level,
		"max_owner_level" = length(prestige_thresholds),
		"max_room_level" = ENTERPRISE_MAX_LEVEL,
		"patrons" = length(patrons),
		"patron_kinds" = kinds,
	)

/datum/enterprise/proc/debug_trouble(kind)
	if(kind == "brawl")
		return !!start_brawl(patrons)
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		switch(kind)
			if("drunk")
				patron.drunkenness = ENTERPRISE_DRUNK
			if("rowdy")
				patron.rowdy = TRUE
			if("thief")
				patron.light_fingered = TRUE
			else
				return FALSE
		patron.next_prank = 0
	calm_until = 0
	return length(patrons) > 0

/datum/enterprise/proc/debug_act(action, list/params, mob/user)
	switch(action)
		if("debug_set")
			var/value = params["value"]
			if(!isnum(value))
				return FALSE
			value = max(round(value), 0)
			switch(params["field"])
				if("book")
					book_balance = value
				if("bank")
					SStreasury.bank_accounts[SStreasury.resolve_bank_account_key(user)] = value
				if("earned_today")
					earned_today = value
				if("earned_round")
					earned_round = value
					write_journal()
				if("players")
					player_money = value
				if("debt")
					takeover_debt = value
				if("owner_level")
					set_owner_level(value)
				else
					return FALSE
			return TRUE
		if("debug_grant")
			if(grant_owner_rooms(owner_level))
				redraw()
			return FALSE
		if("debug_sell")
			return owner_ckey && sell_house(get_owner())
		if("debug_room_level")
			var/level = params["level"]
			var/room_id = params["room"]
			if(!isnum(level))
				return FALSE
			var/list/datum/enterprise_room/changed = rooms
			if(room_id)
				var/datum/enterprise_room/room = get_room_by_id(room_id)
				if(!room)
					return FALSE
				changed = room.get_members()
			for(var/datum/enterprise_room/target as anything in changed)
				target.set_level(level)
			redraw()
			return FALSE
		if("debug_patron")
			var/list/patron_types = typesof(/mob/living/simple_animal/enterprise_patron)
			var/kind = params["kind"]
			if(!isnum(kind) || kind != round(kind) || kind < 1 || kind > length(patron_types))
				return FALSE
			if(!summon_patron(patron_types[kind], get_exit_turf(user) || get_turf(user)))
				return FALSE
			return TRUE
		if("debug_mood")
			var/amount = params["amount"]
			if(!isnum(amount) || !length(patrons))
				return FALSE
			for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
				patron.change_mood(SIGN(amount))
			return TRUE
		if("debug_trouble")
			return debug_trouble(params["kind"])
		if("debug_shift_rest")
			for(var/id in shifts)
				var/datum/enterprise_shift/shift = shifts[id]
				shift.worked_day = -1
			return TRUE
		if("debug_hands")
			var/energy = params["energy"]
			if(!isnum(energy) || !length(hands))
				return FALSE
			for(var/datum/enterprise_hand/hand as anything in hands)
				hand.energy = clamp(round(energy), 0, ENTERPRISE_HAND_ENERGY)
				hand.energy_at = world.time
			return TRUE
		if("debug_clear_patrons")
			for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons.Copy())
				patron.leave()
			update_static_data_for_all_viewers()
			return FALSE
		if("debug_new_day")
			new_day()
			if(!morning_guest_kind)
				admit_morning_guest()
			return FALSE
		if("debug_evening")
			collect_rent()
			return FALSE
		if("debug_night")
			pay_day()
			clear_unpaid()
			return FALSE
		if("debug_orders")
			call_lodgers_to_order(100)
			return FALSE
		if("debug_tired")
			var/mob/living/carbon/human/sleeper = user
			if(!istype(sleeper))
				return FALSE
			sleeper.apply_status_effect(/datum/status_effect/debuff/sleepytime)
			return FALSE
	return null
#endif

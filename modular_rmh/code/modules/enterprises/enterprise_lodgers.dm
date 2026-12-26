/datum/enterprise
	var/list/mob/living/simple_animal/enterprise_patron/patrons = list()
	var/list/exit_doors
	var/list/datum/weakref/key_vendors

/datum/enterprise/proc/get_key_room(obj/item/key/key)
	for(var/lock_id in key.get_access())
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		if(room)
			return room
	return null

/datum/enterprise/proc/track_key(obj/item/key/key)
	var/list/access = key.get_access()
	if(!length(access))
		return FALSE
	var/list/own = get_own_lock_ids()
	if(!length((access & own) - staff_lock_ids))
		return FALSE
	RegisterSignal(key, COMSIG_ITEM_EQUIPPED, PROC_REF(on_key_equipped), override = TRUE)
	return TRUE

/datum/enterprise/proc/on_key_equipped(obj/item/key/key, mob/equipper, slot)
	SIGNAL_HANDLER
	if(!ishuman(equipper))
		return
	var/datum/enterprise_room/room = get_key_room(key)
	if(!room)
		return
	if(is_staff(equipper) && !room.is_tenant(equipper))
		room.hand_in(key, equipper)
		return
	room.let_to(equipper, key)

/datum/enterprise/proc/get_key_vendors()
	var/list/obj/structure/fake_machine/vendor/found = list()
	for(var/datum/weakref/vendor_ref as anything in key_vendors)
		var/obj/structure/fake_machine/vendor/vendor = vendor_ref.resolve()
		if(!QDELETED(vendor))
			found += vendor
	if(length(found))
		return found
	key_vendors = list()
	for(var/datum/enterprise_floor/floor as anything in floors)
		for(var/turf/member as anything in floor?.turfs)
			for(var/obj/structure/fake_machine/vendor/vendor in member)
				found += vendor
				key_vendors += WEAKREF(vendor)
	return found

/datum/enterprise/proc/take_room_key(datum/enterprise_room/room, mob/living/simple_animal/enterprise_patron/holder)
	if(!room.lock_id)
		return null
	for(var/obj/structure/fake_machine/vendor/vendor as anything in get_key_vendors())
		for(var/obj/item/key/key in vendor.held_items)
			if(!(room.lock_id in key.get_access()))
				continue
			holder.key_entry = vendor.held_items[key]
			vendor.held_items -= key
			vendor.update_appearance(UPDATE_OVERLAYS)
			key.forceMove(holder)
			holder.room_key = key
			holder.key_vendor = WEAKREF(vendor)
			return key
	return null

/datum/enterprise/proc/get_time_away(mob/living/who)
	if(!who)
		return INFINITY
	if(audience.is_here(who))
		return 0
	return world.time - who.last_client_interact

/datum/enterprise/proc/get_eviction_time(level = owner_level)
	return eviction_times[clamp(level + 1, 1, length(eviction_times))]

/datum/enterprise/proc/get_patron_rent_percent(level = owner_level)
	return patron_rent_percents[clamp(level + 1, 1, length(patron_rent_percents))]

/datum/enterprise/proc/get_patron_rent(datum/enterprise_room/room)
	return round(get_rest_price(room) * get_patron_rent_percent() / 100)

/datum/enterprise/proc/check_tenants()
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		room.evict_when_due()

/datum/enterprise/proc/evict(datum/enterprise_room/room, unpaid = FALSE)
	var/mob/living/guest = room.get_tenant()
	var/inside = guest && get_room(guest) == room
	clear_out(room)
	if(guest)
		var/russian = get_preferred_ui_language(guest) == "ru"
		if(unpaid)
			to_chat(guest, span_boldwarning(russian \
				? "За комнату «[room.name]» нечем платить. Её освободили, а [inside ? "меня с вещами выставили" : "мои вещи вынесли"] за дверь." \
				: "There is nothing to pay for [room.name] with. It has been cleared, and [inside ? "I was put out the door with my things" : "my things were put out the door"]."))
		else
			to_chat(guest, span_warning(russian \
				? "Меня слишком долго не было: комнату «[room.name]» освободили, а вещи вынесли в коридор." \
				: "I have been away too long: [room.name] has been cleared, and my things were put out in the hallway."))
	log_game("[name]: [guest ? key_name(guest) : room.tenant_name] was put out of [room.name] for [unpaid ? "not paying" : "being away too long"]")
	room.end_tenancy()
	restock_key(room)

/datum/enterprise/proc/check_patrons()
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.leaves_at && world.time >= patron.leaves_at)
			patron.depart()

/datum/enterprise/proc/schedule_evictions()
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		room.schedule_eviction()

/mob/living/simple_animal/enterprise_patron/proc/leave_when_due()
	if(!leaves_at || leaves_at == INFINITY || QDELETED(src))
		return
	if(world.time < leaves_at)
		addtimer(CALLBACK(src, PROC_REF(leave_when_due)), leaves_at - world.time, TIMER_UNIQUE | TIMER_OVERRIDE)
		return
	depart()

/datum/enterprise/proc/collect_rent()
	var/total = 0
	var/from_players = 0
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		total += patron.get_rent_due()
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		if(!room.tenant_name)
			continue
		var/due = room.get_away_rent()
		if(!due)
			call_for_rent(room)
			continue
		var/mob/living/lodger = room.get_tenant()
		if(lodger && take_from_account(lodger, due))
			from_players += due
		else
			evict(room, TRUE)
	if(total + from_players)
		note_chronicle("rent", list("paid" = total + from_players))
	return earn(total + from_players, total + note_player_money(from_players))

/datum/enterprise/proc/get_night_due(datum/enterprise_room/room, mob/living/sleeper)
	return max(get_rest_price(room) - (night_fees[WEAKREF(sleeper)] || 0), 0)

/datum/enterprise/proc/can_pay_night(datum/enterprise_room/room)
	var/mob/living/lodger = room.get_tenant()
	return lodger && enterprise_bank_balance(lodger) >= get_night_due(room, lodger)

/datum/enterprise/proc/call_for_rent(datum/enterprise_room/room)
	room.rent_called = !can_pay_night(room)
	var/mob/living/lodger = room.get_tenant()
	if(!room.rent_called || !lodger)
		return
	var/due = get_night_due(room, lodger)
	var/balance = enterprise_bank_balance(lodger)
	to_chat(lodger, span_boldwarning(get_preferred_ui_language(lodger) == "ru" \
		? "Ночь в комнате «[room.name]» стоит [due], а у меня на счету [balance]. Не хватит к наступлению ночи — меня выставят за дверь." \
		: "The night in [room.name] costs [due], and my account holds [balance]. If it is not enough by nightfall, I will be put out the door."))

/datum/enterprise/proc/clear_unpaid()
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		if(!room.rent_called)
			continue
		room.rent_called = FALSE
		if(room.tenant_name && !can_pay_night(room))
			evict(room, TRUE)

/datum/enterprise_room/proc/get_tenant()
	var/mob/living/found = tenant?.resolve()
	return QDELETED(found) ? null : found

/datum/enterprise_room/proc/get_patron()
	var/mob/living/simple_animal/enterprise_patron/found = patron?.resolve()
	return QDELETED(found) ? null : found

/datum/enterprise_room/proc/get_occupant_name()
	var/mob/living/lodger = get_patron()
	return lodger ? lodger.name : tenant_name

/datum/enterprise_room/proc/is_tenant(mob/living/who)
	if(!tenant_name || !who)
		return FALSE
	var/mob/living/known = get_tenant()
	return known ? known == who : tenant_name == who.real_name

/datum/enterprise_room/proc/get_absence()
	return min(world.time - tenant_seen, enterprise.get_time_away(get_tenant()))

/datum/enterprise_room/proc/get_away_rent()
	if(enterprise.get_time_away(get_tenant()) < ENTERPRISE_TENANT_AWAY_TIME)
		return 0
	return round(enterprise.get_rest_price(src) * ENTERPRISE_TENANT_AWAY_SHARE / 100)

/datum/enterprise_room/proc/let_to(mob/living/guest, obj/item/key/key, bought = FALSE)
	if(is_tenant(guest))
		tenant = WEAKREF(guest)
		if(!length(get_keys()))
			add_key(key)
		return TRUE
	if(tenant_name)
		return FALSE
	var/russian = get_preferred_ui_language(guest) == "ru"
	if(get_patron())
		to_chat(guest, span_warning(russian ? "Комната «[name]» занята постояльцем." : "[name] is taken by a lodger."))
		return FALSE
	var/datum/enterprise_room/rented = enterprise.get_rented_room(guest)
	if(rented)
		to_chat(guest, span_warning(russian ? "У меня уже есть комната «[rented.name]»." : "I already have [rented.name]."))
		return FALSE
	tenant = WEAKREF(guest)
	tenant_name = guest.real_name
	tenant_since = world.time
	tenant_seen = world.time
	keys = list()
	keys_made = 0
	spare_day = -1
	add_key(key)
	if(!bought)
		var/list/rules = enterprise.get_room_rules(src, guest, russian)
		to_chat(guest, span_notice("[russian ? "Комната «[name]» теперь моя." : "[name] is mine now."] [rules.Join(" ")]"))
	schedule_eviction()
	enterprise.guests_changed()
	SStgui.update_uis(src)
	return TRUE

/datum/enterprise_room/proc/schedule_eviction()
	var/limit = enterprise.get_eviction_time()
	if(!tenant_name || !limit)
		return
	addtimer(CALLBACK(src, PROC_REF(evict_when_due)), max(limit - get_absence(), 1), TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/enterprise_room/proc/evict_when_due()
	var/limit = enterprise?.get_eviction_time()
	if(!tenant_name || !limit)
		return
	if(get_absence() < limit)
		schedule_eviction()
		return
	enterprise.evict(src)

/datum/enterprise_room/proc/end_tenancy()
	tenant = null
	tenant_name = null
	keys = list()
	keys_made = 0
	rent_called = FALSE
	tenant_since = 0
	tenant_seen = 0
	enterprise.guests_changed()
	SStgui.update_uis(src)

/datum/enterprise_room/proc/note_visit(mob/living/visitor)
	if(tenant && tenant.resolve() == visitor && !enterprise.get_time_away(visitor))
		tenant_seen = world.time
		schedule_eviction()

/datum/enterprise_room/proc/get_tenant_data()
	var/mob/living/simple_animal/enterprise_patron/lodger = get_patron()
	if(lodger)
		return list(
			"name" = lodger.name,
			"patron" = TRUE,
			"time_left" = max(patron_until - world.time, 0),
			"rent" = enterprise.get_patron_rent(src),
			"away" = null,
			"half" = FALSE,
			"needs" = lodger.requests,
			"keys" = null,
			"keys_max" = 0,
		)
	if(!tenant_name)
		return null
	var/limit = enterprise.get_eviction_time()
	var/away = enterprise.get_time_away(get_tenant())
	var/half = away >= ENTERPRISE_TENANT_AWAY_TIME
	return list(
		"name" = tenant_name,
		"patron" = FALSE,
		"time_left" = (limit && away) ? max(limit - get_absence(), 0) : null,
		"rent" = half ? get_away_rent() : enterprise.get_rest_price(src),
		"away" = (away && away != INFINITY) ? away : null,
		"half" = half,
		"needs" = list(),
		"keys" = length(get_keys()),
		"keys_max" = get_key_limit(),
	)

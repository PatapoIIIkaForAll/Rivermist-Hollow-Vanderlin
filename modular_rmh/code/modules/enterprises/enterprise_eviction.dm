GLOBAL_LIST_EMPTY(enterprise_carriages)

/obj/structure/train/carriage/not_train/Initialize(mapload)
	. = ..()
	GLOB.enterprise_carriages += src

/obj/structure/train/carriage/not_train/Destroy()
	GLOB.enterprise_carriages -= src
	return ..()

/proc/get_enterprise_carriage_spot()
	RETURN_TYPE(/turf)
	for(var/obj/structure/train/carriage/not_train/carriage as anything in GLOB.enterprise_carriages)
		var/turf/aim = locate(carriage.x, carriage.y - ENTERPRISE_CARRIAGE_STEPS, carriage.z)
		if(!aim)
			continue
		for(var/distance in 0 to ENTERPRISE_CARRIAGE_STEPS)
			for(var/turf/spot as anything in RANGE_TURFS(distance, aim))
				if(isopenturf(spot) && !isopenspace(spot) && !spot.is_blocked_turf(TRUE))
					return spot
	return null

/datum/enterprise
	var/list/eviction_notes = list()

/datum/enterprise/proc/evict(datum/enterprise_room/room, unpaid = FALSE)
	var/mob/living/carbon/human/guest = room.get_tenant()
	for(var/obj/item/key/key as anything in room.get_keys())
		crumble_key(room, key)
	var/list/note = list("room" = room.name, "unpaid" = unpaid)
	var/list/obj/item/things = room.get_loose_items()
	note["banked"] = pack_things(room, guest, things)
	var/turf/hallway = room.get_door_step()
	if(hallway)
		for(var/obj/item/left_behind as anything in things)
			room.carry_out(left_behind, hallway)
		note["left"] = length(things)
	empty_room(room, hallway)
	if(guest)
		tell_evicted(guest, note)
	log_game("[name]: [guest ? key_name(guest) : room.tenant_name] was put out of [room.name] for [unpaid ? "not paying" : "being away too long"]")
	room.end_tenancy()
	restock_key(room)

/datum/enterprise/proc/pack_things(datum/enterprise_room/room, mob/living/carbon/human/guest, list/obj/item/things)
	if(!ishuman(guest) || guest.stat == DEAD)
		return 0
	if(get_room(guest) == room && get_outer_body(guest) == guest)
		things -= dress(room, guest, things)
	var/list/obj/item/banked = bank_things(room, guest, things)
	things -= banked
	return length(banked)

/datum/enterprise/proc/empty_room(datum/enterprise_room/room, turf/hallway)
	var/mob/living/lodger = room.get_tenant()
	var/mob/living/lodger_body = lodger && get_outer_body(lodger)
	var/occupied = FALSE
	for(var/mob/living/person as anything in room.get_people())
		var/lives_here = person == lodger_body || room.is_tenant(person)
		if(person.stat == DEAD)
			if(lives_here)
				set_down(person, hallway)
			continue
		var/list/note = list("room" = room.name, "visitor" = TRUE)
		if(!audience.is_idle(person))
			occupied = TRUE
			note["stays"] = TRUE
		else if(lives_here || person.mind)
			note["carted"] = drive_off(person, hallway)
		else
			set_down(person, hallway)
		if(!lives_here && person.mind)
			tell_evicted(person, note)
	if(occupied)
		room.set_doors_locked(FALSE)

/datum/enterprise/proc/get_outer_body(mob/living/person)
	RETURN_TYPE(/mob/living)
	. = person
	for(var/atom/place = person.loc; place && !isturf(place); place = place.loc)
		if(isliving(place))
			. = place

/datum/enterprise/proc/get_movable_body(mob/living/carbon/human/person)
	RETURN_TYPE(/mob/living)
	if(istype(person.loc, /obj/effect/dummy/phased_mob))
		return null
	var/obj/effect/dummy/bush_disguise/disguise = person.loc
	if(istype(disguise))
		disguise._check_break_stealth()
	return get_outer_body(person)

/datum/enterprise_room/proc/get_people()
	var/list/mob/living/people = list()
	for(var/turf/member as anything in turfs)
		for(var/mob/living/carbon/human/person as anything in member.GetAllContents(/mob/living/carbon/human))
			var/mob/living/body = enterprise.get_movable_body(person)
			if(body)
				people |= body
	return people

/datum/enterprise/proc/set_down(mob/living/person, turf/place)
	if(!place)
		return FALSE
	person.buckled?.unbuckle_mob(person, TRUE)
	person.unbuckle_all_mobs(TRUE)
	person.stop_pulling()
	person.forceMove(place)
	return TRUE

/datum/enterprise/proc/drive_off(mob/living/person, turf/fallback)
	var/turf/spot = get_enterprise_carriage_spot()
	set_down(person, spot || fallback)
	person.apply_status_effect(/datum/status_effect/enterprise_absent, null, audience)
	return !!spot

/datum/enterprise/proc/dress(datum/enterprise_room/room, mob/living/carbon/human/guest, list/obj/item/things)
	var/static/list/wearables = list(
		/obj/item/clothing,
		/obj/item/storage,
		/obj/item/weapon,
		/obj/item/gun,
		/obj/item/ammo_holder,
	)
	var/list/obj/item/worn = list()
	for(var/kind in wearables)
		for(var/obj/item/thing as anything in things)
			if(!istype(thing, kind) || !is_plain_wear(thing))
				continue
			room.unhook(thing)
			if(put_on(guest, thing))
				worn += thing
	return worn

/datum/enterprise/proc/is_plain_wear(obj/item/thing)
	var/static/list/odd_wear = typecacheof(list(
		/obj/item/clothing/face/bdsm_gag,
		/obj/item/clothing/face/blindfold,
		/obj/item/clothing/neck/bellcollar,
		/obj/item/clothing/neck/highcollier/iron/renegadecollar,
		/obj/item/clothing/neck/leathercollar,
		/obj/item/clothing/neck/moonshackle_collar,
		/obj/item/clothing/neck/slave_collar,
		/obj/item/clothing/undies/chastity,
		/obj/item/clothing/undies/portalpanties,
	))
	return !is_type_in_typecache(thing, odd_wear) && !HAS_TRAIT(thing, TRAIT_NODROP) && !is_house_key(thing)

/datum/enterprise/proc/is_house_key(obj/item/thing)
	var/list/access = thing.get_access()
	return length(access) && length(access & get_own_lock_ids())

/datum/enterprise/proc/put_on(mob/living/carbon/human/guest, obj/item/thing)
	for(var/slot in thing.slot_equipment_priority || DEFAULT_SLOT_PRIORITY)
		if(slot == ITEM_SLOT_HANDS || slot == ITEM_SLOT_MOUTH)
			continue
		if(slot == ITEM_SLOT_SHOES && !(thing.slot_flags & ITEM_SLOT_SHOES))
			continue
		if(guest.equip_to_slot_if_possible(thing, slot, FALSE, TRUE, TRUE, TRUE))
			return TRUE
	return FALSE

/datum/component/rune_insured/enterprise_keeping/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_handed_out))

/datum/component/rune_insured/enterprise_keeping/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, COMSIG_MOVABLE_MOVED)

/datum/component/rune_insured/enterprise_keeping/proc/on_handed_out(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/enterprise/proc/bank_things(datum/enterprise_room/room, mob/living/carbon/human/guest, list/obj/item/things)
	var/list/obj/item/banked = list()
	if(!guest.mind)
		return banked
	var/datum/rune_insurance_record/record = get_rune_insurance_record(guest.mind)
	for(var/obj/item/thing as anything in things)
		if(!can_bank(thing))
			continue
		room?.unhook(thing)
		if(bank_thing(record, thing))
			banked += thing
	return banked

/datum/enterprise/proc/can_bank(obj/item/thing)
	for(var/atom/movable/part as anything in thing.GetAllContents())
		if(isliving(part) || istype(part, /obj/item/bodypart) || istype(part, /obj/item/organ))
			return FALSE
		var/obj/item/packed = part
		if(!istype(packed))
			continue
		if(!istype(packed, /obj/item/coin) && rune_insurance_refusal(packed))
			return FALSE
		if(is_house_key(packed))
			return FALSE
	return TRUE

/datum/enterprise/proc/bank_thing(datum/rune_insurance_record/record, obj/item/thing)
	var/datum/component/rune_insured/policy = thing.GetComponent(/datum/component/rune_insured)
	if(policy)
		return policy.record.vault_item(policy)
	thing.moveToNullspace()
	if(QDELETED(thing) || thing.loc)
		return FALSE
	policy = thing.AddComponent(/datum/component/rune_insured/enterprise_keeping, record, 0)
	policy.vaulted = TRUE
	return TRUE

/datum/enterprise/proc/describe_belongings(list/note, russian, whose_ru, whose, guess_ru, guess)
	var/door_ru = "у двери комнаты «[note["room"]]»"
	var/door = "by the door of [note["room"]]"
	if(note["banked"])
		if(note["left"])
			return russian \
				? "[whose_ru] вещи[guess_ru] в банке, а что туда не взяли, лежит [door_ru]." \
				: "[whose] things [guess] at the bank, and what it would not take lies [door]."
		return russian ? "[whose_ru] вещи[guess_ru] в банке." : "[whose] things [guess] at the bank."
	if(note["left"])
		return russian ? "[whose_ru] вещи[guess_ru] [door_ru]." : "[whose] things [guess] [door]."
	return null

/datum/enterprise/proc/describe_eviction(list/note, russian)
	var/room_name = note["room"]
	if(note["visitor"])
		if(note["stays"])
			return russian \
				? "Комнату «[room_name]» освободили, дверь не заперта." \
				: "[room_name] has been cleared, and the door is not locked."
		if(note["carted"])
			return russian \
				? "Комнату «[room_name]» освободили, и меня отвезли к повозке на дороге." \
				: "[room_name] has been cleared, and I was taken to the carriage on the road."
		return russian \
			? "Комнату «[room_name]» освободили, и меня выставили за дверь." \
			: "[room_name] has been cleared, and I was put out the door."
	var/list/lines = list()
	if(note["unpaid"])
		lines += russian ? "Вы не платили за постой, и вас выселили." : "You have not paid for your stay, and you have been put out."
		lines += describe_belongings(note, russian, "Ваши", "Your", "", "are")
	else
		lines += russian \
			? "Кажется, меня слишком долго не было в таверне. Думаю, меня уже выселили." \
			: "I seem to have been away from the tavern for too long. I think I have been moved out by now."
		lines += describe_belongings(note, russian, "Мои", "My", ", должно быть,", "must be")
	list_clear_nulls(lines)
	return lines.Join(" ")

/datum/enterprise/proc/tell_evicted(mob/living/guest, list/note)
	leave_word(guest, describe_eviction(note, FALSE), describe_eviction(note, TRUE))

/datum/enterprise/proc/leave_word(mob/living/who, english, russian)
	if(QDELETED(who))
		return
	if(audience.is_here(who))
		to_chat(who, span_boldwarning(get_preferred_ui_language(who) == "ru" ? russian : english))
		return
	var/datum/weakref/who_ref = WEAKREF(who)
	var/list/earlier = eviction_notes[who_ref]
	eviction_notes[who_ref] = earlier ? list("[earlier[1]] [english]", "[earlier[2]] [russian]") : list(english, russian)
	RegisterSignal(who, COMSIG_MOB_LOGIN, PROC_REF(on_evicted_login), override = TRUE)

/datum/enterprise/proc/on_evicted_login(mob/living/guest)
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(read_eviction_note), guest), ENTERPRISE_LOGIN_NOTE_DELAY, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/enterprise/proc/read_eviction_note(mob/living/guest)
	var/datum/weakref/guest_ref = WEAKREF(guest)
	var/list/note = guest_ref ? eviction_notes[guest_ref] : null
	if(!note || !audience.is_here(guest))
		return FALSE
	eviction_notes -= guest_ref
	UnregisterSignal(guest, COMSIG_MOB_LOGIN)
	leave_word(guest, note[1], note[2])
	return TRUE

/datum/enterprise
	var/list/debts = list()
	var/list/eviction_notes = list()

/datum/enterprise_room
	var/settled_day = -1
	var/nights_missed = 0

/datum/enterprise/proc/get_debt(mob/living/debtor)
	var/datum/weakref/debtor_ref = WEAKREF(debtor)
	return debtor_ref ? (debts[debtor_ref] || 0) : 0

/datum/enterprise/proc/get_empty_night_fee(datum/enterprise_room/room)
	return CEILING(get_rest_price(room) * ENTERPRISE_TENANT_SKIP_SHARE / 100, 1)

/datum/enterprise/proc/count_nights()
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		var/mob/living/lodger = room.get_tenant()
		if(lodger && room.settled_day != day_count)
			count_empty_night(room, lodger)

/datum/enterprise/proc/count_empty_night(datum/enterprise_room/room, mob/living/lodger)
	var/fee = get_empty_night_fee(room)
	debts[WEAKREF(lodger)] += fee
	if(get_room(lodger) == room)
		room.nights_missed = 0
	else if(get_time_away(lodger) < ENTERPRISE_TENANT_AWAY_TIME)
		room.nights_missed++
	var/limited = !!get_eviction_time()
	if(limited && room.nights_missed >= ENTERPRISE_TENANT_SKIP_NIGHTS)
		evict(room)
		return
	SStgui.update_uis(room)
	var/russian = get_preferred_ui_language(lodger) == "ru"
	var/warning = ""
	if(limited && room.nights_missed == ENTERPRISE_TENANT_SKIP_NIGHTS - 1)
		warning = russian ? " Ещё одна такая ночь, и меня выселят." : " One more night like this, and I will be moved out."
	to_chat(lodger, span_warning(russian \
		? "Моя постель в комнате «[room.name]» этой ночью пустовала: в долг записали [fee].[warning]" \
		: "My bed in [room.name] stood empty last night: [fee] has been added to my debt.[warning]"))

/datum/enterprise/proc/settle_debt(mob/living/debtor)
	var/debt = get_debt(debtor)
	if(!debt)
		return FALSE
	var/paid = round(min(debt, enterprise_bank_balance(debtor)))
	if(paid <= 0 || !take_from_account(debtor, paid))
		return FALSE
	var/datum/weakref/debtor_ref = WEAKREF(debtor)
	var/left = debt - paid
	if(left > 0)
		debts[debtor_ref] = left
	else
		debts -= debtor_ref
	take_payment(debtor, paid)
	to_chat(debtor, span_notice(get_preferred_ui_language(debtor) == "ru" \
		? "В счёт долга за комнату со счёта списано [paid].[left > 0 ? " За мной ещё [left]." : ""]" \
		: "[paid] has been taken from my account to pay what I owe for the room.[left > 0 ? " I still owe [left]." : ""]"))
	return TRUE

/datum/enterprise/proc/describe_eviction(list/note, russian)
	var/room_name = note["room"]
	if(!note["unpaid"])
		return russian \
			? "Кажется, меня слишком долго не было в таверне. Думаю, меня уже выселили. Вещи, должно быть, лежат у двери комнаты «[room_name]»." \
			: "I seem to have been away from the tavern for too long. I think I have been moved out by now. My things must be lying by the door of [room_name]."
	var/inside = note["inside"]
	return russian \
		? "За комнату «[room_name]» нечем платить. Её освободили, а [inside ? "меня с вещами выставили" : "мои вещи вынесли"] за дверь." \
		: "There is nothing to pay for [room_name] with. It has been cleared, and [inside ? "I was put out the door with my things" : "my things were put out the door"]."

/datum/enterprise/proc/tell_evicted(mob/living/guest, list/note)
	if(audience.is_here(guest))
		to_chat(guest, span_boldwarning(describe_eviction(note, get_preferred_ui_language(guest) == "ru")))
		return
	eviction_notes[WEAKREF(guest)] = note
	RegisterSignal(guest, COMSIG_MOB_LOGIN, PROC_REF(on_evicted_login), override = TRUE)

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
	tell_evicted(guest, note)
	return TRUE

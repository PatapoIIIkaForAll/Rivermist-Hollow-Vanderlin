/datum/enterprise
	var/list/debts = list()

/datum/enterprise_room
	var/settled_day = -1
	var/nights_missed = 0
	var/free_until = -1

/datum/enterprise_room/proc/is_free_night()
	return enterprise.day_count <= free_until

/datum/enterprise/proc/spend_free_night(datum/enterprise_room/room, mob/living/lodger)
	var/datum/weakref/who = WEAKREF(lodger)
	room.free_until = day_count
	if(night_fees[who])
		return
	night_fees[who] = get_rest_price(room)
	to_chat(lodger, span_notice(get_preferred_ui_language(lodger) == "ru" \
		? "Первая ночь в комнате «[room.name]» бесплатная." \
		: "The first night in [room.name] is free."))

/datum/enterprise/proc/get_debt(mob/living/debtor)
	var/datum/weakref/debtor_ref = WEAKREF(debtor)
	return debtor_ref ? (debts[debtor_ref] || 0) : 0

/datum/enterprise/proc/get_empty_night_fee(datum/enterprise_room/room)
	return CEILING(get_rest_price(room) * ENTERPRISE_TENANT_SKIP_SHARE / 100, 1)

/datum/enterprise/proc/owe_night(datum/enterprise_room/room, mob/living/lodger)
	var/datum/weakref/who = WEAKREF(lodger)
	if(night_fees[who] || !room.is_tenant(lodger))
		return 0
	var/fee = get_empty_night_fee(room)
	night_fees[who] = fee
	debts[who] += fee
	SStgui.update_uis(room)
	return fee

/datum/enterprise/proc/count_nights()
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		var/mob/living/lodger = room.get_tenant()
		if(lodger && room.settled_day != day_count && !room.is_free_night())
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

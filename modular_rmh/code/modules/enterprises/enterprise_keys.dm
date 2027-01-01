/datum/enterprise
	var/list/key_types = list()
	var/list/datum/weakref/key_desks = list()
	var/list/room_grades = list("bare", "poor", "good", "fine", "splendid")
	var/list/room_grades_ru = list("без отделки", "бедная", "хорошая", "дорогая", "великолепная")

/datum/enterprise_room
	var/list/datum/weakref/keys = list()
	var/keys_made = 0
	var/spare_day = -1
	var/list/key_entry
	var/datum/weakref/key_desk

/datum/enterprise_room/proc/get_key_limit()
	return beds + 1

/datum/enterprise_room/proc/get_keys()
	var/list/obj/item/key/whole = list()
	for(var/datum/weakref/key_ref as anything in keys.Copy())
		var/obj/item/key/key = key_ref.resolve()
		if(QDELETED(key))
			keys -= key_ref
		else
			whole += key
	return whole

/datum/enterprise_room/proc/add_key(obj/item/key/key)
	var/datum/weakref/key_ref = WEAKREF(key)
	if(!key_ref || (key_ref in keys))
		return FALSE
	keys += key_ref
	keys_made++
	SStgui.update_uis(src)
	return TRUE

/datum/enterprise_room/proc/take_back(obj/item/key/key)
	var/datum/weakref/key_ref = WEAKREF(key)
	if(!(key_ref in keys))
		return FALSE
	keys -= key_ref
	if(length(get_keys()))
		SStgui.update_uis(src)
	else
		end_tenancy()
	return TRUE

/datum/enterprise_room/proc/hand_in(obj/item/key/key, mob/living/worker)
	var/mob/living/lodger = get_tenant()
	if(!lodger || enterprise.get_time_away(lodger) || get_dist(lodger, worker) > ENTERPRISE_KEY_HAND_RANGE)
		return FALSE
	if(!take_back(key))
		return FALSE
	if(!tenant_name)
		to_chat(lodger, span_notice(get_preferred_ui_language(lodger) == "ru" \
			? "Ключ сдан: комната «[name]» больше не моя." \
			: "I have handed in the key: [name] is no longer mine."))
		to_chat(worker, span_notice(get_preferred_ui_language(worker) == "ru" \
			? "Комната «[name]» свободна." \
			: "[name] is free."))
	return TRUE

/datum/enterprise_room/proc/find_lost_key(mob/living/owner)
	var/obj/item/key/carried
	for(var/obj/item/key/key as anything in get_keys())
		var/mob/living/holder = get(key, /mob/living)
		if(!holder)
			return key
		if(holder != owner && !carried)
			carried = key
	return carried

/datum/enterprise_room/proc/describe_grade(russian)
	var/list/grades = russian ? enterprise.room_grades_ru : enterprise.room_grades
	var/grade = grades[clamp(level + 1, 1, length(grades))]
	return russian ? "[grade], кроватей: [beds]" : "[grade], beds: [beds]"

/datum/enterprise/proc/describe_hours(time, russian)
	var/hours = round(time / (1 HOURS))
	if(!russian)
		return "[hours] hour[hours == 1 ? "" : "s"]"
	var/tail = ((hours % 100) in 11 to 14) ? 0 : hours % 10
	return "[hours] [tail == 1 ? "час" : (tail in 2 to 4) ? "часа" : "часов"]"

/datum/enterprise/proc/get_room_rules(datum/enterprise_room/room, mob/living/guest, russian)
	var/night = get_rest_price(room)
	var/empty_fee = get_empty_night_fee(room)
	var/away_fee = round(night * ENTERPRISE_TENANT_AWAY_SHARE / 100)
	var/away_time = describe_hours(ENTERPRISE_TENANT_AWAY_TIME, russian)
	var/limit = get_eviction_time()
	var/balance = enterprise_bank_balance(guest)
	var/carted = !!get_enterprise_carriage_spot()
	var/list/rules = list()
	if(russian)
		rules += "Первая ночь за мой счёт, отсыпайтесь с дороги. Дальше беру [night] за ночь прямо с вашего счёта, когда ложитесь спать. Сейчас у вас там [balance]."
		rules += "Не хватит денег на ночь — пока вы в игре, гнать не стану: запишу в долг [empty_fee]. Но сил такой сон не прибавит. Вечером напомню."
		rules += "За каждую пустую ночь пишу столько же. Долг списываю со счёта, когда вы переночуете здесь или съедете."
		if(limit)
			rules += "Купили ключ, так ночуйте. После [ENTERPRISE_TENANT_SKIP_NIGHTS] пустых ночей подряд решу, что вы пропали: комнату сдам другому, вещи — в банк."
		rules += "Вышли из игры или стоите афк уже [away_time] — долг не пишу, зато каждый вечер беру со счёта [away_fee]. [limit ? "Нечем платить или вас нет уже [describe_hours(limit, TRUE)] — выселю." : "Нечем платить — выселю в тот же вечер."]"
		rules += "[carted ? "Выселенных отвожу к повозке на дороге." : "Выселенных выставляю за дверь."] Что из вещей налезет, надену на вас, остальное сдам в банк. Ключи рассыплются."
	else
		rules += "The first night is on me, so sleep off the road. After that I take [night] a night, straight from your account, when you go to bed. It holds [balance] now."
		rules += "If you cannot pay for a night, I do not put you out while you are in the game: I add [empty_fee] to your debt. But such sleep gives you no strength. I remind you in the evening."
		rules += "Every empty night adds as much. I take the debt from your account when you sleep here or move out."
		if(limit)
			rules += "You bought the key, so sleep here. After [ENTERPRISE_TENANT_SKIP_NIGHTS] empty nights in a row I decide that you have gone missing: the room goes to someone else, your things to the bank."
		rules += "If you have been out of the game or AFK for [away_time], I write no debt, but I take [away_fee] from your account every evening. [limit ? "If there is nothing to take, or you have been away for [describe_hours(limit, FALSE)], I put you out." : "If there is nothing to take, I put you out the same evening."]"
		rules += "[carted ? "If I put you out, I take you to the carriage on the road." : "If I put you out, you end up outside the door."] What fits goes on you, the rest goes to the bank. The keys crumble."
	return rules

/datum/enterprise/proc/get_rented_room(mob/living/who)
	RETURN_TYPE(/datum/enterprise_room)
	for(var/lock_id in guest_rooms)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		if(room.is_tenant(who))
			return room
	return null

/datum/enterprise/proc/watch_key_desks()
	key_vendors = null
	for(var/obj/structure/fake_machine/vendor/vendor as anything in get_key_vendors())
		watch_key_desk(vendor)
	price_keys()

/datum/enterprise/proc/watch_key_desk(obj/structure/fake_machine/vendor/vendor)
	RegisterSignal(vendor, COMSIG_ATOM_ATTACK_HAND, PROC_REF(on_vendor_touched), override = TRUE)
	is_key_desk(vendor)

/datum/enterprise/proc/is_key_desk(obj/structure/fake_machine/vendor/vendor)
	var/datum/weakref/vendor_ref = WEAKREF(vendor)
	if(vendor_ref in key_desks)
		return TRUE
	for(var/obj/item/key/key in vendor.held_items)
		if(get_key_room(key))
			key_desks += vendor_ref
			return TRUE
	return FALSE

/datum/enterprise/proc/get_key_desk()
	RETURN_TYPE(/obj/structure/fake_machine/vendor)
	for(var/obj/structure/fake_machine/vendor/vendor as anything in get_key_vendors())
		if(!vendor.obj_broken && is_key_desk(vendor))
			return vendor
	return null

/datum/enterprise/proc/find_stock_key(datum/enterprise_room/room)
	RETURN_TYPE(/obj/item/key)
	if(!room.lock_id)
		return null
	for(var/obj/structure/fake_machine/vendor/vendor as anything in get_key_vendors())
		for(var/obj/item/key/key in vendor.held_items)
			if(room.lock_id in key.get_access())
				return key
	return null

/datum/enterprise/proc/make_room_key(datum/enterprise_room/room, atom/place)
	RETURN_TYPE(/obj/item/key)
	var/key_type = key_types[room.lock_id]
	return key_type ? new key_type(place) : null

/datum/enterprise/proc/price_key(datum/enterprise_room/room, list/entry)
	room.key_entry = entry
	if(entry["LEVEL"] != room.level)
		entry["PRICE"] = get_key_price(room.level)
		entry["LEVEL"] = room.level
	return entry["PRICE"]

/datum/enterprise/proc/price_keys()
	for(var/datum/weakref/vendor_ref as anything in key_vendors)
		var/obj/structure/fake_machine/vendor/vendor = vendor_ref.resolve()
		for(var/obj/item/key/key in vendor?.held_items)
			var/datum/enterprise_room/room = get_key_room(key)
			if(room)
				price_key(room, vendor.held_items[key])

/datum/enterprise/proc/hang_key(datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor, obj/item/key/key)
	var/list/entry = room.key_entry || list("NAME" = key.name)
	price_key(room, entry)
	vendor.held_items[key] = entry
	vendor.update_appearance(UPDATE_OVERLAYS)

/datum/enterprise/proc/restock_key(datum/enterprise_room/room)
	if(room.tenant_name || room.get_patron() || find_stock_key(room))
		return FALSE
	var/obj/structure/fake_machine/vendor/vendor = room.key_desk?.resolve()
	if(QDELETED(vendor) || vendor.obj_broken)
		vendor = get_key_desk()
	if(!vendor)
		return FALSE
	var/obj/item/key/key = make_room_key(room, vendor)
	if(!key)
		return FALSE
	hang_key(room, vendor, key)
	return TRUE

/datum/enterprise/proc/can_use_desk(mob/living/user, obj/structure/fake_machine/vendor/vendor)
	return !QDELETED(user) && !QDELETED(vendor) && !vendor.obj_broken && user.can_perform_action(vendor, NEED_DEXTERITY|FORBID_TELEKINESIS_REACH)

/datum/enterprise/proc/can_rent(mob/living/carbon/human/user, datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor)
	if(!vendor.locked())
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	if(is_staff(user))
		to_chat(user, span_warning(russian ? "Я здесь работаю, гостевые комнаты не для меня." : "I work here. The guest rooms are not for me."))
		return FALSE
	var/datum/enterprise_room/rented = get_rented_room(user)
	if(rented)
		to_chat(user, span_warning(russian \
			? "У меня уже есть комната «[rented.name]». Сначала нужно выселиться." \
			: "I already have [rented.name]. I have to move out first."))
		return FALSE
	var/obj/item/key/key = find_stock_key(room)
	if(!key || key.loc != vendor || room.tenant_name || room.get_patron())
		to_chat(user, span_warning(russian ? "Комната «[room.name]» уже занята." : "[room.name] is already taken."))
		return FALSE
	var/debt = get_debt(user)
	if(debt && debt > enterprise_bank_balance(user))
		to_chat(user, span_warning(russian \
			? "За мной долг [debt], а на счету столько нет. Сначала нужно положить деньги на счёт." \
			: "I owe the house [debt], and my account does not hold that much. I have to put money on it first."))
		return FALSE
	if(vendor.budget < price_key(room, vendor.held_items[key]))
		vendor.say("NO MONEY NO HONEY!")
		return FALSE
	return TRUE

/datum/enterprise/proc/rent_room(mob/living/carbon/human/user, datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor)
	if(!can_rent(user, room, vendor))
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	var/obj/item/key/key = find_stock_key(room)
	var/price = vendor.held_items[key]["PRICE"]
	var/title = "[room.name]: [room.describe_grade(russian)]"
	var/debt = get_debt(user)
	var/lead = russian ? "Ключ отдам за [price]." : "The key is yours for [price]."
	if(debt)
		lead += russian ? " За вами долг [debt], спишу его со счёта." : " You owe me [debt], and I will take it from your account."
	var/question = russian ? "Берёте ключ?" : "Will you take the key?"
	var/yes = russian ? "Купить ключ" : "Buy the key"
	var/no = russian ? "Отмена" : "Cancel"
	if(!audience.accepts(user, title, lead, get_room_rules(room, user, russian), question, yes, no))
		return FALSE
	if(QDELETED(room) || !can_use_desk(user, vendor) || !can_rent(user, room, vendor))
		return FALSE
	key = find_stock_key(room)
	if(vendor.held_items[key]["PRICE"] != price)
		to_chat(user, span_warning(russian ? "Цена ключа успела измениться." : "The price of the key has just changed."))
		return FALSE
	settle_debt(user)
	vendor.budget -= price
	vendor.wgain += price
	record_round_statistic(STATS_PEDDLER_REVENUE, price)
	vendor.held_items -= key
	vendor.update_appearance(UPDATE_OVERLAYS)
	room.key_desk = WEAKREF(vendor)
	room.let_to(user, key, TRUE)
	hand_key(user, vendor, key)
	to_chat(user, span_notice(russian ? "Комната «[room.name]» теперь моя." : "[room.name] is mine now."))
	log_game("[name]: [key_name(user)] rented [room.name] for [price]")
	return TRUE

/datum/enterprise/proc/hand_key(mob/living/user, obj/structure/fake_machine/vendor/vendor, obj/item/key/key)
	playsound(vendor, 'sound/misc/machinevomit.ogg', 100, TRUE, -1)
	if(!user.put_in_hands(key))
		key.forceMove(get_turf(vendor))

/datum/enterprise/proc/copy_key(mob/living/carbon/human/user, datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor)
	if(!room.is_tenant(user))
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	var/limit = room.get_key_limit()
	if(room.keys_made >= limit && !make_room_for_key(user, room, vendor, limit, russian))
		return FALSE
	var/obj/item/key/key = make_room_key(room, vendor)
	if(!key)
		return FALSE
	room.add_key(key)
	hand_key(user, vendor, key)
	var/count = length(room.get_keys())
	to_chat(user, span_notice(russian ? "Ключ готов. Теперь их [count] из [limit]." : "The key is ready. That makes [count] of [limit]."))
	return TRUE

/datum/enterprise/proc/make_room_for_key(mob/living/carbon/human/user, datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor, limit, russian)
	if(room.spare_day == day_count)
		to_chat(user, span_warning(russian ? "Сегодня ключ уже меняли. Следующий раз — завтра." : "A key has been replaced today already. The next time is tomorrow."))
		return FALSE
	if(length(room.get_keys()) >= limit)
		if(!room.find_lost_key(user))
			to_chat(user, span_warning(russian ? "Все ключи от комнаты у меня с собой." : "I have all the keys to the room with me."))
			return FALSE
		var/question = russian \
			? "Все ключи целы: [limit]. Если один потерян, автомат сделает новый, а потерянный рассыплется. Заменить?" \
			: "All [limit] keys are whole. If one is lost, the machine makes a new one, and the lost one crumbles. Replace it?"
		if(!audience.agrees(user, question, room.name, russian ? "Заменить" : "Replace", russian ? "Отмена" : "Cancel"))
			return FALSE
		if(QDELETED(room) || !can_use_desk(user, vendor) || !room.is_tenant(user) || room.spare_day == day_count)
			return FALSE
		var/obj/item/key/lost = length(room.get_keys()) >= limit ? room.find_lost_key(user) : null
		if(lost)
			crumble_key(room, lost)
	room.spare_day = day_count
	return TRUE

/datum/enterprise/proc/get_missing_lock_ids(mob/living/carbon/human/owner)
	var/list/own = get_own_lock_ids()
	var/list/missing = own.Copy()
	for(var/obj/item/key/key in owner.get_all_gear())
		missing -= key.get_access()
	return missing

/datum/enterprise/proc/restore_owner_keys(mob/living/carbon/human/owner)
	if(QDELETED(owner) || !owner_keyring || get_owner() != owner || owner.stat == DEAD)
		return FALSE
	var/list/missing = get_missing_lock_ids(owner)
	if(!length(missing))
		return FALSE
	var/obj/item/storage/keyring/ring
	for(var/obj/item/storage/keyring/dropped in range(1, owner))
		if(!length(missing - dropped.get_access()))
			ring = dropped
			break
	var/found = !!ring
	if(!ring)
		ring = new owner_keyring(get_turf(owner))
	if(!put_on(owner, ring))
		owner.put_in_hands(ring)
	to_chat(owner, span_notice(get_preferred_ui_language(owner) == "ru" \
		? "Связка ключей от таверны снова при мне." \
		: "I have the ring of tavern keys with me again."))
	log_game("[name]: [key_name(owner)] started without keys ([missing.Join(", ")]), the ring was [found ? "picked up from the floor" : "made anew"].")
	return TRUE

/datum/enterprise/proc/crumble_key(datum/enterprise_room/room, obj/item/key/key)
	var/mob/living/holder = get(key, /mob/living)
	if(holder && !room.is_tenant(holder))
		to_chat(holder, span_warning(get_preferred_ui_language(holder) == "ru" \
			? "Ключ от комнаты «[room.name]» рассыпался в прах." \
			: "The key to [room.name] has crumbled to dust."))
	qdel(key)

/datum/enterprise/proc/clear_out(datum/enterprise_room/room)
	for(var/obj/item/key/key as anything in room.get_keys())
		crumble_key(room, key)
	var/turf/hallway = room.get_door_step()
	if(!hallway)
		return
	for(var/obj/item/left_behind as anything in room.get_loose_items())
		room.carry_out(left_behind, hallway)
	empty_room(room, hallway)

/datum/enterprise/proc/give_up_room(mob/living/carbon/human/user, datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor)
	if(!room.is_tenant(user))
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	var/debt = get_debt(user)
	var/question = russian \
		? "Выселиться из комнаты «[room.name]»? Ключи от неё рассыплются, забытые вещи вынесут к порогу, а деньги за ключ не вернут.[debt ? " Долг [debt] спишут со счёта." : ""]" \
		: "Move out of [room.name]? Its keys will crumble, the things you forgot will be put out on the doorstep, and the money for the key is not returned.[debt ? " Your debt of [debt] will be taken from your account." : ""]"
	if(!audience.agrees(user, question, room.name, russian ? "Выселиться" : "Move out", russian ? "Отмена" : "Cancel"))
		return FALSE
	if(QDELETED(room) || !can_use_desk(user, vendor) || !room.is_tenant(user))
		return FALSE
	clear_out(room)
	room.end_tenancy()
	restock_key(room)
	to_chat(user, span_notice(russian ? "Комната «[room.name]» больше не моя." : "[room.name] is no longer mine."))
	log_game("[name]: [key_name(user)] gave up [room.name]")
	return TRUE

/datum/enterprise/proc/put_on_sale(mob/living/carbon/human/user, datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor)
	if(vendor.locked() || !is_staff(user))
		return FALSE
	if(room.spare_day == day_count)
		to_chat(user, span_warning(get_preferred_ui_language(user) == "ru" \
			? "Ключ от комнаты «[room.name]» сегодня уже делали. Следующий раз — завтра." \
			: "A key to [room.name] has been made today already. The next time is tomorrow."))
		return FALSE
	room.key_desk = WEAKREF(vendor)
	if(!restock_key(room))
		return FALSE
	room.spare_day = day_count
	return TRUE

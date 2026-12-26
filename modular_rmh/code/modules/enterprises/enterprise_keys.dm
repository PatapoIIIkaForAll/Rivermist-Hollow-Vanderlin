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
	var/list/rules = list()
	if(russian)
		rules += "Ночь в этой комнате стоит [night]. Деньги берут с вашего счёта, когда вы ложитесь спать. Сейчас на нём [balance]."
		rules += "Если денег на ночь не хватает, вас выселят, даже когда вы в игре: вечером предупредят, с наступлением ночи выставят за дверь. Ляжете спать без денег — выставят сразу."
		if(limit)
			rules += "Если вы не будете ночевать в купленной комнате, персонал может решить, что вы пропали, и выселить вас. Это случится после [ENTERPRISE_TENANT_SKIP_NIGHTS] пустых ночей подряд."
		rules += "За каждую пустую ночь в долг запишут [empty_fee]. Долг спишут со счёта, когда вы переночуете в комнате или выселитесь."
		rules += "Если вы вышли из игры больше чем на [away_time], вместо долга каждый вечер со счёта берут [away_fee]. [limit ? "Вас выселят, если платить нечем или если вас нет уже [describe_hours(limit, TRUE)]." : "Нечем платить — вас выселят в тот же вечер."]"
		rules += "При выселении вас и ваши вещи вынесут за дверь, а ключи рассыплются."
	else
		rules += "A night in this room costs [night]. It is taken from your account when you go to sleep. The account holds [balance] now."
		rules += "If you cannot pay for a night, you are put out, even if you are in the game: you are warned in the evening and shown the door at nightfall. Go to sleep without the money, and it happens at once."
		if(limit)
			rules += "If you do not spend your nights in the room you have bought, the staff may decide that you have gone missing and put you out. That happens after [ENTERPRISE_TENANT_SKIP_NIGHTS] empty nights in a row."
		rules += "Every empty night adds [empty_fee] to your debt. The debt is taken from your account when you sleep in the room or move out."
		rules += "If you are out of the game for more than [away_time], [away_fee] is taken from your account every evening instead. [limit ? "You are put out if there is nothing to pay with or if you have been away for [describe_hours(limit, FALSE)]." : "If there is nothing to pay with, you are put out the same evening."]"
		rules += "When you are put out, you and your things are carried out the door, and your keys crumble."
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
	var/lead = russian ? "Ключ стоит [price]." : "The key costs [price]."
	if(debt)
		lead += russian ? " За вами долг [debt], его спишут со счёта." : " You owe the house [debt], and it will be taken from your account."
	var/question = russian ? "Вы уверены, что хотите купить ключ?" : "Are you sure you want to buy the key?"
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

/datum/enterprise/proc/empty_room(datum/enterprise_room/room, turf/hallway)
	for(var/turf/member as anything in room.turfs)
		for(var/mob/living/carbon/human/visitor as anything in member.GetAllContents(/mob/living/carbon/human))
			var/lives_here = room.is_tenant(visitor)
			if(visitor.stat == DEAD && !lives_here)
				continue
			visitor.buckled?.unbuckle_mob(visitor, TRUE)
			visitor.forceMove(hallway)
			if(!lives_here)
				to_chat(visitor, span_warning(get_preferred_ui_language(visitor) == "ru" \
					? "Комнату «[room.name]» освободили, и меня выставили за дверь." \
					: "[room.name] has been cleared, and I was put out the door."))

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

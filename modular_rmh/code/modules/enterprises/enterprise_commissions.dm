/datum/enterprise_commission
	var/uid
	var/datum/enterprise/enterprise
	var/from_town = TRUE
	var/item_type
	var/department
	var/tier = 0
	var/amount = 1
	var/given = 0
	var/reward = 0
	var/price = 0
	var/customer
	var/customer_ru
	var/datum/weakref/customer_ref
	var/expires_at = 0
	var/ready = FALSE
	var/list/obj/item/held = list()
	var/datum/reagents/drinks
	var/alist/helpers = alist()

/datum/enterprise_commission/New(datum/enterprise/enterprise, list/item)
	src.enterprise = enterprise
	uid = ++enterprise.commission_seq
	item_type = enterprise.menu_types[item["id"]]
	department = item["department"]
	tier = item["tier"]

/datum/enterprise_commission/Destroy()
	QDEL_LIST(held)
	QDEL_NULL(drinks)
	if(enterprise)
		enterprise.commissions -= src
	enterprise = null
	helpers = null
	return ..()

/datum/enterprise_commission/proc/is_drink()
	return department == ENTERPRISE_MENU_BAR

/datum/enterprise_commission/proc/get_family()
	return enterprise.order_drink_families[item_type] || list(item_type)

/datum/enterprise_commission/proc/measure(obj/item/thing)
	if(!is_drink())
		var/obj/item/reagent_containers/food/snacks/food = thing
		if(!istype(food) || initial(food.name) != enterprise_name_of(item_type) || HAS_TRAIT(food, TRAIT_ENTERPRISE_START_STOCK))
			return 0
		return (food.bitecount > 0 || food.slices_num < initial(food.slices_num)) ? 0 : 1
	if(!istype(thing, /obj/item/reagent_containers) || istype(thing, /obj/item/reagent_containers/food) || !thing.reagents)
		return 0
	. = 0
	var/list/family = get_family()
	for(var/datum/reagent/drink as anything in thing.reagents.reagent_list)
		if((drink.type in family) && !enterprise_is_house_reagent(drink))
			. += drink.volume

/datum/enterprise_commission/proc/find_goods(mob/living/user)
	var/list/obj/item/found = list()
	for(var/obj/item/in_hand in user.held_items)
		if(measure(in_hand))
			found += in_hand
			continue
		for(var/obj/item/inner in in_hand)
			if(measure(inner))
				found += inner
	return found

/datum/enterprise_commission/proc/take_in(obj/item/thing)
	var/left = amount - given
	if(!is_drink())
		if(from_town)
			qdel(thing)
		else
			thing.moveToNullspace()
			held += thing
		return 1
	. = 0
	var/list/family = get_family()
	for(var/datum/reagent/drink as anything in thing.reagents.reagent_list.Copy())
		if(left <= 0)
			break
		if(!(drink.type in family) || enterprise_is_house_reagent(drink))
			continue
		var/drink_type = drink.type
		var/portion = min(left, drink.volume)
		if(!from_town)
			if(!drinks)
				drinks = new(amount, NO_REACT)
			drinks.add_reagent(drink_type, portion)
		thing.reagents.remove_reagent(drink_type, portion)
		left -= portion
		. += portion

/datum/enterprise_commission/proc/hand_in(mob/living/carbon/human/user)
	var/russian = get_preferred_ui_language(user) == "ru"
	if(ready)
		return FALSE
	var/received = 0
	for(var/obj/item/thing as anything in find_goods(user))
		if(given >= amount)
			break
		if(thing.loc == user && !is_drink() && !user.temporarilyRemoveItemFromInventory(thing))
			continue
		var/part = take_in(thing)
		given += part
		received += part
	if(!received)
		to_chat(user, span_warning(russian \
			? "В руках нет того, что просили. Купленное у таверны и надкусанное не принимают." \
			: "I hold nothing that was asked for. Goods bought from the tavern and bitten food are not taken."))
		return FALSE
	var/datum/weakref/who = WEAKREF(user)
	helpers[who] = (helpers[who] || 0) + received
	enterprise.get_employee(user)?.note_language(user)
	playsound(user, 'sound/misc/hiss.ogg', 60, TRUE, -2)
	to_chat(user, span_notice(russian ? "Сдано: [round(given, 0.1)] из [amount]." : "Handed in: [round(given, 0.1)] of [amount]."))
	log_game("[key_name(user)] handed in [received] of [item_type] for a [enterprise.name] commission.")
	if(given >= amount)
		complete(user)
	return TRUE

/datum/enterprise_commission/proc/pay_out()
	var/kept = round(reward * (100 - ENTERPRISE_COMMISSION_SHARE) / 100)
	if(from_town)
		enterprise.earn(kept)
	else
		enterprise.take_payment(customer_ref?.resolve(), kept)
	for(var/datum/weakref/who as anything in helpers)
		var/mob/living/carbon/human/helper = who.resolve()
		var/share = round(reward * ENTERPRISE_COMMISSION_SHARE / 100 * helpers[who] / amount)
		if(helper && share > 0 && enterprise_give_money(helper, share))
			to_chat(helper, span_notice(get_preferred_ui_language(helper) == "ru" ? "За поручение я получаю [share]." : "The commission brings me [share]."))

/datum/enterprise_commission/proc/complete(mob/living/carbon/human/user)
	pay_out()
	enterprise.note_chronicle("commission_done", list("who" = from_town ? null : customer, "dish" = enterprise_name_of(item_type), "dish_ru" = enterprise_name_of(item_type, TRUE), "count" = amount, "paid" = reward))
	if(from_town)
		enterprise.give_products(user, tier)
		enterprise.note_export(src)
		qdel(src)
		return
	ready = TRUE
	expires_at = world.time + ENTERPRISE_COMMISSION_TIME
	schedule_expiry()
	var/mob/living/carbon/human/waiting = customer_ref?.resolve()
	if(waiting)
		to_chat(waiting, span_notice(get_preferred_ui_language(waiting) == "ru" ? "Мой заказ в таверне готов: забрать его можно у доски." : "My order at the tavern is ready: I can pick it up at the board."))

/datum/enterprise_commission/proc/get_servers()
	var/alist/servers = alist()
	var/mob/living/waiting = customer_ref?.resolve()
	for(var/datum/weakref/who as anything in helpers)
		var/mob/living/helper = who.resolve()
		var/datum/enterprise_employee/record = helper == waiting ? null : enterprise.get_employee(helper)
		if(record)
			servers[record] = (servers[record] || 0) + helpers[who]
	return servers

/datum/enterprise_commission/proc/get_tip_max()
	return length(get_servers()) ? round(price * ENTERPRISE_REQUEST_TIP_MAX / 100) : 0

/datum/enterprise_commission/proc/leave_tip(mob/living/carbon/human/user, tip)
	var/russian = get_preferred_ui_language(user) == "ru"
	if(!enterprise_take_money(user, tip, "a tip at the [enterprise.name]"))
		to_chat(user, span_warning(russian ? "На чаевые не хватает денег: нужно [tip]." : "Not enough money for the tip: it takes [tip]."))
		return FALSE
	var/alist/servers = get_servers()
	var/work = 0
	for(var/record in servers)
		work += servers[record]
	var/left = tip
	for(var/datum/enterprise_employee/record as anything in servers)
		var/part = round(left * servers[record] / work, 1)
		work -= servers[record]
		left -= part
		record.credit_tip(part, customer)
	log_game("[key_name(user)] left a tip of [tip] for an order at the [enterprise.name].")
	enterprise.note_chronicle("tipped", list("who" = customer, "dish" = enterprise_name_of(item_type), "dish_ru" = enterprise_name_of(item_type, TRUE), "paid" = tip))
	to_chat(user, span_notice(russian ? "Я оставляю чаевые: [tip]." : "I leave a tip: [tip]."))
	if(enterprise.is_pay_time())
		var/list/datum/enterprise_employee/crew = list()
		for(var/record in servers)
			crew += record
		enterprise.pay_staff(crew)
	return TRUE

/datum/enterprise_commission/proc/collect(mob/living/carbon/human/user, tip)
	if(!ready || customer_ref?.resolve() != user)
		return FALSE
	tip = isnum(tip) ? clamp(round(tip), 0, get_tip_max()) : 0
	if(tip && !leave_tip(user, tip))
		return FALSE
	var/turf/here = get_turf(user)
	for(var/obj/item/thing as anything in held)
		thing.forceMove(here)
		user.put_in_hands(thing)
	held.Cut()
	while(drinks?.total_volume > 0)
		var/obj/item/reagent_containers/glass/bottle/bottle = new(here)
		bottle.reagents.clear_reagents()
		if(!drinks.trans_to(bottle, bottle.reagents.maximum_volume))
			break
		user.put_in_hands(bottle)
	qdel(src)
	return TRUE

/datum/enterprise_commission/proc/expire()
	var/turf/shelf = enterprise.get_pass_turf()
	if(shelf)
		for(var/obj/item/thing as anything in held)
			thing.forceMove(shelf)
		held.Cut()
	if(ready)
		qdel(src)
		return
	var/mob/living/carbon/human/waiting = customer_ref?.resolve()
	if(!from_town && waiting)
		enterprise_refund(waiting, reward)
		to_chat(waiting, span_warning(get_preferred_ui_language(waiting) == "ru" ? "Таверна не выполнила мой заказ, [reward] вернули." : "The tavern has not filled my order, the [reward] came back to me."))
	enterprise.note_chronicle("commission_failed", list("who" = from_town ? null : customer, "dish" = enterprise_name_of(item_type), "dish_ru" = enterprise_name_of(item_type, TRUE)))
	qdel(src)

/datum/enterprise_commission/proc/get_data(mob/user)
	var/mine = !!user && customer_ref?.resolve() == user
	return list(
		"id" = uid,
		"town" = from_town,
		"name" = enterprise_name_of(item_type),
		"name_ru" = enterprise_name_of(item_type, TRUE),
		"drink" = is_drink(),
		"tier" = tier,
		"amount" = amount,
		"given" = round(given, 0.1),
		"reward" = reward,
		"customer" = customer,
		"customer_ru" = customer_ru,
		"left" = max(expires_at - world.time, 0),
		"ready" = ready,
		"mine" = mine,
		"tip_max" = (mine && ready) ? get_tip_max() : 0,
	)

/datum/enterprise
	var/list/datum/enterprise_commission/commissions = list()
	var/commission_seq = 0
	var/commissions_day = -1
	var/list/exports = list()
	var/list/products = list(
		list(/obj/item/reagent_containers/powder/flour, /obj/item/reagent_containers/food/snacks/produce/vegetable/potato, /obj/item/reagent_containers/food/snacks/produce/vegetable/onion, /obj/item/reagent_containers/food/snacks/produce/vegetable/cabbage, /obj/item/reagent_containers/food/snacks/egg),
		list(/obj/item/reagent_containers/powder/salt, /obj/item/reagent_containers/food/snacks/butter, /obj/item/reagent_containers/food/snacks/meat/steak, /obj/item/reagent_containers/food/snacks/meat/poultry, /obj/item/reagent_containers/food/snacks/produce/fruit/apple, /obj/item/reagent_containers/food/snacks/produce/fruit/pear),
		list(/obj/item/reagent_containers/food/snacks/sugar, /obj/item/reagent_containers/food/snacks/spiderhoney/honey, /obj/item/reagent_containers/food/snacks/chocolate, /obj/item/reagent_containers/food/snacks/truffles, /obj/item/reagent_containers/powder/herbs),
	)

/datum/enterprise/proc/get_commission(uid)
	RETURN_TYPE(/datum/enterprise_commission)
	for(var/datum/enterprise_commission/commission as anything in commissions)
		if(commission.uid == uid)
			return commission
	return null

/datum/enterprise/proc/count_commissions(from_town, mob/customer)
	. = 0
	for(var/datum/enterprise_commission/commission as anything in commissions)
		if(commission.from_town == from_town && (!customer || commission.customer_ref?.resolve() == customer))
			.++

/datum/enterprise/proc/get_commission_goods()
	var/top_tier = clamp(get_renown() + 1, 1, ENTERPRISE_ORDER_TOP_TIER)
	var/list/goods = list()
	for(var/list/item as anything in get_known_items())
		if(item["tier"] > top_tier)
			continue
		var/item_type = menu_types[item["id"]]
		var/sold = item["department"] == ENTERPRISE_MENU_KITCHEN ? SSenterprises.market.get_offer(item_type) : enterprise_drink_pack(item_type)
		if(!sold)
			goods += list(item)
	return goods

/datum/enterprise/proc/refresh_commissions()
	if(commissions_day == day_count || !has_feature(ENTERPRISE_FEATURE_COMMISSIONS))
		return
	commissions_day = day_count
	var/list/goods = get_commission_goods()
	while(length(goods) && count_commissions(TRUE) < ENTERPRISE_COMMISSIONS_DAILY)
		add_town_commission(pick_n_take(goods))

/datum/enterprise/proc/add_town_commission(list/item)
	var/datum/enterprise_commission/commission = new(src, item)
	var/cost
	if(commission.is_drink())
		commission.amount = rand(2, 4) * ENTERPRISE_ORDER_DRINK_PORTION
		cost = get_order_drink_price(commission.item_type) * commission.amount
	else
		commission.amount = rand(2, max(6 - commission.tier, 2))
		cost = get_order_dish_price(commission.item_type) * commission.amount
	commission.reward = max(round(cost * ENTERPRISE_COMMISSION_PAY, 5), ENTERPRISE_COMMISSION_PAY_MIN) + commission.tier * 5
	var/list/buyer = splittext(pick(GLOB.enterprise_folk_lines["commission_buyers"]), " = ")
	commission.customer = buyer[1]
	commission.customer_ru = buyer[length(buyer)]
	commission.expires_at = world.time + ENTERPRISE_COMMISSION_TIME
	commissions += commission
	commission.schedule_expiry()
	return commission

/datum/enterprise/proc/post_request(mob/living/carbon/human/user, id, count, reward)
	var/list/item = get_known_item(id)
	if(!istype(user) || !item || !isnum(count) || !isnum(reward) || !has_feature(ENTERPRISE_FEATURE_COMMISSIONS) || !press(user, "request"))
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	if(count_commissions(FALSE, user) || count_commissions(FALSE) >= ENTERPRISE_REQUESTS_MAX)
		to_chat(user, span_warning(russian ? "Больше заказов сейчас не принимают: один от каждого и не больше [ENTERPRISE_REQUESTS_MAX] на доске." : "No more orders are taken now: one from each, and no more than [ENTERPRISE_REQUESTS_MAX] on the board."))
		return FALSE
	count = clamp(round(count), 1, ENTERPRISE_REQUEST_COUNT_MAX)
	reward = max(min(round(reward), ENTERPRISE_REQUEST_PAY_MAX), item["price"] * count)
	if(!enterprise_take_money(user, reward, "an order at the [name]"))
		to_chat(user, span_warning(russian ? "Не хватает денег: за заказ платят вперёд, [reward]." : "Not enough money: the order is paid for in advance, [reward]."))
		return FALSE
	var/datum/enterprise_commission/commission = new(src, item)
	commission.from_town = FALSE
	commission.amount = commission.is_drink() ? count * ENTERPRISE_ORDER_DRINK_PORTION : count
	commission.reward = reward
	commission.price = item["price"] * count
	commission.customer = user.real_name
	commission.customer_ru = user.real_name
	commission.customer_ref = WEAKREF(user)
	commission.expires_at = world.time + ENTERPRISE_COMMISSION_TIME
	commissions += commission
	commission.schedule_expiry()
	log_game("[key_name(user)] ordered [commission.amount] of [commission.item_type] from the [name] for [reward].")
	note_chronicle("commission_asked", list("who" = user.real_name, "dish" = item["name"], "dish_ru" = item["name_ru"], "paid" = reward))
	to_chat(user, span_notice(russian ? "Я плачу [reward] вперёд. Когда заказ будет готов, мне скажут." : "I pay [reward] in advance. They will tell me when the order is ready."))
	guests_changed()
	return TRUE

/datum/enterprise/proc/cancel_request(mob/living/carbon/human/user, datum/enterprise_commission/commission)
	if(!commission || commission.from_town || commission.ready || commission.given || commission.customer_ref?.resolve() != user || !press(user, "cancel"))
		return FALSE
	enterprise_refund(user, commission.reward)
	qdel(commission)
	return TRUE

/datum/enterprise/proc/check_commissions()
	for(var/datum/enterprise_commission/commission as anything in commissions.Copy())
		if(world.time >= commission.expires_at)
			commission.expire()

/datum/enterprise_commission/proc/schedule_expiry()
	addtimer(CALLBACK(src, PROC_REF(expire_when_due)), max(expires_at - world.time, 1), TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/enterprise_commission/proc/expire_when_due()
	if(QDELETED(src) || !(src in enterprise?.commissions))
		return
	if(world.time < expires_at)
		schedule_expiry()
		return
	expire()

/datum/enterprise/proc/give_products(mob/living/user, tier, turf/spot)
	var/turf/here = spot || get_turf(user)
	var/obj/item/storage/sack/bag = new(here)
	var/list/choices = list()
	for(var/rank in 1 to clamp(round(tier / 2) + 1, 1, length(products)))
		choices += products[rank]
	for(var/number in 1 to tier + ENTERPRISE_COMMISSION_PRODUCTS)
		var/product_type = pick(choices)
		var/obj/item/product = new product_type(here)
		SEND_SIGNAL(bag, COMSIG_TRY_STORAGE_INSERT, product, null, TRUE, TRUE)
	user?.put_in_hands(bag)

/datum/enterprise/proc/note_export(datum/enterprise_commission/commission)
	exports.Insert(1, list(list(
		"id" = commission.uid,
		"name" = enterprise_name_of(commission.item_type),
		"name_ru" = enterprise_name_of(commission.item_type, TRUE),
		"drink" = commission.is_drink(),
		"amount" = commission.amount,
		"customer" = commission.customer,
		"customer_ru" = commission.customer_ru,
		"time" = station_time_timestamp("hh:mm"),
	)))
	if(length(exports) > ENTERPRISE_ORDER_LOG_MAX)
		exports.Cut(ENTERPRISE_ORDER_LOG_MAX + 1)
	var/duty = round(commission.reward * ENTERPRISE_EXPORT_DUTY / 100)
	if(duty > 0)
		SStreasury.give_money_treasury(duty, "[name] export")

/datum/enterprise/proc/get_commissions_data(mob/user)
	if(!has_feature(ENTERPRISE_FEATURE_COMMISSIONS))
		return null
	refresh_commissions()
	var/list/rows = list()
	for(var/datum/enterprise_commission/commission as anything in commissions)
		rows += list(commission.get_data(user))
	return rows

/datum/enterprise/proc/get_request_goods()
	var/list/rows = list()
	if(!has_feature(ENTERPRISE_FEATURE_COMMISSIONS))
		return rows
	for(var/list/item as anything in get_known_items())
		rows += list(list(
			"id" = item["id"],
			"department" = item["department"],
			"name" = item["name"],
			"name_ru" = item["name_ru"],
			"price" = item["price"],
		))
	return rows

/datum/enterprise/proc/commission_act(action, list/params, mob/user)
	switch(action)
		if("commission_give")
			var/datum/enterprise_commission/commission = get_commission(params["id"])
			var/mob/living/carbon/human/helper = user
			return commission && istype(helper) && is_staff(user) && press(user, "give [commission.uid]") && commission.hand_in(helper)
		if("commission_take")
			var/datum/enterprise_commission/commission = get_commission(params["id"])
			return commission ? commission.collect(user, params["tip"]) : FALSE
		if("commission_ask")
			return post_request(user, params["id"], params["count"], params["reward"])
		if("commission_cancel")
			return cancel_request(user, get_commission(params["id"]))
	return null

/obj/structure/questboard/tavern/ui_static_data(mob/user)
	. = ..() || list()
	var/datum/enterprise/enterprise = get_enterprise()
	.["catalogue"] = enterprise ? enterprise.get_request_goods() : list()
	.["request_limits"] = list("count" = ENTERPRISE_REQUEST_COUNT_MAX, "reward" = ENTERPRISE_REQUEST_PAY_MAX, "portion" = ENTERPRISE_ORDER_DRINK_PORTION)

/obj/structure/questboard/tavern/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || enterprise_has_broken_number(params))
		return
	var/datum/enterprise/enterprise = get_enterprise()
	var/mob/living/carbon/human/user = ui.user
	return enterprise && istype(user) && user.Adjacent(src) && enterprise.commission_act(action, params, user)

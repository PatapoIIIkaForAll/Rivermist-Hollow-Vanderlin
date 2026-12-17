/datum/enterprise_hand/proc/offer_menu(mob/living/carbon/human/buyer)
	if(!length(sells) || !istype(buyer) || resting || !on_duty || !enterprise.audience.is_here(buyer))
		return FALSE
	if(WEAKREF(buyer) in enterprise.unwelcome)
		body.remark(ENTERPRISE_WORK_LINE_REFUSE)
		return TRUE
	ui_interact(buyer)
	return TRUE

/datum/enterprise_hand/ui_host(mob/user)
	return body || src

/datum/enterprise_hand/ui_state(mob/user)
	return GLOB.physical_state

/datum/enterprise_hand/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "EnterpriseMenu")
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/enterprise_hand/proc/get_goods()
	var/list/goods = list()
	for(var/department in sells)
		goods += enterprise.get_department_items(department, TRUE)
	return goods

/datum/enterprise_hand/proc/get_supply(list/item)
	var/item_type = enterprise.menu_types[item["id"]]
	if(item["department"] == ENTERPRISE_MENU_BAR)
		return enterprise.has_drink(enterprise.order_drink_families[item_type] || list(item_type), ENTERPRISE_ORDER_DRINK_PORTION) ? "ready" : null
	if(enterprise.find_ready_dish(item_type))
		return "ready"
	return (enterprise.count_on_duty("cook") && length(enterprise.cook_queue) < ENTERPRISE_COOK_QUEUE_MAX) ? "cooked" : null

/datum/enterprise_hand/ui_static_data(mob/user)
	return enterprise_window_data(user)

/datum/enterprise_hand/ui_data(mob/user)
	var/list/rows = list()
	for(var/list/item as anything in get_goods())
		rows += list(list(
			"id" = item["id"],
			"department" = item["department"],
			"name" = item["name"],
			"name_ru" = item["name_ru"],
			"price" = item["price"],
			"supply" = get_supply(item),
		))
	return list(
		"enterprise" = enterprise.name,
		"seller" = name,
		"role" = role,
		"portion" = ENTERPRISE_ORDER_DRINK_PORTION,
		"items" = rows,
	)

/datum/enterprise_hand/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || action != "order")
		return FALSE
	var/mob/living/carbon/human/buyer = ui.user
	var/id = params["id"]
	if(!istype(buyer) || !on_duty || !body || !isnum(id) || !enterprise.press(buyer, "order [uid]"))
		return FALSE
	for(var/list/item as anything in get_goods())
		if(item["id"] == id)
			return sell(buyer, item)
	return FALSE

/datum/enterprise_hand/proc/sell(mob/living/carbon/human/buyer, list/item)
	var/russian = get_preferred_ui_language(buyer) == "ru"
	var/item_type = enterprise.menu_types[item["id"]]
	var/price = item["price"]
	var/supply = get_supply(item)
	if(!supply)
		body.remark(ENTERPRISE_WORK_LINE_EMPTY, item["name"])
		return FALSE
	if(!enterprise_take_money(buyer, price, "an order at the [enterprise.name]"))
		to_chat(buyer, span_warning(russian ? "Не хватает денег: нужно [price] монетами или на счёте." : "Not enough money: it takes [price] in coins or on my account."))
		return FALSE
	var/obj/item/bought
	var/for_bar = item["department"] == ENTERPRISE_MENU_BAR
	if(for_bar)
		bought = enterprise.pour_drink(enterprise.order_drink_families[item_type] || list(item_type), ENTERPRISE_ORDER_DRINK_PORTION, get_turf(body))
	else if(supply == "ready")
		bought = enterprise.find_ready_dish(item_type)
	if(!bought && (for_bar || !enterprise.queue_dish(item_type, 1, buyer, price)))
		enterprise_refund(buyer, price)
		body.remark(ENTERPRISE_WORK_LINE_EMPTY, item["name"])
		return FALSE
	enterprise.take_payment(buyer, price)
	spend_energy(1)
	enterprise.note_chronicle("sold", list("who" = buyer.real_name, "dish" = item["name"], "dish_ru" = item["name_ru"], "paid" = price))
	if(bought)
		buyer.put_in_hands(bought)
		body.remark(ENTERPRISE_WORK_LINE_SERVED)
		to_chat(buyer, span_notice(russian ? "Я плачу [price] и получаю заказ." : "I pay [price] and get my order."))
		return TRUE
	to_chat(buyer, span_notice(russian ? "Я плачу [price]. Повар скоро возьмётся за моё блюдо." : "I pay [price]. The cook will see to my dish shortly."))
	return TRUE

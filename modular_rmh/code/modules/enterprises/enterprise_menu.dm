/datum/enterprise
	var/list/order_dishes
	var/list/order_drinks
	var/list/order_drink_families
	var/list/order_drink_names
	var/list/menu_items
	var/list/menu_types
	var/list/menu = list(
		ENTERPRISE_MENU_KITCHEN = list(),
		ENTERPRISE_MENU_BAR = list(),
	)

/datum/enterprise/proc/is_order_dish(obj/item/reagent_containers/food/snacks/dish)
	var/static/list/unfinished = list(
		/obj/item/reagent_containers/food/snacks/badrecipe,
		/obj/item/reagent_containers/food/snacks/foodbase,
		/obj/item/reagent_containers/food/snacks/raw_pie,
		/obj/item/reagent_containers/food/snacks/raw_tart,
		/obj/item/reagent_containers/food/snacks/dough_base,
	)
	if(!ispath(dish, /obj/item/reagent_containers/food/snacks) || is_path_in_list(dish, unfinished) || (initial(dish.foodtype) & RAW))
		return FALSE
	return !ispath(initial(dish.eat_effect), /datum/status_effect/debuff/uncookedfood)

/datum/enterprise/proc/get_cooked_dishes()
	var/list/cooked = list()
	for(var/datum/container_craft/recipe as anything in subtypesof(/datum/container_craft))
		cooked |= initial(recipe.output)
	for(var/datum/repeatable_crafting_recipe/cooking/recipe as anything in subtypesof(/datum/repeatable_crafting_recipe/cooking))
		cooked |= initial(recipe.output)
	return cooked

/datum/enterprise/proc/get_order_dish_price(dish_type)
	return round(SSmerchant.get_item_base_value(dish_type))

/datum/enterprise/proc/get_order_dish_tier(obj/item/reagent_containers/food/snacks/dish_type)
	return clamp(initial(dish_type.faretype) - 1, 0, ENTERPRISE_ORDER_TOP_TIER)

/datum/enterprise/proc/get_order_dishes()
	if(order_dishes)
		return order_dishes
	order_dishes = list()
	var/list/names = list()
	for(var/obj/item/reagent_containers/food/snacks/dish as anything in get_cooked_dishes())
		if(!is_order_dish(dish) || get_order_dish_price(dish) <= 0 || (initial(dish.name) in names))
			continue
		names += initial(dish.name)
		var/tier = "[get_order_dish_tier(dish)]"
		if(!order_dishes[tier])
			order_dishes[tier] = list()
		order_dishes[tier] += dish
	return order_dishes

/datum/enterprise/proc/get_order_drink_tier(datum/reagent/consumable/drink_type)
	return clamp(initial(drink_type.quality), 0, ENTERPRISE_ORDER_TOP_TIER)

/datum/enterprise/proc/get_order_drink_price(drink_type)
	return enterprise_drink_unit_price(drink_type)

/datum/enterprise/proc/note_order_drink(datum/reagent/consumable/drink_type, list/family)
	if(!ispath(drink_type, /datum/reagent/consumable/ethanol) || drink_type == /datum/reagent/consumable/ethanol || get_portion_price(drink_type) <= 0)
		return
	var/listed_type = order_drink_names[initial(drink_type.name)]
	if(listed_type)
		order_drink_families[listed_type] |= family
		return
	order_drink_names[initial(drink_type.name)] = drink_type
	order_drink_families[drink_type] = family.Copy()
	var/tier = "[get_order_drink_tier(drink_type)]"
	if(!order_drinks[tier])
		order_drinks[tier] = list()
	order_drinks[tier] += drink_type

/datum/enterprise/proc/get_order_drinks()
	if(order_drinks)
		return order_drinks
	order_drinks = list()
	order_drink_families = list()
	order_drink_names = list()
	for(var/list/entry as anything in enterprise_drink_entries())
		note_order_drink(entry[1], entry[3])
	return order_drinks

/datum/enterprise/proc/get_portion_price(drink_type)
	return round(ENTERPRISE_ORDER_DRINK_PORTION * get_order_drink_price(drink_type) * ENTERPRISE_ORDER_PRICE_MULTIPLIER)

/datum/enterprise/proc/get_serving_price(dish_type)
	return round(get_order_dish_price(dish_type) * ENTERPRISE_ORDER_PRICE_MULTIPLIER)

/datum/enterprise/proc/add_menu_item(department, type, name, tier, price, list/look)
	menu_types += type
	var/list/item = list(
		"id" = length(menu_types),
		"department" = department,
		"name" = name,
		"tier" = tier,
		"price" = price,
	)
	item += look
	menu_items += list(item)

/datum/enterprise/proc/get_menu_items()
	if(menu_items)
		return menu_items
	menu_items = list()
	menu_types = list()
	var/list/dishes = get_order_dishes()
	var/list/drinks = get_order_drinks()
	for(var/tier in 0 to ENTERPRISE_ORDER_TOP_TIER)
		for(var/obj/item/reagent_containers/food/snacks/dish as anything in dishes["[tier]"])
			add_menu_item(ENTERPRISE_MENU_KITCHEN, dish, initial(dish.name), tier, get_serving_price(dish), list(
				"icon" = initial(dish.icon),
				"icon_state" = initial(dish.icon_state),
			))
		for(var/datum/reagent/consumable/drink as anything in drinks["[tier]"])
			add_menu_item(ENTERPRISE_MENU_BAR, drink, initial(drink.name), tier, get_portion_price(drink), list(
				"color" = initial(drink.color),
			))
	return menu_items

/datum/enterprise/proc/get_department_items(department, listed_only = FALSE)
	var/max_tier = get_order_max_tier()
	var/list/listing = menu[department]
	var/list/found = list()
	for(var/list/item as anything in get_menu_items())
		if(item["department"] == department && item["tier"] <= max_tier && (!listed_only || (item["id"] in listing)))
			found += list(item)
	return found

/datum/enterprise/proc/is_menu_set(department)
	return length(get_department_items(department, TRUE)) >= ENTERPRISE_MENU_MIN

/datum/enterprise/proc/get_offer(department)
	return get_department_items(department, is_menu_set(department))

/datum/enterprise/proc/get_cheapest_price(list/offer)
	. = INFINITY
	for(var/list/item as anything in offer)
		. = min(., item["price"])

/datum/enterprise/proc/pick_from_offer(list/offer, mob/living/simple_animal/enterprise_patron/patron, budget)
	var/list/weights = list()
	for(var/list/item as anything in offer)
		if(item["price"] <= budget)
			weights["[item["id"]]"] = patron.get_appetite(item)
	return length(weights) ? menu_types[text2num(pickweight(weights))] : null

/datum/enterprise/proc/set_menu_item(mob/user, id, listed)
	var/list/items = get_menu_items()
	if(!is_staff(user) || !isnum(id) || id != round(id) || id < 1 || id > length(items))
		return FALSE
	var/list/item = items[id]
	var/list/listing = menu[item["department"]]
	if(!!listed == (id in listing))
		return FALSE
	if(listed && item["tier"] > get_order_max_tier())
		return FALSE
	if(!press(user, "menu [id] [!!listed]"))
		return FALSE
	if(listed)
		listing += id
	else
		listing -= id
	return TRUE

/datum/enterprise/proc/clear_menu(mob/user, department)
	var/list/listing = menu[department]
	if(!is_staff(user) || !length(listing))
		return FALSE
	listing.Cut()
	return TRUE

/datum/enterprise/proc/get_menu_data()
	return list(
		"listed" = menu,
		"max_tier" = get_order_max_tier(),
		"minimum" = ENTERPRISE_MENU_MIN,
		"portion" = ENTERPRISE_ORDER_DRINK_PORTION,
	)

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
	var/static/list/left_out = list(
		/obj/item/reagent_containers/food/snacks/badrecipe,
		/obj/item/reagent_containers/food/snacks/foodbase,
		/obj/item/reagent_containers/food/snacks/raw_pie,
		/obj/item/reagent_containers/food/snacks/raw_tart,
		/obj/item/reagent_containers/food/snacks/dough_base,
		/obj/item/reagent_containers/food/snacks/tallow,
		/obj/item/reagent_containers/food/snacks/cooked/strange,
		/obj/item/reagent_containers/food/snacks/produce/coffeebeansroasted,
		/obj/item/reagent_containers/food/snacks/friedcrow,
		/obj/item/reagent_containers/food/snacks/friedmessenger,
		/obj/item/reagent_containers/food/snacks/fryfish/swordfish,
	)
	if(!ispath(dish, /obj/item/reagent_containers/food/snacks) || is_path_in_list(dish, left_out) || (initial(dish.foodtype) & RAW))
		return FALSE
	return !ispath(initial(dish.eat_effect), /datum/status_effect/debuff/uncookedfood)

/datum/enterprise/proc/get_cooked_dishes()
	var/list/cooked = list()
	for(var/datum/container_craft/recipe as anything in subtypesof(/datum/container_craft))
		cooked |= initial(recipe.output)
	for(var/datum/repeatable_crafting_recipe/cooking/recipe as anything in subtypesof(/datum/repeatable_crafting_recipe/cooking))
		cooked |= initial(recipe.output)
	return cooked

/datum/enterprise/proc/get_order_dish_tier(obj/item/reagent_containers/food/snacks/dish_type)
	return clamp(initial(dish_type.faretype) - 1, 0, ENTERPRISE_ORDER_TOP_TIER)

/datum/enterprise/proc/get_order_dishes()
	if(order_dishes)
		return order_dishes
	order_dishes = list()
	var/list/names = list()
	for(var/obj/item/reagent_containers/food/snacks/dish as anything in get_cooked_dishes())
		if(!is_order_dish(dish) || (initial(dish.name) in names))
			continue
		names += initial(dish.name)
		var/tier = "[get_order_dish_tier(dish)]"
		if(!order_dishes[tier])
			order_dishes[tier] = list()
		order_dishes[tier] += dish
	return order_dishes

/proc/enterprise_still_runs(drink_type)
	var/static/list/sources
	if(!sources)
		sources = list()
		for(var/datum/brewing_recipe/recipe_type as anything in subtypesof(/datum/brewing_recipe))
			if(!IS_ABSTRACT(recipe_type) && initial(recipe_type.heat_required))
				sources[initial(recipe_type.reagent_to_brew)] = initial(recipe_type.pre_reqs)
	. = 0
	while(. < ENTERPRISE_ORDER_TOP_TIER && (drink_type in sources) && !enterprise_drink_pack(drink_type))
		drink_type = sources[drink_type]
		.++

/datum/enterprise/proc/get_order_drink_tier(datum/reagent/consumable/drink_type)
	var/runs = enterprise_still_runs(drink_type)
	return clamp(max(initial(drink_type.quality), runs ? runs + 1 : 0), 0, ENTERPRISE_ORDER_TOP_TIER)

/datum/enterprise/proc/is_order_drink(drink_type)
	var/static/list/left_out = list(
		/datum/reagent/consumable/ethanol/tiefling,
	)
	if(!ispath(drink_type, /datum/reagent/consumable/ethanol) || drink_type == /datum/reagent/consumable/ethanol || is_path_in_list(drink_type, left_out))
		return FALSE
	return get_order_drink_price(drink_type) > 0

/datum/enterprise/proc/note_order_drink(datum/reagent/consumable/drink_type, list/family)
	if(!is_order_drink(drink_type))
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

/datum/enterprise/proc/add_menu_item(department, type, tier, list/look)
	menu_types += type
	var/list/item = list(
		"id" = length(menu_types),
		"department" = department,
		"name" = enterprise_name_of(type),
		"name_ru" = enterprise_name_of(type, TRUE),
		"tier" = tier,
		"base" = 0,
		"price" = 0,
	)
	item += look
	menu_items += list(item)

/datum/enterprise/proc/get_menu_items()
	if(!menu_items)
		list_menu_items()
	if(world.time >= repriced_until)
		reprice_menu()
	return menu_items

/datum/enterprise/proc/list_menu_items()
	menu_items = list()
	menu_types = list()
	var/list/dishes = get_order_dishes()
	var/list/drinks = get_order_drinks()
	for(var/tier in 0 to ENTERPRISE_ORDER_TOP_TIER)
		for(var/obj/item/reagent_containers/food/snacks/dish as anything in dishes["[tier]"])
			add_menu_item(ENTERPRISE_MENU_KITCHEN, dish, tier, list(
				"icon" = initial(dish.icon),
				"icon_state" = initial(dish.icon_state),
			))
		for(var/datum/reagent/consumable/drink as anything in drinks["[tier]"])
			add_menu_item(ENTERPRISE_MENU_BAR, drink, tier, list(
				"color" = initial(drink.color),
			))

/datum/enterprise/proc/get_known_items()
	var/max_tier = get_order_max_tier()
	var/list/known = list()
	for(var/list/item as anything in get_menu_items())
		if(item["tier"] <= max_tier && has_department(item["department"]))
			known += list(item)
	return known

/datum/enterprise/proc/get_known_item(id)
	var/list/items = get_menu_items()
	if(!isnum(id) || id != round(id) || id < 1 || id > length(items))
		return null
	var/list/item = items[id]
	return (item["tier"] <= get_order_max_tier() && has_department(item["department"])) ? item : null

/datum/enterprise/proc/get_catalogue_data()
	var/list/rows = list()
	for(var/list/item as anything in get_known_items())
		var/list/row = item.Copy()
		row -= "price"
		rows += list(row)
	return rows

/datum/enterprise/proc/get_department_items(department, listed_only = FALSE)
	var/list/listing = menu[department]
	var/list/found = list()
	for(var/list/item as anything in get_known_items())
		if(item["department"] == department && (!listed_only || (item["id"] in listing)))
			found += list(item)
	return found

/datum/enterprise
	var/list/menu_places = list(1, 2, 3, 5, 5)
	var/list/whim_chances = list(30, 22, 14, 6, 0)

/datum/enterprise/proc/get_menu_places(level = owner_level)
	return get_level_entry(menu_places, level)

/datum/enterprise/proc/get_whim_chance(level = owner_level)
	return get_level_entry(whim_chances, level)

/datum/enterprise/proc/get_free_places(department)
	return max(get_menu_places() - length(get_department_items(department, TRUE)), 0)

/datum/enterprise/proc/is_menu_set(department)
	return !get_free_places(department)

/datum/enterprise/proc/trim_menu()
	for(var/department in menu)
		var/list/listing = menu[department]
		for(var/id in listing.Copy())
			if(!get_known_item(id))
				listing -= id
		listing.len = min(length(listing), get_menu_places())

/datum/enterprise/proc/get_offer(department)
	var/list/listed = get_department_items(department, TRUE)
	return length(listed) ? listed : get_department_items(department)

/datum/enterprise/proc/is_off_menu(department, item_type)
	var/list/listing = menu[department]
	return item_type && length(listing) && !(menu_types?.Find(item_type) in listing)

/datum/enterprise/proc/get_cheapest_price(list/offer)
	. = length(offer) ? INFINITY : 0
	for(var/list/item as anything in offer)
		. = min(., item["price"])

/datum/enterprise/proc/pick_from_offer(list/offer, mob/living/simple_animal/enterprise_patron/patron, budget)
	var/list/weights = list()
	var/list/ready = get_ready_types()
	for(var/list/item as anything in offer)
		if(item["price"] > budget)
			continue
		if(patron.regular && menu_types[item["id"]] == patron.regular.favourite)
			return patron.regular.favourite
		weights["[item["id"]]"] = patron.get_appetite(item) * (is_item_ready(item, ready) ? ENTERPRISE_SHIFT_READY_WEIGHT : 1)
	return length(weights) ? menu_types[text2num(pickweight(weights))] : null

/datum/enterprise/proc/pick_order(department, mob/living/simple_animal/enterprise_patron/patron, budget)
	var/list/offer = get_offer(department)
	. = pick_from_offer(offer, patron, budget)
	if((. && . == patron.regular?.favourite) || !prob(get_whim_chance()))
		return
	return pick_from_offer(get_department_items(department) - offer, patron, budget) || .

/datum/enterprise/proc/tell_no_places(mob/user)
	to_chat(user, span_warning(get_preferred_ui_language(user) == "ru" ? "В этом разделе меню больше нет мест." : "There is no room left in this section of the menu."))

/datum/enterprise/proc/set_menu_item(mob/user, id, listed)
	var/list/item = get_known_item(id)
	if(!is_staff(user) || !item)
		return FALSE
	var/list/listing = menu[item["department"]]
	if(!!listed == (id in listing))
		return FALSE
	if(listed && !get_free_places(item["department"]))
		tell_no_places(user)
		return FALSE
	if(!press(user, "menu [id] [!!listed]"))
		return FALSE
	if(listed)
		listing += id
	else
		listing -= id
	return TRUE

/datum/enterprise/proc/list_ready_items(mob/user, department)
	var/list/listing = istext(department) ? menu[department] : null
	if(!is_staff(user) || !islist(listing))
		return FALSE
	var/free = get_free_places(department)
	if(!free)
		tell_no_places(user)
		return FALSE
	var/list/ready = get_ready_types()
	var/list/prices = list()
	for(var/list/item as anything in get_department_items(department))
		if(!(item["id"] in listing) && is_item_ready(item, ready))
			prices["[item["id"]]"] = item["price"]
	if(!length(prices))
		to_chat(user, span_warning(get_preferred_ui_language(user) == "ru" ? "Готового, чего ещё нет в меню, не нашлось." : "There is nothing ready that the menu does not already have."))
		return FALSE
	sortTim(prices, GLOBAL_PROC_REF(cmp_numeric_dsc), associative = TRUE)
	for(var/index in 1 to min(free, length(prices)))
		listing += text2num(prices[index])
	return TRUE

/datum/enterprise/proc/clear_menu(mob/user, department)
	var/list/listing = istext(department) ? menu[department] : null
	if(!is_staff(user) || !length(listing))
		return FALSE
	listing.Cut()
	return TRUE

/datum/enterprise/proc/get_menu_data()
	get_menu_items()
	return list(
		"listed" = menu,
		"departments" = get_departments(menu),
		"places" = get_menu_places(),
		"portion" = ENTERPRISE_ORDER_DRINK_PORTION,
		"markups" = has_feature(ENTERPRISE_FEATURE_MOOD) ? get_menu_markups() : null,
		"markup_min" = ENTERPRISE_MARKUP_MIN,
		"markup_max" = ENTERPRISE_MARKUP_MAX,
		"markup_step" = ENTERPRISE_MARKUP_STEP,
		"markup_fair" = ENTERPRISE_MARKUP_FAIR,
		"markup_dear" = ENTERPRISE_MARKUP_DEAR,
	)

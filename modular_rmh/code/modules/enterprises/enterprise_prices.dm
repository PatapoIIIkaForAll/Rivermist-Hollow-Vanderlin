/datum/enterprise_market
	var/alist/costs = alist()
	var/alist/dish_costs = alist()
	var/alist/pending = alist()
	var/alist/packs
	var/alist/recipes
	var/valid_until = 0
	var/list/plain_prices = list(
		/obj/item/reagent_containers/food/snacks/meat = 8,
		/obj/item/reagent_containers/food/snacks/crow = 8,
		/obj/item/reagent_containers/food/snacks/produce = 4,
		/obj/item/reagent_containers/food = 5,
	)

/datum/enterprise_market/proc/get_dish_cost(dish_type)
	if(!packs)
		read_sources()
	if(world.time >= valid_until)
		valid_until = world.time + ENTERPRISE_PRICE_REFRESH
		costs = alist()
		dish_costs = alist()
	if(!dish_costs[dish_type])
		dish_costs[dish_type] = get_made_cost(dish_type) || find_cost(dish_type)
	return dish_costs[dish_type]

/datum/enterprise_market/proc/find_cost(item_type)
	if(costs[item_type])
		return costs[item_type]
	if(pending[item_type])
		return 0
	pending[item_type] = TRUE
	var/cost = get_offer(item_type) || get_made_cost(item_type) || get_plain_price(item_type)
	pending -= item_type
	costs[item_type] = cost
	return cost

/datum/enterprise_market/proc/read_sources()
	read_packs()
	read_recipes()

/datum/enterprise_market/proc/read_packs()
	packs = alist()
	for(var/pack_type in SSmerchant.supply_packs)
		var/datum/supply_pack/pack = SSmerchant.supply_packs[pack_type]
		var/list/contents = islist(pack.contains) ? pack.contains : list(pack.contains)
		var/held_type = length(contents) ? contents[1] : null
		if(!held_type || packs[held_type] || pack.cost <= 0)
			continue
		for(var/other_type in contents)
			if(other_type != held_type)
				held_type = null
				break
		if(held_type)
			packs[held_type] = list(pack_type, length(contents))

/datum/enterprise_market/proc/read_recipes()
	recipes = alist()
	for(var/datum/container_craft/recipe_type as anything in subtypesof(/datum/container_craft))
		if(!initial(recipe_type.output))
			continue
		var/datum/container_craft/recipe = new recipe_type
		note_recipe(recipe.output, read_needs(recipe.requirements) + read_needs(recipe.wildcard_requirements), recipe.output_amount)
		qdel(recipe)
	for(var/datum/repeatable_crafting_recipe/cooking/recipe_type as anything in subtypesof(/datum/repeatable_crafting_recipe/cooking))
		if(!initial(recipe_type.output))
			continue
		var/datum/repeatable_crafting_recipe/cooking/recipe = new recipe_type
		note_recipe(recipe.output, read_needs(recipe.requirements), recipe.output_amount)
		qdel(recipe)
	for(var/datum/orderless_slapcraft/food/recipe_type as anything in subtypesof(/datum/orderless_slapcraft/food))
		if(!initial(recipe_type.output_item))
			continue
		var/datum/orderless_slapcraft/food/recipe = new recipe_type
		var/list/needs = read_needs(recipe.requirements)
		if(recipe.starting_item)
			needs += list(list(list(recipe.starting_item), 1))
		if(recipe.finishing_item)
			needs += list(list(list(recipe.finishing_item), 1))
		note_recipe(recipe.output_item, needs, 1)
		qdel(recipe)

/datum/enterprise_market/proc/read_needs(list/requirements)
	var/list/needs = list()
	for(var/need in requirements)
		var/amount = requirements[need]
		needs += list(list(islist(need) ? need : list(need), isnum(amount) ? amount : 1))
	return needs

/datum/enterprise_market/proc/note_recipe(output, list/needs, amount)
	if(!length(needs))
		return
	if(!recipes[output])
		recipes[output] = list()
	recipes[output] += list(list(needs, max(amount, 1)))

/datum/enterprise_market/proc/get_pack_price(pack_type)
	var/datum/world_faction/faction = SSmerchant.active_faction
	var/datum/supply_pack/pack = faction ? faction.faction_supply_packs[pack_type] : null
	if(!pack)
		pack = SSmerchant.supply_packs[pack_type]
	return pack ? pack.cost : 0

/datum/enterprise_market/proc/get_offer(item_type)
	var/merchants_ask = get_market_price(item_type)
	var/town_asks = get_town_price(item_type)
	return (merchants_ask && town_asks) ? (merchants_ask + town_asks) / 2 : (merchants_ask || town_asks)

/datum/enterprise_market/proc/get_market_price(item_type)
	var/list/source = packs[item_type]
	return source ? get_pack_price(source[1]) / source[2] : 0

/datum/enterprise_market/proc/get_town_price(item_type)
	for(var/datum/stock/stockpile/goods in SStreasury.stockpile_datums)
		if(!goods.withdraw_disabled && goods.matches_city_type(item_type))
			return goods.city_buy_price()
	return 0

/datum/enterprise_market/proc/get_made_cost(item_type)
	. = 0
	for(var/list/recipe as anything in recipes[item_type])
		var/cost = get_recipe_cost(recipe)
		if(cost && (!. || cost < .))
			. = cost
	for(var/obj/item/reagent_containers/food/snacks/whole as anything in GLOB.snack_slice_reverse[item_type])
		var/cost = find_cost(whole) / max(initial(whole.slices_num), 1)
		if(cost && (!. || cost < .))
			. = cost
	for(var/grain in GLOB.snack_mill_reverse[item_type])
		var/cost = find_cost(grain)
		if(cost && (!. || cost < .))
			. = cost

/datum/enterprise_market/proc/get_recipe_cost(list/recipe)
	var/total = 0
	for(var/list/need as anything in recipe[1])
		var/cheapest = 0
		for(var/option in need[1])
			var/cost = find_cost(option)
			if(cost && (!cheapest || cost < cheapest))
				cheapest = cost
		if(!cheapest)
			return 0
		total += cheapest * need[2]
	return total / recipe[2]

/datum/enterprise_market/proc/get_plain_price(obj/item/item_type)
	if(!ispath(item_type, /obj/item))
		return ENTERPRISE_PLAIN_PRICE
	if(initial(item_type.sellprice) > 0)
		return max(initial(item_type.sellprice) * SSmerchant.get_sell_modifier(item_type), 1)
	for(var/family in plain_prices)
		if(ispath(item_type, family))
			return plain_prices[family]
	return ENTERPRISE_PLAIN_PRICE

/datum/controller/subsystem/enterprises
	var/datum/enterprise_market/market = new

/datum/enterprise
	var/list/markups = list()
	var/repriced_until = 0

/datum/enterprise/proc/get_order_dish_price(dish_type)
	return SSenterprises.market.get_dish_cost(dish_type)

/datum/enterprise/proc/get_order_drink_price(drink_type)
	return enterprise_drink_unit_price(drink_type)

/datum/enterprise/proc/get_markup(item_type)
	return (has_feature(ENTERPRISE_FEATURE_MOOD) && markups[item_type]) || ENTERPRISE_MARKUP_FAIR

/datum/enterprise/proc/get_base_price(cost)
	return max(round(cost * ENTERPRISE_PRICE_SHARE, 1), 1)

/datum/enterprise/proc/get_menu_price(item_type, cost)
	return max(round(get_base_price(cost) * get_markup(item_type) / 100, 1), 1)

/datum/enterprise/proc/get_serving_price(dish_type)
	return get_menu_price(dish_type, get_order_dish_price(dish_type))

/datum/enterprise/proc/get_portion_price(drink_type)
	return get_menu_price(drink_type, get_order_drink_price(drink_type) * ENTERPRISE_ORDER_DRINK_PORTION)

/datum/enterprise/proc/reprice_menu()
	repriced_until = world.time + ENTERPRISE_PRICE_REFRESH
	var/moved = FALSE
	for(var/list/item as anything in menu_items)
		var/item_type = menu_types[item["id"]]
		var/cost = item["department"] == ENTERPRISE_MENU_KITCHEN ? get_order_dish_price(item_type) : get_order_drink_price(item_type) * ENTERPRISE_ORDER_DRINK_PORTION
		var/base = get_base_price(cost)
		if(item["base"] != base)
			item["base"] = base
			moved = TRUE
		item["price"] = get_menu_price(item_type, cost)
	if(moved && length(open_uis))
		addtimer(CALLBACK(src, TYPE_PROC_REF(/datum, update_static_data_for_all_viewers)), 1, TIMER_UNIQUE)

/datum/enterprise/proc/set_markup(mob/user, id, department, value)
	if(!is_manager(user) || !isnum(value) || !has_feature(ENTERPRISE_FEATURE_MOOD))
		return FALSE
	var/list/changed = list()
	for(var/list/item as anything in get_known_items())
		if(id ? item["id"] == id : item["department"] == department)
			changed += item["id"]
	value = value > ENTERPRISE_MARKUP_MIN ? min(round(value, ENTERPRISE_MARKUP_STEP), ENTERPRISE_MARKUP_MAX) : ENTERPRISE_MARKUP_MIN
	if(!length(changed) || !press(user, "markup [length(changed)] [changed[1]] [value]"))
		return FALSE
	for(var/item_id in changed)
		markups[menu_types[item_id]] = value
	reprice_menu()
	return TRUE

/datum/enterprise/proc/get_menu_markups()
	var/list/set_markups = list()
	for(var/item_type in markups)
		set_markups["[menu_types.Find(item_type)]"] = markups[item_type]
	return set_markups

/datum/enterprise_order
	var/fair_total = 0
	var/asked_total = 0

/datum/enterprise_order/proc/note_price(item_type, cost)
	fair_total += cost
	asked_total += cost * enterprise.get_markup(item_type) / 100

/datum/enterprise_order/proc/judge_prices()
	var/share = fair_total > 0 ? round(asked_total * 100 / fair_total, 0.1) : ENTERPRISE_MARKUP_FAIR
	if(share > ENTERPRISE_MARKUP_DEAR)
		patron.change_mood(-1, ENTERPRISE_MOOD_CAUSE_DEAR)
		if(!patron.leaving)
			patron.mutter(ENTERPRISE_PATRON_LINE_DEAR)
	else if(share < ENTERPRISE_MARKUP_FAIR)
		patron.change_mood(1, ENTERPRISE_MOOD_CAUSE_CHEAP)
		patron.mutter(ENTERPRISE_PATRON_LINE_CHEAP)

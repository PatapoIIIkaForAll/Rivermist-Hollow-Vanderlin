/datum/enterprise
	var/book_balance = 0
	var/earned_round = 0
	var/earned_today = 0

/datum/enterprise/proc/get_bank_balance(mob/user)
	return enterprise_bank_balance(user)

/datum/enterprise/proc/earn(amount, from_players = 0)
	amount = round(amount)
	if(amount <= 0)
		return FALSE
	var/paid = pay_takeover(amount)
	var/counted = takeover_debt ? 0 : max(amount - round(paid * 100 / ENTERPRISE_TAKEOVER_PAYMENT), 0)
	from_players = min(round(from_players), counted)
	book_balance += amount - paid
	earned_round += counted - from_players + note_player_money(from_players)
	earned_today += amount - paid
	write_journal()
	funds_changed()
	return TRUE

/datum/enterprise/proc/funds_changed()
	if(open)
		addtimer(CALLBACK(src, PROC_REF(sum_up)), ENTERPRISE_SUM_UP_TIME, TIMER_UNIQUE)
	else
		note_totals()
	SStgui.update_uis(src)
	push_room_windows()

/datum/enterprise/proc/push_room_windows()
	for(var/datum/enterprise_room/room as anything in rooms)
		SStgui.update_uis(room)
		if(room.stock?.post)
			SStgui.update_uis(room.stock.post)

/datum/enterprise/proc/can_pay(mob/user, cost)
	return book_balance + get_bank_balance(user) >= cost

/datum/enterprise/proc/pay(mob/user, cost, reason, update = TRUE)
	cost = round(cost)
	if(cost <= 0)
		return TRUE
	if(!can_pay(user, cost))
		return FALSE
	var/from_book = min(book_balance, cost)
	var/from_bank = cost - from_book
	book_balance -= from_book
	if(from_bank)
		enterprise_charge_account(user, from_bank, reason)
	if(update)
		funds_changed()
	return TRUE

/datum/enterprise/proc/take_from_account(mob/payer, cost)
	cost = round(cost)
	return cost <= 0 || enterprise_charge_account(payer, cost, "[name] lodging")

/datum/enterprise/proc/new_day()
	count_nights()
	settle_day()
	save_regulars()
	earned_today = 0
	rested_today = list()
	night_fees = list()
	for(var/mind_ref in employees)
		var/datum/enterprise_employee/record = employees[mind_ref]
		record.start_day()
	start_guest_day()
	SStgui.update_uis(src)

#define ENTERPRISE_SAVE_NAME "enterprises"

/datum/enterprise
	var/owner_ckey
	var/datum/weakref/owner_ref
	var/owner_level = 0
	var/owner_earned = 0
	var/list/owner_grades = list()
	var/list/spent_grades = list()
	var/list/welcomed = list()
	var/journal_age = 20 MINUTES
	var/journal_pending = FALSE

/datum/enterprise/proc/get_prestige_level(earned)
	var/level = 0
	for(var/threshold in prestige_thresholds)
		if(earned < threshold)
			break
		level++
	return level

/datum/enterprise/proc/load_prestige(ckey)
	var/datum/save_manager/manager = get_save_manager(ckey)
	if(!manager)
		return list("earned" = 0, "grades" = list())
	var/list/grades = manager.get_data(ENTERPRISE_SAVE_NAME, "[name]_grades", null)
	return list(
		"earned" = manager.get_data(ENTERPRISE_SAVE_NAME, "[name]_earned", 0),
		"grades" = islist(grades) ? grades.Copy() : list(),
	)

/datum/enterprise/proc/save_prestige(ckey, earned, list/grades)
	var/datum/save_manager/manager = get_save_manager(ckey)
	if(!manager)
		return FALSE
	manager.set_data(ENTERPRISE_SAVE_NAME, "[name]_earned", earned)
	manager.set_data(ENTERPRISE_SAVE_NAME, "[name]_grades", grades.Copy())
	return TRUE

/datum/enterprise/proc/peek_prestige(ckey)
	var/datum/save_manager/manager = get_save_manager(ckey)
	if(manager && (manager.get_save_file(ENTERPRISE_SAVE_NAME, FALSE) || fexists("[manager.base_path]/[ENTERPRISE_SAVE_NAME].sav")))
		return load_prestige(ckey)
	return list("earned" = 0, "grades" = list())

/datum/enterprise/proc/read_saved(ckey, key)
	var/datum/save_manager/manager = get_save_manager(ckey)
	return manager ? manager.get_data(ENTERPRISE_SAVE_NAME, "[name]_[key]", null) : null

/datum/enterprise/proc/write_saved(ckey, key, value)
	var/datum/save_manager/manager = get_save_manager(ckey)
	if(!manager)
		return FALSE
	manager.set_data(ENTERPRISE_SAVE_NAME, "[name]_[key]", value)
	return TRUE

/datum/enterprise/proc/get_journal_path()
	return "data/enterprises/[name]_journal.json"

/datum/enterprise/proc/write_journal()
	if(!owner_ckey)
		return FALSE
	var/path = get_journal_path()
	var/experience = get_round_experience()
	if(experience <= 0)
		fdel(path)
		return FALSE
	if(world.time < journal_age)
		journal_pending = TRUE
		addtimer(CALLBACK(src, PROC_REF(write_journal)), journal_age - world.time, TIMER_UNIQUE)
		return FALSE
	journal_pending = FALSE
	fdel(path)
	text2file(json_encode(list("ckey" = owner_ckey, "earned" = experience, "level" = keeper_level, "players" = get_counted_money())), path)
	return TRUE

/datum/enterprise/proc/recover_journal()
	var/path = get_journal_path()
	if(!fexists(path))
		return FALSE
	var/list/journal = safe_json_decode(file2text(path))
	fdel(path)
	if(!islist(journal))
		return FALSE
	var/ckey = journal["ckey"]
	var/earned = journal["earned"]
	if(!istext(ckey) || !isnum(earned) || earned <= 0)
		return FALSE
	var/list/saved = load_prestige(ckey)
	save_prestige(ckey, saved["earned"] + earned, saved["grades"])
	if(isnum(journal["players"]))
		save_player_money(ckey, journal["level"], journal["players"])
	return TRUE

/datum/enterprise/proc/get_owner()
	var/mob/living/found = owner_ref?.resolve()
	return QDELETED(found) ? null : found

/datum/enterprise/proc/welcome_owner(mob/living/carbon/human/owner, ckey)
	if(!ckey)
		return FALSE
	var/known = owner_ckey == ckey
	var/first = !length(welcomed)
	var/gathered = first ? player_money : 0
	earned_round += note_player_money(-gathered)
	if(!known && !first)
		bank_experience()
		earned_round = 0
	change_regulars(ckey)
	change_records(ckey)
	owner_ckey = ckey
	var/list/saved = load_prestige(ckey)
	owner_earned = saved["earned"]
	owner_grades = saved["grades"]
	LAZYINITLIST(spent_by[ckey])
	spent_grades = spent_by[ckey]
	var/own_level = get_prestige_level(owner_earned)
	set_owner_level(first ? own_level : max(owner_level, own_level), own_level)
	watch_owner(owner)
	if(!known)
		load_player_money(ckey)
		earned_round += note_player_money(gathered)
		if(!first)
			take_over(owner)
	var/furnished = FALSE
	if(!welcomed[ckey])
		welcomed[ckey] = TRUE
		var/finish = get_finish()
		grant_owner_rooms(keeper_level)
		stock_house_water(keeper_level)
		furnished = get_finish() > finish
	if(furnished)
		redraw()
	var/taken_over = !known && !first
	addtimer(CALLBACK(src, PROC_REF(leave_word), owner, describe_welcome(furnished, taken_over, FALSE), describe_welcome(furnished, taken_over, TRUE)), ENTERPRISE_LOGIN_NOTE_DELAY)
	write_journal()
	sum_up()
	return TRUE

/datum/enterprise/proc/describe_welcome(furnished, taken_over, russian)
	var/list/lines = list()
	if(furnished)
		lines += russian ? "Комнаты обставлены по моему уровню владельца: [keeper_level]." : "The rooms are furnished to my owner level: [keeper_level]."
	if(taken_over)
		lines += describe_takeover(russian)
	lines += describe_absence_rule(russian)
	return lines.Join(" ")

/datum/enterprise/proc/save_grade(level)
	if(!owner_ckey || !can_carry_grade(level) || (level in owner_grades))
		return FALSE
	owner_grades += level
	spent_grades += level
	save_prestige(owner_ckey, owner_earned, owner_grades)
	return TRUE

/datum/enterprise/proc/can_spend_grade(level)
	return can_carry_grade(level) && (level in owner_grades) && !(level in spent_grades)

/datum/enterprise/proc/spend_grade(level)
	if(!can_spend_grade(level))
		return FALSE
	spent_grades += level
	return TRUE

/datum/enterprise/proc/bank_experience(percent = 100)
	var/experience = get_round_experience(percent)
	if(!owner_ckey || experience <= 0 || world.time < journal_age)
		return FALSE
	var/list/saved = load_prestige(owner_ckey)
	owner_earned = saved["earned"] + experience
	earned_round = 0
	note_totals()
	journal_pending = FALSE
	save_prestige(owner_ckey, owner_earned, owner_grades)
	save_player_money(owner_ckey, keeper_level, get_counted_money())
	fdel(get_journal_path())
	return TRUE

/datum/enterprise/proc/announce_level()
	var/reached = get_prestige_level(owner_earned)
	var/client/player = GLOB.directory[owner_ckey]
	var/mob/reader = player ? player.mob : get_owner()
	if(reached <= keeper_level || !reader)
		return FALSE
	to_chat(reader, span_boldnotice(get_preferred_ui_language(reader) == "ru" ? "Заработок таверны за этот раунд засчитан. В следующем раунде мой уровень владельца будет [reached]." : "The tavern's earnings of this round are counted. Next round my owner level will be [reached]."))
	return TRUE

/datum/enterprise/proc/get_prestige_data()
	var/list/grades = list()
	for(var/level in 2 to ENTERPRISE_MAX_LEVEL)
		if(!can_carry_grade(level))
			continue
		grades += list(list(
			"id" = level,
			"saved" = (level in owner_grades),
			"spent" = (level in spent_grades),
		))
	return list(
		"level" = keeper_level,
		"max_level" = length(prestige_thresholds),
		"house" = owner_level,
		"share" = get_experience_share(),
		"earned" = owner_earned,
		"next" = get_level_value(prestige_thresholds, keeper_level + 1),
		"grades" = grades,
	)

#undef ENTERPRISE_SAVE_NAME

/datum/enterprise_stock_entry
	var/item_type
	var/name
	var/amount = 0
	var/price = 0

/datum/enterprise_stock
	var/datum/enterprise/enterprise
	var/datum/enterprise_room/storage
	var/obj/structure/fake_machine/enterprise_stock/post
	var/list/goods
	var/list/datum/enterprise_stock_entry/entries = list()

/datum/enterprise_stock/New(datum/enterprise/enterprise, datum/enterprise_room/storage, list/goods)
	src.enterprise = enterprise
	src.storage = storage
	src.goods = goods

/datum/enterprise_stock/Destroy()
	QDEL_NULL(kegs)
	QDEL_LIST_ASSOC_VAL(entries)
	if(post)
		post.stock = null
		QDEL_NULL(post)
	enterprise = null
	storage = null
	return ..()

/datum/enterprise_stock/proc/get_cap()
	var/level = max(storage ? storage.level : ENTERPRISE_LEVEL_BARE, ENTERPRISE_LEVEL_WOOD)
	return enterprise.get_level_value(enterprise.stock_caps, level) || 0

/datum/enterprise_stock/proc/get_buyout_price(datum/enterprise_stock_entry/entry)
	return max(round(entry.price * ENTERPRISE_BUYOUT_PERCENT / 100), 1)

/datum/enterprise_stock/proc/is_leftover(obj/item/offered)
	var/obj/item/reagent_containers/food/snacks/food = offered
	return istype(food) && (food.bitecount > 0 || food.slices_num < initial(food.slices_num))

/datum/enterprise_stock/proc/get_price(obj/item/offered)
	if(HAS_TRAIT(offered, TRAIT_ENTERPRISE_START_STOCK) || !is_type_in_list(offered, goods) || is_leftover(offered) || rmh_trade_has_city_cargo(offered))
		return 0
	var/own_price = round(offered.get_real_price())
	if(own_price > 0)
		return own_price
	for(var/datum/stock/town_stock as anything in SStreasury.stockpile_datums)
		if(town_stock.item_type == offered.type)
			return town_stock.withdraw_price
	return 0

/datum/enterprise_stock/proc/can_take(obj/item/offered)
	if(!get_price(offered))
		return FALSE
	var/datum/enterprise_stock_entry/entry = entries[offered.type]
	return !entry || entry.amount < get_cap()

/datum/enterprise_stock/proc/take(obj/item/offered)
	var/price = get_price(offered)
	if(!price)
		return 0
	var/datum/enterprise_stock_entry/entry = entries[offered.type]
	if(!entry)
		entry = new
		entry.item_type = offered.type
		entry.name = initial(offered.name)
		entries[offered.type] = entry
	if(entry.amount >= get_cap())
		return 0
	entry.amount++
	entry.price = price
	return price

/datum/enterprise_stock/proc/give(item_type)
	var/datum/enterprise_stock_entry/entry = entries[item_type]
	if(!entry || entry.amount < 1)
		return null
	entry.amount--
	return entry

/datum/enterprise_stock/proc/get_entries_data()
	var/list/entries_data = list()
	for(var/item_type in entries)
		var/datum/enterprise_stock_entry/entry = entries[item_type]
		if(entry.amount < 1)
			continue
		var/obj/item/prototype = item_type
		entries_data += list(list(
			"id" = "[item_type]",
			"name" = entry.name,
			"name_ru" = enterprise_name_of(item_type, TRUE),
			"icon" = initial(prototype.icon),
			"icon_state" = initial(prototype.icon_state),
			"amount" = entry.amount,
			"price" = entry.price,
			"buyout" = get_buyout_price(entry),
		))
	return entries_data

/obj/structure/fake_machine/enterprise_stock
	name = "buying post"
	desc = "Goods are bought here. What is taken is paid for on the spot."
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = "submit"
	density = FALSE
	var/datum/enterprise_stock/stock

/obj/structure/fake_machine/enterprise_stock/Destroy()
	if(stock)
		stock.kegs?.drop_kegs(get_turf(src))
		stock.post = null
		stock = null
	return ..()

/obj/structure/fake_machine/enterprise_stock/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!stock || istype(tool, /obj/item/coin))
		return NONE
	if(stock.kegs && istype(tool, /obj/item/reagent_containers/glass))
		return stock.kegs.pour_item(tool, user) ? ITEM_INTERACT_SUCCESS : ITEM_INTERACT_BLOCKING
	var/russian = get_preferred_ui_language(user) == "ru"
	if(HAS_TRAIT(tool, TRAIT_ENTERPRISE_START_STOCK))
		to_chat(user, span_warning(russian ? "Это и так запасы таверны: за них не платят." : "This is the tavern's own stock: nobody pays for it here."))
		return ITEM_INTERACT_BLOCKING
	if(rmh_trade_has_city_cargo(tool))
		to_chat(user, span_warning(russian ? "Это куплено у города, обратно такое не берут." : "This was bought from the city: nobody buys it back."))
		return ITEM_INTERACT_BLOCKING
	if(stock.is_leftover(tool))
		to_chat(user, span_warning(russian ? "Надкусанное и начатое здесь не покупают." : "Food that has been bitten or cut into is not bought here."))
		return ITEM_INTERACT_BLOCKING
	if(!stock.get_price(tool))
		to_chat(user, span_warning(russian ? "Такое здесь не покупают." : "They do not buy that here."))
		return ITEM_INTERACT_BLOCKING
	if(!stock.can_take(tool))
		to_chat(user, span_warning(russian ? "Этого здесь уже достаточно." : "They have enough of that here."))
		return ITEM_INTERACT_BLOCKING
	var/price = stock.take(tool)
	if(!price)
		return ITEM_INTERACT_BLOCKING
	qdel(tool)
	if(!SStreasury.give_money_account(price, user, "[stock.enterprise.name] purchase"))
		budget2change(price, user)
	playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	to_chat(user, span_notice(russian ? "Принято. Мне заплатили [price]." : "Taken. I have been paid [price]."))
	stock.enterprise.funds_changed()
	return ITEM_INTERACT_SUCCESS

/obj/structure/fake_machine/enterprise_stock/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(!ishuman(user) || !stock)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	ui_interact(user)

/obj/structure/fake_machine/enterprise_stock/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "EnterpriseStock")
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/structure/fake_machine/enterprise_stock/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/fake_machine/enterprise_stock/ui_static_data(mob/user)
	return enterprise_window_data(user)

/obj/structure/fake_machine/enterprise_stock/ui_data(mob/user)
	var/datum/enterprise/enterprise = stock.enterprise
	return list(
		"enterprise" = enterprise.name,
		"level" = stock.storage ? stock.storage.level : ENTERPRISE_LEVEL_BARE,
		"cap" = stock.get_cap(),
		"can_buy" = enterprise.is_manager(user),
		"funds" = enterprise.is_manager(user) ? enterprise.book_balance + enterprise.get_bank_balance(user) : 0,
		"entries" = stock.get_entries_data(),
		"kegs" = stock.kegs?.get_data(user),
	)

/obj/structure/fake_machine/enterprise_stock/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return FALSE
	if(!stock || enterprise_has_broken_number(params))
		return FALSE
	var/mob/user = ui.user
	if(action != "buy")
		return stock.kegs ? stock.kegs.act(action, params, user) : FALSE
	var/datum/enterprise/enterprise = stock.enterprise
	if(!enterprise.is_manager(user) || !enterprise.press(user, action))
		return FALSE
	var/item_type = text2path("[params["id"]]")
	var/datum/enterprise_stock_entry/entry = item_type ? stock.entries[item_type] : null
	if(!entry || entry.amount < 1)
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	var/cost = stock.get_buyout_price(entry)
	if(!enterprise.pay(user, cost, "[enterprise.name] stock", FALSE))
		to_chat(user, span_warning(russian ? "Денег не хватает: нужно [cost]." : "Not enough money: it takes [cost]."))
		return FALSE
	stock.give(item_type)
	SStreasury.log_to_steward("-[entry.price - cost] from treasury ([enterprise.name] purchase)")
	var/obj/item/bought = new item_type(get_turf(user))
	ADD_TRAIT(bought, TRAIT_ENTERPRISE_START_STOCK, REF(src))
	if(!user.put_in_hands(bought))
		bought.forceMove(get_turf(user))
	playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	enterprise.funds_changed()
	return FALSE

/datum/enterprise/proc/find_post_spot(datum/enterprise_room/storage)
	var/obj/structure/door/door = find_storage_door()
	var/list/spots = door ? get_wall_spots(door) : list()
	var/turf/outside = door ? get_outside_step(door) : storage.get_door_step()
	if(outside)
		spots += get_step_spots(outside)
	for(var/list/spot as anything in spots)
		if(is_post_spot_free(spot))
			return spot
	return null

/datum/enterprise/proc/is_post_spot_free(list/spot)
	for(var/obj/structure/fake_machine/enterprise_stock/post in spot[1])
		if(post.pixel_x == spot[2] && post.pixel_y == spot[3])
			return FALSE
	return TRUE

/datum/enterprise/proc/find_storage_door()
	var/obj/structure/door/best
	var/best_stores = -1
	for(var/datum/enterprise_room/room as anything in rooms)
		var/stores = room.template?.get_store_count(room)
		if(isnull(stores) || stores <= best_stores)
			continue
		for(var/datum/weakref/door_ref as anything in room.doors)
			var/obj/structure/door/door = door_ref.resolve()
			if(!QDELETED(door) && opens_to_street(door))
				best = door
				best_stores = stores
				break
	return best

/datum/enterprise/proc/opens_to_street(obj/structure/door/door)
	var/turf/outside = get_outside_step(door)
	var/area/place = outside?.loc
	return place?.outdoors

/datum/enterprise/proc/get_wall_spots(obj/structure/door/door)
	var/list/spots = list()
	var/list/cramped = list()
	var/turf/door_turf = get_turf(door)
	var/turf/outside = get_outside_step(door)
	if(!outside)
		return spots
	var/out_dir = get_dir(door_turf, outside)
	var/back_x = 0
	var/back_y = 0
	if(out_dir & (NORTH | SOUTH))
		back_y = out_dir == NORTH ? -ICON_SIZE_Y : ICON_SIZE_Y
	else
		back_x = out_dir == EAST ? -ICON_SIZE_X : ICON_SIZE_X
	for(var/side in list(turn(out_dir, 90), turn(out_dir, -90)))
		var/turf/wall = get_step(door_turf, side)
		var/turf/front = wall ? get_step(wall, out_dir) : null
		if(!isclosedturf(wall) || !front || isclosedturf(front) || isopenspace(front) || contains(front))
			continue
		if(front.is_blocked_turf(TRUE))
			cramped += list(list(front, back_x, back_y))
		else
			spots += list(list(front, back_x, back_y))
	return spots + cramped

/datum/enterprise/proc/get_step_spots(turf/outside)
	var/list/spots = list()
	for(var/direction in GLOB.cardinals)
		if(!isclosedturf(get_step(outside, direction)))
			continue
		var/offset_x = 0
		var/offset_y = 0
		if(direction & (NORTH | SOUTH))
			offset_y = direction == NORTH ? ICON_SIZE_Y : -ICON_SIZE_Y
		else
			offset_x = direction == EAST ? ICON_SIZE_X : -ICON_SIZE_X
		spots += list(list(outside, offset_x, offset_y))
	if(!length(spots))
		spots += list(list(outside, 0, 0))
	return spots

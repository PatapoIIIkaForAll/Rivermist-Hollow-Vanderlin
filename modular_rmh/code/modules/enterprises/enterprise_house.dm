/datum/enterprise
	var/open = TRUE
	var/list/zones = list()
	var/list/closed_zones = list()
	var/list/tax_percents = list(5, 8, 12, 16, 20)
	var/day_count = 0

/datum/enterprise/proc/is_zone_open(zone)
	return !(zone in closed_zones)

/datum/enterprise/proc/is_goal_open(goal)
	switch(goal)
		if(ENTERPRISE_PATRON_GOAL_BAR)
			return is_zone_open(ENTERPRISE_ZONE_BAR)
		if(ENTERPRISE_PATRON_GOAL_TABLE, ENTERPRISE_PATRON_GOAL_ORDER)
			return is_zone_open(ENTERPRISE_ZONE_TABLES) || is_zone_open(ENTERPRISE_ZONE_TERRACE)
		if(ENTERPRISE_PATRON_GOAL_ROOM)
			return is_zone_open(ENTERPRISE_ZONE_ROOMS)
	return TRUE

/datum/enterprise/proc/get_open_goals(list/goals)
	var/list/open_goals = list()
	for(var/goal in goals)
		if(is_goal_open(goal))
			open_goals += goal
	if(length(open_goals))
		return open_goals
	for(var/goal in list(ENTERPRISE_PATRON_GOAL_BAR, ENTERPRISE_PATRON_GOAL_TABLE))
		if(is_goal_open(goal))
			return list(goal)
	return open_goals

/datum/enterprise/proc/set_open(mob/user, value)
	value = !!value
	if(!is_manager(user) || open == value || !press(user, "open"))
		return FALSE
	open = value
	log_game("[key_name(user)] [open ? "opened" : "closed"] the [name].")
	note_chronicle(open ? "opened" : "closed", list("who" = user.real_name))
	if(!open)
		send_guests_home()
		note_totals()
	guests_changed()
	return TRUE

/datum/enterprise/proc/send_guests_home()
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		if(shift.active)
			shift.close()
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.leaving || patron.shift || patron.lodging)
			continue
		if(patron.meal_order && patron.goal_stage == ENTERPRISE_PATRON_STAGE_STAY)
			patron.goals = list(patron.get_goal())
		else
			addtimer(CALLBACK(patron, TYPE_PROC_REF(/mob/living/simple_animal/enterprise_patron, go_home)), rand(5 SECONDS, 1 MINUTES))

/mob/living/simple_animal/enterprise_patron/proc/go_home()
	if(leaving || lodging || !enterprise || enterprise.open)
		return
	abandon_order()
	remark(ENTERPRISE_PATRON_LINE_CLOSED)
	start_leaving()

/datum/enterprise/proc/set_zone_open(mob/user, zone, value)
	if(!is_manager(user) || !(zone in zones) || is_zone_open(zone) == !!value || !press(user, "zone [zone]"))
		return FALSE
	if(value)
		closed_zones -= zone
	else
		closed_zones += zone
		for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
			patron.mind_closed_zones()
	guests_changed()
	return TRUE

/mob/living/simple_animal/enterprise_patron/proc/mind_closed_zones()
	if(leaving || !length(goals))
		return
	var/current = get_goal()
	var/settled = goal_stage == ENTERPRISE_PATRON_STAGE_STAY
	var/list/kept = list()
	for(var/goal in goals)
		if(enterprise.is_goal_open(goal) || (settled && goal == current))
			kept += goal
	if(length(kept) == length(goals))
		return
	goals = kept
	if(settled || enterprise.is_goal_open(current))
		return
	end_order()
	restart_goal()

/datum/enterprise/proc/get_tax_percent()
	var/total = 0
	var/counted = 0
	for(var/datum/enterprise_room/room as anything in rooms)
		if(room.leader || !room.template)
			continue
		total += room.level
		counted++
	return get_level_entry(tax_percents, counted ? round(total / counted, 1) : ENTERPRISE_LEVEL_BARE)

/datum/enterprise/proc/get_time_to_dawn()
	return daytimeDiff(station_time(), SSnightshift.nightshift_dawn_start)

/datum/enterprise/proc/settle_day()
	day_count++
	var/percent = get_tax_percent()
	var/tax = min(round(earned_today * percent / 100, 1), book_balance)
	if(tax > 0)
		book_balance -= tax
		SStreasury.give_money_treasury(tax, "[name] tax")
		note_chronicle("tax", list("paid" = tax, "count" = percent))
	log_game("[name]: the day is settled, [tax] of [earned_today] went to the town as tax.")
	pay_hands()

/datum/enterprise/proc/take_payment(mob/living/payer, amount)
	if(!is_staff(payer))
		return earn_from_players(amount)
	amount = round(amount)
	if(amount <= 0)
		return FALSE
	book_balance += amount
	funds_changed()
	return TRUE

/datum/enterprise/proc/return_payment(mob/living/carbon/human/payer, amount)
	var/customer = !is_staff(payer)
	var/owed = (customer && takeover_debt) ? round(amount * ENTERPRISE_TAKEOVER_PAYMENT / 100) : 0
	if(!spend_from_book(amount - owed))
		return FALSE
	takeover_debt += owed
	if(customer)
		if(!takeover_debt)
			earned_round = max(earned_round + note_player_money(-amount), 0)
		earned_today = max(earned_today - amount + owed, 0)
		write_journal()
	enterprise_refund(payer, amount)
	funds_changed()
	return TRUE

/datum/enterprise/proc/withdraw(mob/living/user, amount)
	if(!is_owner(user) || !isnum(amount))
		return FALSE
	amount = clamp(round(amount), 0, book_balance)
	if(!amount || !press(user, "withdraw"))
		return FALSE
	book_balance -= amount
	coins_out += amount
	for(var/obj/item/coin/coin as anything in enterprise_make_coins(amount, get_turf(user)))
		user.put_in_hands(coin)
	playsound(user, 'sound/misc/coindispense.ogg', 60, TRUE, -1)
	to_chat(user, span_notice(get_preferred_ui_language(user) == "ru" ? "Из кассы взято [amount]." : "[amount] has been taken out of the till."))
	log_game("[key_name(user)] took [amount] out of the [name] ledger.")
	note_chronicle("withdrawn", list("who" = user.real_name, "paid" = amount))
	funds_changed()
	return TRUE

/datum/enterprise/proc/spend_from_book(amount)
	amount = CEILING(amount, 1)
	if(amount > book_balance)
		return FALSE
	book_balance -= amount
	return TRUE

/proc/enterprise_bank_balance(mob/user)
	var/account = SStreasury.resolve_bank_account_key(user)
	return (account in SStreasury.bank_accounts) ? SStreasury.bank_accounts[account] : 0

/proc/enterprise_charge_account(mob/user, amount, reason)
	var/account = SStreasury.resolve_bank_account_key(user)
	if(!(account in SStreasury.bank_accounts) || SStreasury.bank_accounts[account] < amount)
		return FALSE
	SStreasury.bank_accounts[account] -= amount
	SStreasury.log_to_steward("-[amount] from [user.real_name] ([reason])")
	return TRUE

/proc/enterprise_credit_account(mob/user, amount, reason)
	var/account = SStreasury.resolve_bank_account_key(user)
	if(amount <= 0 || !(account in SStreasury.bank_accounts))
		return FALSE
	SStreasury.give_money_treasury(amount, reason, TRUE)
	SStreasury.bank_accounts[account] += amount
	SStreasury.log_to_steward("+[amount] to [user.real_name] ([reason])")
	return TRUE

/proc/enterprise_take_money(mob/living/carbon/human/payer, amount, reason)
	amount = CEILING(amount, 1)
	if(amount <= 0)
		return TRUE
	if(!istype(payer))
		return FALSE
	return enterprise_spend_coins(payer, enterprise_find_coins(payer), amount) || enterprise_charge_account(payer, amount, reason)

/proc/enterprise_refund(mob/living/carbon/human/receiver, amount)
	var/account = SStreasury.resolve_bank_account_key(receiver)
	if(account in SStreasury.bank_accounts)
		SStreasury.bank_accounts[account] += amount
		SStreasury.log_to_steward("+[amount] back to [receiver.real_name]")
		return
	for(var/obj/item/coin/coin as anything in enterprise_make_coins(amount, get_turf(receiver)))
		receiver.put_in_hands(coin)

/proc/enterprise_give_money(mob/living/carbon/human/receiver, amount)
	amount = round(amount)
	if(amount <= 0 || QDELETED(receiver))
		return FALSE
	if(SStreasury.generate_money_account(amount, receiver))
		return TRUE
	for(var/obj/item/coin/coin as anything in enterprise_make_coins(amount, get_turf(receiver)))
		receiver.put_in_hands(coin)
	return TRUE

/datum/enterprise/proc/get_house_data(mob/user)
	var/list/zones_data = list()
	for(var/zone in zones)
		zones_data += list(list("id" = zone, "open" = is_zone_open(zone)))
	return list(
		"open" = open,
		"zones" = zones_data,
		"tax" = get_tax_percent(),
		"can_withdraw" = is_owner(user),
		"players" = shown_players,
		"players_limit" = get_player_limit(),
		"debt" = takeover_debt,
	)

/datum/enterprise/proc/house_act(action, list/params, mob/user)
	switch(action)
		if("set_open")
			return set_open(user, params["open"])
		if("set_zone")
			return set_zone_open(user, params["zone"], params["open"])
		if("withdraw")
			return withdraw(user, params["amount"])
		if("deposit")
			return deposit(user, params["amount"])
	return null

/datum/enterprise
	var/list/player_shares = list(75, 50, 30, 20, 0)
	var/shown_round = 0
	var/shown_players = 0
	var/player_money = 0
	var/coins_out = 0

/datum/enterprise/proc/get_player_limit(level = keeper_level)
	var/percent = get_level_entry(player_shares, level)
	var/next = get_level_value(prestige_thresholds, level + 1)
	if(!percent || !next)
		return null
	return round((next - (get_level_value(prestige_thresholds, level) || 0)) * percent / 100)

/datum/enterprise/proc/get_counted_money()
	var/limit = get_player_limit()
	return isnull(limit) ? player_money : min(player_money, limit)

/datum/enterprise/proc/note_player_money(amount)
	var/before = get_counted_money()
	player_money = max(player_money + amount, 0)
	return get_counted_money() - before

/datum/enterprise/proc/note_totals()
	shown_round = earned_round
	shown_players = get_counted_money()

/datum/enterprise/proc/sum_up()
	note_totals()
	SStgui.update_uis(src)

/datum/enterprise/proc/earn_from_players(amount)
	return earn(amount, amount)

/datum/enterprise/proc/load_player_money(ckey)
	var/list/saved = read_saved(ckey, "players")
	player_money = (islist(saved) && saved["level"] == keeper_level && isnum(saved["sum"])) ? saved["sum"] : 0
	coins_out = 0

/datum/enterprise/proc/save_player_money(ckey, level, sum)
	return write_saved(ckey, "players", list("level" = level, "sum" = sum))

/datum/enterprise/proc/get_deposit_room()
	var/limit = get_player_limit(owner_level)
	return isnull(limit) ? INFINITY : coins_out + round(takeover_debt * 100 / ENTERPRISE_TAKEOVER_PAYMENT) + max(limit - player_money, 0)

/datum/enterprise/proc/deposit(mob/living/carbon/human/user, amount)
	if(!istype(user) || !is_staff(user) || !isnum(amount) || !press(user, "deposit"))
		return FALSE
	return put_in_coins(user, enterprise_find_coins(user), amount)

/datum/enterprise/proc/put_in_coins(mob/living/carbon/human/user, list/obj/item/coin/coins, amount)
	var/russian = get_preferred_ui_language(user) == "ru"
	var/carried = 0
	for(var/obj/item/coin/coin as anything in coins)
		carried += coin.get_real_price()
	if(!carried)
		to_chat(user, span_warning(russian ? "У меня нет монет." : "I have no coins on me."))
		return FALSE
	amount = min(isnull(amount) ? carried : round(amount), carried)
	if(amount <= 0)
		return FALSE
	var/taken = min(amount, get_deposit_room())
	if(taken <= 0)
		to_chat(user, span_warning(russian \
			? "Больше в кассу не положить: на уровне таверны [owner_level] от жителей принимают не больше [get_player_limit(owner_level)]." \
			: "The till takes no more: at tavern level [owner_level] it accepts no more than [get_player_limit(owner_level)] from townsfolk."))
		return FALSE
	if(!enterprise_spend_coins(user, coins, taken))
		return FALSE
	var/returned = min(coins_out, taken)
	coins_out -= returned
	book_balance += returned
	note_deposit(user, taken)
	var/owed = takeover_debt
	if(taken > returned)
		earn_from_players(taken - returned)
	else
		funds_changed()
	playsound(user, 'sound/misc/coininsert.ogg', 60, TRUE, -1)
	log_game("[key_name(user)] put [taken] into the [name] ledger, [returned] of it had been taken out before.")
	var/list/lines = list(russian ? "В кассу положено [taken]." : "[taken] has been put into the till.")
	if(returned)
		lines += russian ? "Из них [returned] раньше взяли отсюда же, в заработок таверны они не идут." : "[returned] of it had been taken from here before and does not count as takings."
	if(owed > takeover_debt)
		lines += russian ? "Из них [owed - takeover_debt] ушло в счёт долга за таверну." : "[owed - takeover_debt] of it went towards the debt for the tavern."
	if(taken < amount)
		lines += russian ? "Больше от жителей на этом уровне не примут." : "It takes no more from townsfolk at this level."
	to_chat(user, span_notice(jointext(lines, " ")))
	return TRUE

/datum/enterprise/proc/note_deposit(mob/living/user, amount)
	var/list/last = length(chronicle) ? chronicle[1] : null
	if(last && last["kind"] == "deposited" && last["who"] == user.real_name)
		last["paid"] += amount
		last["time"] = station_time_timestamp("hh:mm")
		return
	note_chronicle("deposited", list("who" = user.real_name, "paid" = amount))

/proc/enterprise_find_coins(mob/living/carbon/human/payer)
	var/list/obj/item/coin/coins = list()
	for(var/obj/item/coin/coin in payer.get_all_gear())
		if(!istype(coin, /obj/item/coin/inqcoin))
			coins += coin
	return coins

/proc/enterprise_spend_coins(mob/living/carbon/human/payer, list/obj/item/coin/coins, amount)
	var/list/obj/item/coin/spent = list()
	var/total = 0
	for(var/obj/item/coin/coin as anything in coins)
		spent += coin
		total += coin.get_real_price()
		if(total >= amount)
			break
	if(total < amount)
		return FALSE
	QDEL_LIST(spent)
	for(var/obj/item/coin/change as anything in enterprise_make_coins(total - amount, get_turf(payer)))
		payer.put_in_hands(change)
	return TRUE

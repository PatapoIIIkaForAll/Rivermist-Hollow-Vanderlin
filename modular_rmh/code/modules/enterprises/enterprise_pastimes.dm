/mob/living/simple_animal/enterprise_patron
	var/list/pastimes = list()
	var/might = 10
	var/games_left = ENTERPRISE_GAMES_MAX
	var/playing = FALSE
	var/cheered = FALSE

/datum/enterprise
	var/alist/fortunes_told = alist()
	var/alist/invited_at = alist()

/datum/enterprise_audience/proc/chooses(mob/user, question, title, list/options)
	return tgui_input_list(user, question, title, options, timeout = ENTERPRISE_GAME_ANSWER_TIME)

/datum/enterprise/proc/get_pastime(id)
	RETURN_TYPE(/datum/enterprise_pastime)
	var/static/list/known
	if(!known)
		known = list()
		for(var/pastime_type in subtypesof(/datum/enterprise_pastime))
			var/datum/enterprise_pastime/pastime = new pastime_type
			known[pastime.id] = pastime
	return istext(id) ? known[id] : null

/datum/enterprise/proc/start_game(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player, id)
	var/datum/enterprise_pastime/pastime = get_pastime(id)
	if(!pastime || !(id in patron.pastimes) || !istype(player) || !pastime.can_go_on(patron, player) || patron.playing || !press(player, "game"))
		return FALSE
	if(patron.games_left <= 0)
		patron.remark(ENTERPRISE_PATRON_LINE_ENOUGH)
		return FALSE
	INVOKE_ASYNC(pastime, TYPE_PROC_REF(/datum/enterprise_pastime, begin), patron, player)
	return TRUE

/mob/living/simple_animal/enterprise_patron/proc/get_game_links(russian)
	var/list/links = list()
	if(leaving || brawl || flight_until || games_left <= 0)
		return links
	for(var/id in pastimes)
		var/datum/enterprise_pastime/pastime = enterprise.get_pastime(id)
		links += "<a href='byond://?src=[REF(src)];enterprise_game=[id]'>[russian ? pastime.offer_ru : pastime.offer_en]</a>"
	return links

/mob/living/simple_animal/enterprise_patron/proc/invite_player()
	if(!length(pastimes) || playing || games_left <= 0 || meal_order)
		return FALSE
	for(var/mob/living/carbon/human/player in view(ENTERPRISE_PATRON_ASIDE_REACH, src))
		var/datum/weakref/who = WEAKREF(player)
		if(player.cmode || player.stat != CONSCIOUS || !enterprise.audience.is_here(player) || world.time < enterprise.invited_at[who])
			continue
		enterprise.invited_at[who] = world.time + ENTERPRISE_INVITE_COOLDOWN
		var/id = pick(pastimes)
		var/datum/enterprise_pastime/pastime = enterprise.get_pastime(id)
		remark(ENTERPRISE_PATRON_LINE_INVITE + id)
		setDir(get_dir(src, player))
		var/russian = get_preferred_ui_language(player) == "ru"
		to_chat(player, span_notice("[russian ? pastime.invite_ru : pastime.invite_en] <a href='byond://?src=[REF(src)];enterprise_game=[id]'>[russian ? pastime.offer_ru : pastime.offer_en]</a>"))
		return TRUE
	return FALSE

/datum/enterprise_pastime
	var/id
	var/offer_ru
	var/offer_en
	var/invite_ru
	var/invite_en
	var/play_time = 3 SECONDS

/datum/enterprise_pastime/proc/can_go_on(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	if(QDELETED(patron) || QDELETED(player) || patron.leaving || patron.brawl || patron.floored_until || patron.stat != CONSCIOUS || player.stat != CONSCIOUS)
		return FALSE
	return patron.enterprise && patron.z == player.z && get_dist(patron, player) <= ENTERPRISE_PATRON_ASIDE_REACH

/datum/enterprise_pastime/proc/begin(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	patron.playing = TRUE
	var/stake = ask_stake(patron, player)
	if(!isnull(stake) && can_go_on(patron, player))
		play(patron, player, stake)
	if(!QDELETED(patron))
		patron.playing = FALSE

/datum/enterprise_pastime/proc/ask_stake(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	var/russian = get_preferred_ui_language(player) == "ru"
	var/for_fun = russian ? "На интерес" : "For fun"
	var/list/options = list()
	options[for_fun] = 0
	for(var/stake in list(5, 10, 25, 50, 100))
		if(stake <= patron.purse)
			options["[stake]"] = stake
	var/choice = patron.enterprise.audience.chooses(player, russian ? "На что играем?" : "What are the stakes?", russian ? offer_ru : offer_en, options)
	return isnull(choice) ? null : options[choice]

/datum/enterprise_pastime/proc/play(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player, stake)
	stake = min(stake, patron.purse)
	if(stake && !enterprise_take_money(player, stake, "a game at the [patron.enterprise.name]"))
		to_chat(player, span_warning(get_preferred_ui_language(player) == "ru" ? "Не хватает денег на ставку." : "I cannot cover the stake."))
		return
	patron.purse -= stake
	patron.games_left--
	patron.setDir(get_dir(patron, player))
	player.setDir(get_dir(player, patron))
	start(patron, player)
	if(!do_after(player, play_time, patron) || !can_go_on(patron, player))
		if(!QDELETED(patron))
			patron.purse += stake
		pay_coins(player, stake)
		return
	var/outcome = contest(patron, player)
	log_game("[key_name(player)] played [id] with [patron.name] for [stake]: [outcome].")
	if(outcome > 0)
		pay_coins(player, stake * 2)
		patron.remark(ENTERPRISE_PATRON_LINE_GAME_LOST)
	else if(outcome < 0)
		patron.purse += stake * 2
		patron.remark(ENTERPRISE_PATRON_LINE_GAME_WON)
	else
		patron.purse += stake
		pay_coins(player, stake)
		patron.remark(ENTERPRISE_PATRON_LINE_GAME_DRAW)
	if(!patron.cheered)
		patron.cheered = TRUE
		patron.change_mood(1, ENTERPRISE_MOOD_CAUSE_GAME)

/datum/enterprise_pastime/proc/pay_coins(mob/living/carbon/human/player, amount)
	if(QDELETED(player) || amount <= 0)
		return
	for(var/obj/item/coin/coin as anything in enterprise_make_coins(amount, get_turf(player)))
		player.put_in_hands(coin)

/datum/enterprise_pastime/proc/start(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	return

/datum/enterprise_pastime/proc/contest(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	return 0

/datum/enterprise_pastime/dice
	id = "dice"
	offer_ru = "Сыграть в кости"
	offer_en = "Play dice"
	invite_ru = "Гость трясёт стаканчиком с костями и кивает мне."
	invite_en = "The guest rattles a cup of dice and nods to me."

/datum/enterprise_pastime/dice/start(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	patron.visible_message(span_notice("[patron] and [player] shake the dice."))

/datum/enterprise_pastime/dice/contest(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	var/own = roll("2d6")
	var/theirs = roll("2d6")
	patron.visible_message(span_notice("[player] rolls [own], [patron] rolls [theirs]."))
	return SIGN(own - theirs)

/datum/enterprise_pastime/wrestling
	id = "wrestling"
	offer_ru = "Побороться на руках"
	offer_en = "Arm wrestle"
	invite_ru = "Гость ставит локоть на стол и смотрит на меня с вызовом."
	invite_en = "The guest plants an elbow on the table and gives me a daring look."
	play_time = 5 SECONDS

/datum/enterprise_pastime/wrestling/start(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	patron.visible_message(span_notice("[patron] and [player] lock hands over the table."))

/datum/enterprise_pastime/wrestling/contest(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	var/edge = GET_MOB_ATTRIBUTE_VALUE(player, STAT_STRENGTH) + rand(1, 10) - patron.might - rand(1, 10)
	var/result = SIGN(edge)
	if(result > 0)
		patron.visible_message(span_notice("[player] slams the hand of [patron] onto the table!"))
	else if(result < 0)
		patron.visible_message(span_notice("[patron] slams the hand of [player] onto the table!"))
	else
		patron.visible_message(span_notice("Neither [patron] nor [player] gives way."))
	return result

/datum/enterprise_pastime/fortune
	id = "fortune"
	offer_ru = "Погадать"
	offer_en = "Hear my fortune"
	invite_ru = "Гадалка манит меня пальцем: она знает, что меня ждёт."
	invite_en = "The fortune teller beckons: she knows what awaits me."
	play_time = 4 SECONDS

/datum/enterprise_pastime/fortune/ask_stake(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player)
	var/russian = get_preferred_ui_language(player) == "ru"
	if(patron.enterprise.fortunes_told[WEAKREF(player)] == patron.enterprise.day_count + 1)
		to_chat(player, span_warning(russian ? "Судьбу не спрашивают дважды за день." : "Fate is not asked twice a day."))
		return null
	var/agreed = patron.enterprise.audience.agrees(player, \
		russian ? "Гадание стоит [ENTERPRISE_FORTUNE_FEE]. Предсказание может принести удачу, а может и отнять." : "A reading costs [ENTERPRISE_FORTUNE_FEE]. It may bring luck or take it away.", \
		russian ? "Гадание" : "Fortune", \
		russian ? "Погадать" : "Go on", \
		russian ? "Не стоит" : "Better not")
	return agreed ? ENTERPRISE_FORTUNE_FEE : null

/datum/enterprise_pastime/fortune/play(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/player, stake)
	var/russian = get_preferred_ui_language(player) == "ru"
	var/datum/enterprise/enterprise = patron.enterprise
	if(!enterprise_take_money(player, stake, "a reading at the [enterprise.name]"))
		to_chat(player, span_warning(russian ? "Не хватает денег." : "Not enough money."))
		return
	enterprise.fortunes_told[WEAKREF(player)] = enterprise.day_count + 1
	patron.purse += stake
	patron.visible_message(span_notice("[patron] takes the hand of [player] and studies the palm."))
	if(!do_after(player, play_time, patron) || !can_go_on(patron, player))
		enterprise.fortunes_told -= WEAKREF(player)
		patron.purse -= stake
		pay_coins(player, stake)
		return
	var/lucky = prob(ENTERPRISE_FORTUNE_CHANCE)
	var/list/prophecy = splittext(pick(GLOB.enterprise_folk_lines[lucky ? "fortune_good" : "fortune_bad"]), " = ")
	patron.say(prophecy[1], forced = "fortune")
	if(russian)
		to_chat(player, span_notice("«[prophecy[length(prophecy)]]»"))
	player.apply_status_effect(lucky ? /datum/status_effect/buff/enterprise_fortune : /datum/status_effect/debuff/enterprise_misfortune)

/datum/status_effect/buff/enterprise_fortune
	id = "enterprise_fortune"
	tick_interval = STATUS_EFFECT_NO_TICK
	duration = ENTERPRISE_FORTUNE_TIME
	effectedstats = list(STAT_FORTUNE = 1)
	alert_type = /atom/movable/screen/alert/status_effect/buff/enterprise_fortune

/atom/movable/screen/alert/status_effect/buff/enterprise_fortune
	name = "Good Omen"
	desc = span_nicegreen("The fortune teller saw something good ahead of me.")
	icon_state = "foodbuff"

/datum/status_effect/debuff/enterprise_misfortune
	id = "enterprise_misfortune"
	tick_interval = STATUS_EFFECT_NO_TICK
	duration = ENTERPRISE_FORTUNE_TIME
	effectedstats = list(STAT_FORTUNE = -1)
	alert_type = /atom/movable/screen/alert/status_effect/debuff/enterprise_misfortune

/atom/movable/screen/alert/status_effect/debuff/enterprise_misfortune
	name = "Bad Omen"
	desc = span_warning("The fortune teller saw nothing good ahead of me.")
	icon_state = "debuff"

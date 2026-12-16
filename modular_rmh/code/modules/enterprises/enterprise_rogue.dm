/proc/enterprise_thief_skill(mob/living/thief)
	. = floor(GET_MOB_SKILL_VALUE_OLD(thief, /datum/attribute/skill/misc/stealing))
	if(thief.rogue_sneaking)
		.++
	return max(., 1)

/mob/living/steal_action(atom/A)
	var/obj/structure/fake_machine/enterprise_ledger/ledger = A
	var/mob/living/simple_animal/enterprise_folk/victim = A
	if(!ishuman(src) || !A.Adjacent(src) || (!istype(ledger) && !istype(victim)))
		return ..()
	changeNext_move(mmb_intent ? mmb_intent.clickcd : CLICK_CD_MELEE)
	if(istype(ledger))
		ledger.enterprise?.get_forged(src, ledger)
	else
		victim.get_picked(src)

/datum/enterprise
	var/forged_day = -1
	var/list/datum/weakref/unwelcome = list()

/datum/enterprise/proc/has_owner_here()
	for(var/mind_ref in employees)
		var/datum/enterprise_employee/record = employees[mind_ref]
		if(record.rank >= ENTERPRISE_RANK_PARTNER && !record.dismissed && audience.is_here(record.get_mob()))
			return TRUE
	return FALSE

/datum/enterprise/proc/get_forged(mob/living/carbon/human/thief, atom/ledger)
	var/russian = get_preferred_ui_language(thief) == "ru"
	if(is_staff(thief))
		to_chat(thief, span_warning(russian ? "Портить книгу, в которой записан и мой заработок? Нет уж." : "Spoil the book that keeps my own wages? I think not."))
		return FALSE
	if(!has_owner_here())
		to_chat(thief, span_warning(russian ? "Хозяев таверны сейчас нет: правку сразу свалят на меня." : "The owners are away: any forgery would be pinned on me at once."))
		return FALSE
	if(forged_day == day_count)
		to_chat(thief, span_warning(russian ? "Сегодня в этой книге уже кто-то подправил цифры. Лучше подождать до завтра." : "Somebody has already touched up the numbers here today. Better wait until tomorrow."))
		return FALSE
	if(book_balance <= 0)
		to_chat(thief, span_warning(russian ? "Касса пуста, подправлять нечего." : "The till is empty: there is nothing to touch up."))
		return FALSE
	var/skill = enterprise_thief_skill(thief)
	to_chat(thief, span_notice(russian ? "Я листаю книгу и ищу, где подправить цифры." : "I leaf through the book, looking for numbers to touch up."))
	if(!do_after(thief, max(ENTERPRISE_FORGE_TIME - skill SECONDS, 4 SECONDS), ledger) || forged_day == day_count)
		return FALSE
	forged_day = day_count
	var/roll = rand(1, 20) + skill * 2 + floor(GET_MOB_SKILL_VALUE_OLD(thief, /datum/attribute/skill/labor/mathematics))
	var/clean = roll >= ENTERPRISE_FORGE_CLEAN
	var/share = clean ? ENTERPRISE_FORGE_CLEAN_SHARE : (roll >= ENTERPRISE_FORGE_SLOPPY ? ENTERPRISE_FORGE_SLOPPY_SHARE : 0)
	var/taken = min(round(book_balance * share / 100), ENTERPRISE_FORGE_MAX)
	if(taken > 0)
		book_balance -= taken
		for(var/obj/item/coin/coin as anything in enterprise_make_coins(taken, get_turf(thief)))
			thief.put_in_hands(coin)
	if(!clean)
		scramble_chronicle()
	if(clean)
		to_chat(thief, span_green(russian ? "Цифры сходятся, а [taken] теперь мои. Никто и не заметит." : "The numbers add up, and [taken] is mine now. Nobody will notice."))
	else if(taken > 0)
		to_chat(thief, span_warning(russian ? "Я забираю [taken], но в записях теперь чёрт ногу сломит: это заметят." : "I take [taken], but the records are a mess now: it will be noticed."))
	else
		to_chat(thief, span_warning(russian ? "Я запутываюсь в расчётах и только порчу записи." : "I lose my way in the sums and only spoil the records."))
	thief.adjust_experience(/datum/attribute/skill/misc/stealing, GET_MOB_ATTRIBUTE_VALUE(thief, STAT_INTELLIGENCE) * 2, FALSE)
	log_game("[key_name(thief)] forged the [name] ledger: roll [roll], took [taken].")
	funds_changed()
	return TRUE

/datum/enterprise/proc/scramble_chronicle()
	var/static/list/mixed = list("guest", "who", "paid", "count", "time")
	for(var/field in mixed)
		var/list/values = list()
		for(var/list/entry as anything in chronicle)
			if(!isnull(entry[field]))
				values += entry[field]
		shuffle_inplace(values)
		for(var/list/entry as anything in chronicle)
			if(!isnull(entry[field]))
				entry[field] = popleft(values)
	for(var/list/entry as anything in chronicle)
		entry["smudged"] = TRUE
	note_chronicle("forged")

/mob/living/simple_animal/enterprise_folk
	var/wits = 10
	COOLDOWN_DECLARE(pocket_cooldown)

/mob/living/simple_animal/enterprise_folk/proc/get_pocket()
	return 0

/mob/living/simple_animal/enterprise_folk/proc/empty_pocket(amount)
	return

/mob/living/simple_animal/enterprise_folk/proc/mind_thief(mob/living/carbon/human/thief)
	return

/mob/living/simple_animal/enterprise_folk/proc/get_picked(mob/living/carbon/human/thief)
	if(stat != CONSCIOUS || !enterprise)
		return FALSE
	var/russian = get_preferred_ui_language(thief) == "ru"
	if(thief.get_active_held_item())
		to_chat(thief, span_warning(russian ? "Занятой рукой в чужой карман не залезть." : "I can't pickpocket while my hand is full!"))
		return FALSE
	if(!COOLDOWN_FINISHED(src, pocket_cooldown))
		to_chat(thief, span_warning(russian ? "Сейчас этот карман под присмотром." : "This pocket is being watched right now."))
		return FALSE
	COOLDOWN_START(src, pocket_cooldown, ENTERPRISE_POCKET_COOLDOWN)
	var/skill = enterprise_thief_skill(thief)
	if(!do_after(thief, max(2.5 SECONDS - skill * 0.25 SECONDS, 1 SECONDS), src, progress = FALSE))
		return FALSE
	var/experience = GET_MOB_ATTRIBUTE_VALUE(thief, STAT_INTELLIGENCE)
	if(roll("[skill]d6") < wits)
		thief.adjust_experience(/datum/attribute/skill/misc/stealing, experience / 2, FALSE)
		enterprise.cry_thief(thief, src)
		return FALSE
	var/amount = round(get_pocket() * rand(30, 60) / 100)
	if(amount <= 0)
		to_chat(thief, span_warning(russian ? "В кармане пусто." : "The pocket is empty."))
		return FALSE
	empty_pocket(amount)
	for(var/obj/item/coin/coin as anything in enterprise_make_coins(amount, get_turf(thief)))
		thief.put_in_hands(coin)
	to_chat(thief, span_green(russian ? "Я вытаскиваю [amount]." : "I fish out [amount]."))
	thief.adjust_experience(/datum/attribute/skill/misc/stealing, experience * 1.5, FALSE)
	log_game("[key_name(thief)] picked [amount] from the pocket of [name] in the [enterprise.name].")
	return TRUE

/datum/enterprise/proc/cry_thief(mob/living/carbon/human/thief, mob/living/simple_animal/enterprise_folk/victim)
	victim.setDir(get_dir(victim, thief))
	victim.visible_message(span_danger("[victim] points at [thief]!"), ignored_mobs = list(thief))
	to_chat(thief, span_userdanger(get_preferred_ui_language(thief) == "ru" ? "Меня поймали за руку: [victim] показывает на меня пальцем!" : "I am caught: [victim] points at me!"))
	victim.remark(ENTERPRISE_PATRON_LINE_PICKPOCKET)
	for(var/mob/living/simple_animal/enterprise_folk/onlooker in view(ENTERPRISE_PATRON_SIGHT_RANGE, victim))
		if(onlooker == victim || onlooker.enterprise != src || onlooker.stat != CONSCIOUS)
			continue
		onlooker.setDir(get_dir(onlooker, thief))
		if(prob(ENTERPRISE_CRY_CHANCE))
			onlooker.remark(ENTERPRISE_PATRON_LINE_PICKPOCKET)
	unwelcome |= WEAKREF(thief)
	victim.mind_thief(thief)
	raise_alarm(thief)
	var/known = can_identify(thief)
	note_chronicle("pickpocket", list("who" = known ? thief.real_name : null))
	if(known && prob(ENTERPRISE_WANTED_CHANCE))
		brand(thief, ENTERPRISE_PICKPOCKET_REASON)
		to_chat(thief, span_boldwarning(get_preferred_ui_language(thief) == "ru" ? "Моё лицо запомнили: теперь я в розыске как карманник." : "They remember my face: I am wanted as a pickpocket now."))

/mob/living/simple_animal/enterprise_patron
	var/robbed = FALSE

/mob/living/simple_animal/enterprise_patron/get_pocket()
	return purse

/mob/living/simple_animal/enterprise_patron/empty_pocket(amount)
	purse -= amount
	robbed = TRUE

/mob/living/simple_animal/enterprise_patron/mind_thief(mob/living/carbon/human/thief)
	change_mood(-1, ENTERPRISE_MOOD_CAUSE_ROBBED)

/mob/living/simple_animal/enterprise_patron/proc/miss_purse()
	robbed = FALSE
	remark(ENTERPRISE_PATRON_LINE_ROBBED)
	enterprise?.note_chronicle("guest_robbed", list("guest" = guest_kind))
	change_mood(-2, ENTERPRISE_MOOD_CAUSE_ROBBED)

/mob/living/simple_animal/enterprise_folk/worker/get_pocket()
	return hand ? hand.purse : 0

/mob/living/simple_animal/enterprise_folk/worker/empty_pocket(amount)
	if(hand)
		hand.purse -= amount

/mob/living/simple_animal/enterprise_folk/worker/mind_thief(mob/living/carbon/human/thief)
	hand?.change_mood(-1)

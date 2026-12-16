/datum/erp_preference/bitflag/tavern_advances
	name = "Tavern Advances"
	description = "When a pleasure house shares the roof with a tavern, its guests may make advances to you while you work a shift there: ask for a special service or a special drink, pull you onto a lap, tuck a tip into your bodice. Nothing happens until you agree to it."
	category = "Mobs"
	flags = list(
		"Male guests" = HORNY_MOBS_TAG_MALES,
		"Female guests" = HORNY_MOBS_TAG_FEMALES,
	)
	flag_descriptions = list(
		"Male guests" = "Men among the guests may make advances to you.",
		"Female guests" = "Women among the guests may make advances to you.",
	)

/datum/enterprise
	var/list/annex_types = list()
	var/list/datum/enterprise_annex/annexes
	var/list/favour_fees = list(15, 40, 90, 200)

/datum/enterprise/proc/get_annexes()
	if(isnull(annexes))
		annexes = list()
		for(var/annex_type in annex_types)
			var/datum/enterprise_annex/annex = new annex_type
			annexes[annex.id] = annex
	return annexes

/datum/enterprise/proc/has_annex(id)
	var/datum/enterprise_annex/annex = get_annexes()[id]
	return annex ? annex.is_docked(src) : FALSE

/datum/enterprise/proc/get_annex_data(mob/user)
	return list(
		"docked" = has_annex(ENTERPRISE_ANNEX_PLEASURE),
		"allowed" = !!user?.get_erp_pref(/datum/erp_preference/bitflag/tavern_advances),
	)

/datum/enterprise_annex
	abstract_type = /datum/enterprise_annex
	var/id
	var/list/purposes = list()

/datum/enterprise_annex/proc/is_docked(datum/enterprise/host)
	for(var/datum/enterprise_room/room as anything in host.rooms)
		if(room.template?.id in purposes)
			return TRUE
	return FALSE

/datum/enterprise_annex/pleasure_house
	id = ENTERPRISE_ANNEX_PLEASURE
	purposes = list(ENTERPRISE_PURPOSE_HORNY_ROOM)

/mob/living/simple_animal/enterprise_patron
	var/datum/enterprise_proposal/proposal
	var/special_wish = FALSE
	var/static/list/advance_lines = list(
		ENTERPRISE_PATRON_LINE_TURNED_DOWN = list(
			"A pity. Another time, then.",
			"Ah, well. No harm in asking.",
		),
		ENTERPRISE_PATRON_LINE_PLEASED = list(
			"You are the jewel of this house.",
			"I shall be back, and not for the ale.",
		),
	)

/mob/living/simple_animal/enterprise_patron/proc/remark_advance(kind)
	var/list/choices = advance_lines[kind]
	if(length(choices))
		remarks += pick(choices)

/mob/living/simple_animal/enterprise_patron/proc/may_court(mob/living/carbon/human/worker)
	if(!istype(worker) || !shift || !enterprise?.has_annex(ENTERPRISE_ANNEX_PLEASURE))
		return FALSE
	var/allowed = worker.get_erp_pref(/datum/erp_preference/bitflag/tavern_advances)
	return !!(allowed & (gender == MALE ? HORNY_MOBS_TAG_MALES : HORNY_MOBS_TAG_FEMALES))

/mob/living/simple_animal/enterprise_patron/proc/get_favour_fee(share)
	return round(enterprise.favour_fees[guest_status + 1] * share / 100)

/mob/living/simple_animal/enterprise_patron/proc/tuck_coins(mob/living/carbon/human/worker, list/obj/item/coin/coins)
	var/obj/item/organ/bosom = worker.getorganslot(ORGAN_SLOT_BREASTS)
	if(!bosom)
		return FALSE
	for(var/obj/item/coin/coin as anything in coins)
		var/answer = SEND_SIGNAL(bosom, COMSIG_BODYSTORAGE_TRY_INSERT, coin, STORAGE_LAYER_INNER, FALSE)
		if(answer == INSERT_FEEDBACK_OK || answer == INSERT_FEEDBACK_ALMOST_FULL)
			. = TRUE
			coins -= coin

/mob/living/simple_animal/enterprise_patron/proc/pay_favour(mob/living/carbon/human/worker, amount)
	var/paid = spend(amount)
	if(paid <= 0)
		return 0
	var/russian = get_preferred_ui_language(worker) == "ru"
	var/list/obj/item/coin/coins = enterprise_make_coins(paid, get_turf(worker))
	if(tuck_coins(worker, coins))
		to_chat(worker, span_notice(russian ? "Гость прячет монеты мне за корсаж: [paid]." : "The guest tucks coins into my bodice: [paid]."))
	else
		to_chat(worker, span_notice(russian ? "Гость платит мне: [paid]." : "The guest pays me: [paid]."))
	for(var/obj/item/coin/coin as anything in coins)
		worker.put_in_hands(coin)
	if(shift)
		shift.tips += paid
	playsound(src, 'sound/foley/coins1.ogg', 50, TRUE, -2)
	return paid

/datum/enterprise_proposal
	var/datum/enterprise_prank/advance/advance
	var/mob/living/simple_animal/enterprise_patron/patron
	var/datum/weakref/worker_ref
	var/answered = FALSE

/datum/enterprise_proposal/New(datum/enterprise_prank/advance/advance, mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/worker)
	src.advance = advance
	src.patron = patron
	worker_ref = WEAKREF(worker)
	RegisterSignal(patron, COMSIG_PARENT_QDELETING, PROC_REF(on_patron_gone))
	QDEL_IN(src, ENTERPRISE_PROPOSAL_TIME)
	var/russian = get_preferred_ui_language(worker) == "ru"
	var/link = "byond://?src=[REF(patron)];enterprise_answer"
	to_chat(worker, span_notice("[advance.get_offer(russian)] <a href='[link]=yes'>[russian ? "Согласиться" : "Agree"]</a> <a href='[link]=no'>[russian ? "Отказать" : "Refuse"]</a>"))

/datum/enterprise_proposal/Destroy()
	if(patron)
		UnregisterSignal(patron, COMSIG_PARENT_QDELETING)
		if(patron.proposal == src)
			patron.proposal = null
	patron = null
	advance = null
	return ..()

/datum/enterprise_proposal/proc/on_patron_gone(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/enterprise_proposal/proc/answer(mob/living/carbon/human/worker, agreed)
	if(answered || QDELETED(src) || worker_ref?.resolve() != worker || patron.leaving || !patron.may_court(worker))
		return FALSE
	answered = TRUE
	var/datum/enterprise_prank/advance/asked = advance
	var/mob/living/simple_animal/enterprise_patron/asker = patron
	qdel(src)
	if(agreed)
		log_game("[key_name(worker)] agreed to the '[asked.id]' advance of [asker.name].")
		INVOKE_ASYNC(asked, TYPE_PROC_REF(/datum/enterprise_prank/advance, accept), asker, worker)
	else
		asked.refuse(asker, worker)
	return TRUE

/datum/enterprise_prank/advance
	abstract_type = /datum/enterprise_prank/advance
	weight = 20
	annoying = FALSE
	var/reach = 2
	var/pause = 10 SECONDS
	var/fee_share = 100
	var/mood_gain = 1
	var/warmth = 0
	var/offer_ru
	var/offer_en
	var/list/lines = list()

/datum/enterprise_prank/advance/proc/get_offer(russian)
	return russian ? offer_ru : offer_en

/datum/enterprise_prank/advance/suits(mob/living/simple_animal/enterprise_patron/patron)
	return suits_role(patron) && !patron.proposal && !patron.special_wish && find_admired(patron)

/datum/enterprise_prank/advance/proc/find_admired(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = patron.find_worker(reach)
	return patron.may_court(worker) ? worker : null

/datum/enterprise_prank/advance/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = find_admired(patron)
	if(!worker)
		return FALSE
	patron.remarks += pick(lines)
	patron.proposal = new(src, patron, worker)
	return TRUE

/datum/enterprise_prank/advance/proc/accept(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/worker)
	worker.visible_message(span_notice("[worker] turns all attention to [patron] for a while."))
	if(patron.meal_order?.deadline)
		patron.meal_order.deadline += pause
	if(!do_after(worker, pause, patron) || QDELETED(patron) || QDELETED(worker) || patron.leaving)
		return FALSE
	complete(patron, worker)
	return TRUE

/datum/enterprise_prank/advance/proc/complete(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/worker)
	patron.change_mood(mood_gain, ENTERPRISE_MOOD_CAUSE_COMPANY)
	patron.remark_advance(ENTERPRISE_PATRON_LINE_PLEASED)
	patron.pay_favour(worker, patron.get_favour_fee(fee_share))
	if(warmth)
		SEND_SIGNAL(worker, COMSIG_SEX_ADJUST_AROUSAL, warmth)

/datum/enterprise_prank/advance/proc/refuse(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/worker)
	patron.remark_advance(ENTERPRISE_PATRON_LINE_TURNED_DOWN)
	if(patron.is_unruly())
		patron.change_mood(-1, ENTERPRISE_MOOD_CAUSE_REFUSED)

/datum/enterprise_prank/advance/service
	id = "service"
	roles = list("bar", "waitress")
	pause = 15 SECONDS
	mood_gain = 2
	warmth = 10
	offer_ru = "Гость просит об особой услуге и готов за неё заплатить."
	offer_en = "The guest asks for a special service and is ready to pay for it."
	lines = list(
		"I hear this house offers more than ale. Care to show me?",
		"Could I buy a little of your time as well?",
	)

/datum/enterprise_prank/advance/boldness
	id = "boldness"
	weight = 10
	roles = list("bar", "waitress")
	pause = 15 SECONDS
	fee_share = 150
	mood_gain = 2
	warmth = 15
	offer_ru = "Гость потерял всякий стыд и просит об особой услуге прямо здесь, при всех."
	offer_en = "The guest has lost all shame and asks for a special service right here, in plain view."
	lines = list(
		"Right here, right now. Let them look!",
		"I cannot wait until we find a room!",
	)

/datum/enterprise_prank/advance/boldness/suits(mob/living/simple_animal/enterprise_patron/patron)
	return patron.is_unruly() && ..()

/datum/enterprise_prank/advance/lap
	id = "lap"
	roles = list("waitress")
	pause = 8 SECONDS
	fee_share = 40
	warmth = 5
	offer_ru = "Гость тянет меня к себе на колени."
	offer_en = "The guest pulls me towards their lap."
	lines = list(
		"You have been on your feet all day. Sit with me a while.",
		"There is room right here, if you are tired.",
	)

/datum/enterprise_prank/advance/undress
	id = "undress"
	roles = list("bar", "waitress")
	pause = 3 SECONDS
	fee_share = 60
	offer_ru = "Гость просит меня снять верхнюю одежду."
	offer_en = "The guest asks me to take off my outer clothes."
	lines = list(
		"It is warm in here. Would you not take something off?",
		"A coin says you look even better without that.",
	)

/datum/enterprise_prank/advance/undress/proc/get_worn(mob/living/carbon/human/worker)
	return worker.wear_armor || worker.wear_shirt

/datum/enterprise_prank/advance/undress/find_admired(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = ..()
	return (worker && get_worn(worker)) ? worker : null

/datum/enterprise_prank/advance/undress/complete(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/worker)
	var/obj/item/worn = get_worn(worker)
	if(!worn || !worker.dropItemToGround(worn))
		return
	worker.put_in_hands(worn)
	return ..()

/datum/enterprise_prank/advance/special_drink
	id = "special_drink"
	weight = 10
	roles = list("bar", "waitress")
	offer_ru = "Гость просит особый напиток, который есть только у меня."
	offer_en = "The guest asks for a special drink that only I can give."
	lines = list(
		"They say the best drink here is not on the menu. It is yours.",
		"Something special, if you understand me. From you.",
	)

/datum/enterprise_prank/advance/special_drink/get_offer(russian)
	return ..() + (russian ? " Нужно не меньше [ENTERPRISE_SPECIAL_PORTION] ед. в любой посуде." : " It takes at least [ENTERPRISE_SPECIAL_PORTION] units in any vessel.")

/datum/enterprise_prank/advance/special_drink/suits(mob/living/simple_animal/enterprise_patron/patron)
	return patron.meal_order?.state == ENTERPRISE_ORDER_STATE_MEAL && patron.meal_order.can_repeat() && ..()

/datum/enterprise_prank/advance/special_drink/accept(mob/living/simple_animal/enterprise_patron/patron, mob/living/carbon/human/worker)
	patron.special_wish = TRUE
	to_chat(worker, span_notice(get_preferred_ui_language(worker) == "ru" ? "Гость допьёт своё и будет ждать особый напиток." : "The guest will finish and then wait for the special drink."))
	return TRUE

/datum/enterprise_prank/advance/pat
	id = "pat"
	roles = list("waitress")
	reach = 1
	weight = 15

/datum/enterprise_prank/advance/pat/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = find_admired(patron)
	if(!worker)
		return FALSE
	patron.setDir(get_dir(patron, worker))
	worker.visible_message(span_notice("[patron] gives [worker] a cheeky pat on the rear in passing."), span_notice(get_preferred_ui_language(worker) == "ru" ? "Гость на ходу шлёпает меня пониже спины." : "[patron] gives me a cheeky pat on the rear."))
	playsound(worker, 'sound/foley/slap.ogg', 40, TRUE)
	if(prob(ENTERPRISE_PAT_TIP_CHANCE))
		patron.pay_favour(worker, rand(1, 3))
	return TRUE

/datum/enterprise_order/special_drink
	state = ENTERPRISE_ORDER_STATE_WAIT
	drink_type = /datum/reagent/consumable/milk
	drink_name = "special drink"
	meal_time = ENTERPRISE_BAR_DRINK_TIME
	meal_emote = "drinks."
	thanks_line = ENTERPRISE_PATRON_LINE_BAR_THANKS
	late_line = ENTERPRISE_PATRON_LINE_BAR_LATE
	requests = list(
		"And now, the %WHAT.",
		"I am ready for my %WHAT.",
	)

/datum/enterprise_order/special_drink/get_stay_chance()
	return 100

/datum/enterprise_order/special_drink/get_portion()
	return ENTERPRISE_SPECIAL_PORTION

/datum/enterprise_order/special_drink/holds_drink(obj/item/thing)
	if(!istype(thing, /obj/item/reagent_containers) || istype(thing, /obj/item/reagent_containers/food) || !thing.reagents)
		return FALSE
	var/amount = 0
	for(var/datum/reagent/held as anything in thing.reagents.reagent_list)
		if(held.is_body_fluid())
			amount += held.volume
	return amount >= ENTERPRISE_SPECIAL_PORTION

/datum/enterprise_order/special_drink/judge_drink(obj/item/reagent_containers/cup)
	return 2

/datum/enterprise_order/special_drink/drink_from(obj/item/reagent_containers/cup)
	var/left = ENTERPRISE_SPECIAL_PORTION
	for(var/datum/reagent/held as anything in cup.reagents.reagent_list.Copy())
		if(left <= 0)
			break
		if(!held.is_body_fluid())
			continue
		var/amount = min(left, held.volume)
		cup.reagents.remove_reagent(held.type, amount)
		left -= amount
	bill += patron.get_favour_fee(100) / ENTERPRISE_ORDER_PRICE_MULTIPLIER
	drunk = TRUE

/datum/enterprise_shift/proc/make_next_order(mob/living/simple_animal/enterprise_patron/patron)
	if(!patron.special_wish)
		return make_order(patron)
	patron.special_wish = FALSE
	var/datum/enterprise_order/special_drink/order = new(patron, enterprise)
	order.goal = patron.get_goal()
	order.wait_time = wait
	patron.meal_order = order
	return order

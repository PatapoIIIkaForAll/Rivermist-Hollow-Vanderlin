#define ENTERPRISE_COURT_REACH 2
#define ENTERPRISE_COURT_PAUSE (5 SECONDS)
#define ENTERPRISE_COURT_REBUFF_TIME (10 MINUTES)
#define ENTERPRISE_COURT_REBUFF_LIMIT 3
#define ENTERPRISE_COURT_SHUN_TIME (30 MINUTES)
#define ENTERPRISE_COURT_AWAY_TIME (30 SECONDS)
#define ENTERPRISE_COURT_FONDNESS_MAX 10
#define ENTERPRISE_DEN_WAIT (60 SECONDS)
#define ENTERPRISE_TRYST_TIME (30 SECONDS)
#define ENTERPRISE_TRYST_MUTUAL_TIME (60 SECONDS)
#define ENTERPRISE_TRYST_PACE (0.8 SECONDS)
#define ENTERPRISE_TRYST_IDLE (3 SECONDS)
#define ENTERPRISE_TRYST_DECAY 2
#define ENTERPRISE_TRYST_FULL 100
#define ENTERPRISE_TRYST_TIP_SHARE 40
#define ENTERPRISE_TRYST_TIP_MIN 10
#define ENTERPRISE_TRYST_YIELD "yield"

/datum/erp_preference/bitflag/tavern_courting
	name = "Courting Tavern Hands"
	description = "You may court a tavern's hired hands: pay a compliment, flirt, steal a kiss, ask them to slip away with you. It stays suggestive. Slipping away opens a short game: bring the hand to ecstasy before the moment passes, and a pleased hand may tip you generously. A hand answers by temper and by how fond of you they are, and turns you down when they are not; pressing after three refusals calls the bouncer. In sight of others it is public indecency: guests take offence and the bouncer is called. In a pleasure room joined to the tavern anything goes, and the aim is ecstasy for both of you."
	category = "Mobs"
	flags = list(
		"Male hands" = HORNY_MOBS_TAG_MALES,
		"Female hands" = HORNY_MOBS_TAG_FEMALES,
	)
	flag_descriptions = list(
		"Male hands" = "You may court men among the tavern's hired hands.",
		"Female hands" = "You may court women among the tavern's hired hands.",
	)

/datum/stress_event/enterprise_courted
	timer = 20 MINUTES
	stress_change = -1
	desc = span_green("Someone at the tavern is fond of me.")

/datum/stress_event/enterprise_tryst
	timer = 60 MINUTES
	stress_change = -2
	desc = span_green("A stolen hour at the tavern.")

/datum/enterprise
	var/court_bold = 8
	var/list/court_needs = list(
		ENTERPRISE_COURT_COMPLIMENT = 0,
		ENTERPRISE_COURT_FLIRT = 2,
		ENTERPRISE_COURT_KISS = 4,
		ENTERPRISE_COURT_TRYST = 6,
	)
	var/list/court_waits = list(
		ENTERPRISE_COURT_COMPLIMENT = 2 MINUTES,
		ENTERPRISE_COURT_FLIRT = 3 MINUTES,
		ENTERPRISE_COURT_KISS = 5 MINUTES,
		ENTERPRISE_COURT_TRYST = 10 MINUTES,
	)
	var/list/temper_shifts = list("flirty" = -1, "gruff" = 2)
	var/list/tryst_gains = list("whisper" = 8, "kiss" = 10, "caress" = 12, "embrace" = 9, "tease" = 14)
	var/list/tryst_favourites = list("calm" = "whisper", "cheerful" = "embrace", "flirty" = "tease", "gruff" = "caress")

/datum/enterprise/proc/report_indecency(mob/living/carbon/human/offender, mob/living/partner)
	var/chased = raise_alarm(offender)
	note_chronicle("indecency", list("who" = offender.real_name, "hand" = partner.name))
	for(var/mob/living/simple_animal/enterprise_patron/patron in viewers(ENTERPRISE_PATRON_SIGHT_RANGE, offender))
		if(patron.stat == CONSCIOUS)
			patron.remark(ENTERPRISE_PATRON_LINE_INDECENCY)
			patron.change_mood(-1, ENTERPRISE_MOOD_CAUSE_INDECENCY)
	log_game("[name]: [key_name(offender)] slipped away with [partner.name] in sight of others.")
	var/russian = get_preferred_ui_language(offender) == "ru"
	to_chat(offender, span_boldwarning(russian \
		? "Нас видели. Непристойность на людях: гости возмущены[chased ? ", сюда идёт вышибала" : ""]." \
		: "We were seen. Indecency in public: the guests are outraged[chased ? ", and the bouncer is on the way" : ""]."))

/datum/enterprise/proc/is_den(atom/place)
	var/datum/enterprise_room/room = get_room(place)
	return room?.template?.id == ENTERPRISE_PURPOSE_HORNY_ROOM

/datum/enterprise/proc/find_den_spot()
	if(!has_annex(ENTERPRISE_ANNEX_PLEASURE))
		return null
	for(var/datum/enterprise_room/room as anything in rooms)
		if(room.template?.id != ENTERPRISE_PURPOSE_HORNY_ROOM)
			continue
		for(var/turf/open/spot in room.turfs)
			if(!spot.is_blocked_turf() && !(locate(/obj/structure/chair) in spot))
				return spot
	return null

/datum/enterprise_hand
	var/alist/fondness = alist()
	var/alist/court_next = alist()
	var/alist/court_grown = alist()
	var/alist/rebuffs = alist()
	var/alist/shunned = alist()
	var/away_until = 0
	var/courted_day = -1
	var/datum/enterprise_tryst/tryst

/datum/enterprise_hand/proc/may_be_courted_by(mob/living/carbon/human/suitor)
	if(!istype(suitor) || !on_duty || !body || body.leaving)
		return FALSE
	var/allowed = suitor.get_erp_pref(/datum/erp_preference/bitflag/tavern_courting)
	return !!(allowed & (gender == MALE ? HORNY_MOBS_TAG_MALES : HORNY_MOBS_TAG_FEMALES))

/datum/enterprise_hand/proc/get_fondness(mob/living/suitor)
	return fondness[suitor.real_name] || 0

/datum/enterprise_hand/proc/get_court_need(step)
	if(step == ENTERPRISE_COURT_COMPLIMENT)
		return enterprise.court_needs[step]
	return enterprise.court_needs[step] + (enterprise.temper_shifts[temper] || 0)

/datum/enterprise_hand/proc/get_court_text(mob/living/carbon/human/suitor)
	. = list()
	if(!may_be_courted_by(suitor))
		return
	var/russian = get_preferred_ui_language(suitor) == "ru"
	var/static/list/feelings = list("reserved", "friendly", "warm", "fond", "smitten")
	var/static/list/feelings_ru = list("сдержанно", "приветливо", "тепло", "с нежностью", "без ума")
	var/index = clamp(round((get_fondness(suitor) + 2) / 2), 1, length(feelings))
	. += span_info(russian ? "Относится ко мне [feelings_ru[index]]." : "Treats me in a [feelings[index]] way.")
	var/static/list/steps = list(ENTERPRISE_COURT_COMPLIMENT, ENTERPRISE_COURT_FLIRT, ENTERPRISE_COURT_KISS, ENTERPRISE_COURT_TRYST)
	var/static/list/labels = list("Pay a compliment", "Flirt", "Kiss", "Slip away together")
	var/static/list/labels_ru = list("Сделать комплимент", "Пофлиртовать", "Поцеловать", "Уединиться")
	var/list/links = list()
	for(var/index_step in 1 to length(steps))
		links += "<a href='byond://?src=[REF(body)];enterprise_court=[steps[index_step]]'>[russian ? labels_ru[index_step] : labels[index_step]]</a>"
	. += jointext(links, " · ")

/datum/enterprise_hand/proc/court(mob/living/carbon/human/suitor, step)
	if(!(step in enterprise.court_needs) || !may_be_courted_by(suitor))
		return FALSE
	var/russian = get_preferred_ui_language(suitor) == "ru"
	var/who = suitor.real_name
	if(world.time < court_next[who])
		return FALSE
	court_next[who] = world.time + ENTERPRISE_COURT_PAUSE
	if((step == ENTERPRISE_COURT_KISS || step == ENTERPRISE_COURT_TRYST) && get_dist(suitor, body) > 1)
		to_chat(suitor, span_warning(russian ? "Для этого надо подойти вплотную." : "I have to come right up close for that."))
		return FALSE
	if(world.time < shunned[who])
		body.remark(ENTERPRISE_WORK_LINE_BACK_OFF)
		return FALSE
	if(resting || tryst || world.time < away_until || body.floored_until || istype(body.chore, /datum/enterprise_chore/tryst))
		to_chat(suitor, span_warning(russian ? "[name] сейчас не до того." : "[name] has no time for that now."))
		return FALSE
	body.setDir(get_dir(body, suitor))
	show_court(suitor, step, russian)
	if(get_fondness(suitor) < get_court_need(step) || (step != ENTERPRISE_COURT_COMPLIMENT && mood < ENTERPRISE_MOOD_NEUTRAL))
		rebuff(suitor)
		return FALSE
	if(step == ENTERPRISE_COURT_TRYST)
		return slip_away(suitor, russian)
	body.remark("[ENTERPRISE_WORK_LINE_COURT][step]")
	grow_fondness(suitor, step)
	if(step != ENTERPRISE_COURT_COMPLIMENT)
		suitor.add_stress(/datum/stress_event/enterprise_courted)
		cheer_up()
	return TRUE

/datum/enterprise_hand/proc/show_court(mob/living/carbon/human/suitor, step, russian)
	switch(step)
		if(ENTERPRISE_COURT_COMPLIMENT)
			suitor.visible_message(span_notice("[suitor] pays [body] a compliment."), span_notice(russian ? "Я делаю комплимент: [name]." : "I pay [name] a compliment."))
		if(ENTERPRISE_COURT_FLIRT)
			suitor.visible_message(span_notice("[suitor] flirts with [body]."), span_notice(russian ? "Я флиртую: [name]." : "I flirt with [name]."))
		if(ENTERPRISE_COURT_KISS)
			suitor.visible_message(span_notice("[suitor] leans in to kiss [body]."), span_notice(russian ? "Я тянусь поцеловать: [name]." : "I lean in to kiss [name]."))
		if(ENTERPRISE_COURT_TRYST)
			to_chat(suitor, span_notice(russian ? "Я шепчу на ухо, не уйти ли нам вдвоём: [name]." : "I whisper to [name]: shall we slip away?"))

/datum/enterprise_hand/proc/grow_fondness(mob/living/suitor, step)
	var/who = suitor.real_name
	rebuffs -= who
	var/key = "[who] [step]"
	if(world.time < court_grown[key])
		return FALSE
	court_grown[key] = world.time + enterprise.court_waits[step]
	fondness[who] = min(get_fondness(suitor) + 1, ENTERPRISE_COURT_FONDNESS_MAX)
	return TRUE

/datum/enterprise_hand/proc/cheer_up()
	if(courted_day == enterprise.day_count)
		return FALSE
	courted_day = enterprise.day_count
	return change_mood(1)

/datum/enterprise_hand/proc/rebuff(mob/living/carbon/human/suitor)
	var/who = suitor.real_name
	var/list/record = rebuffs[who]
	if(!record || world.time >= record[2])
		record = list(0, world.time + ENTERPRISE_COURT_REBUFF_TIME)
	record[1] = record[1] + 1
	rebuffs[who] = record
	if(record[1] < ENTERPRISE_COURT_REBUFF_LIMIT)
		body.remark(ENTERPRISE_WORK_LINE_COURT_REFUSE)
		return FALSE
	rebuffs -= who
	shunned[who] = world.time + ENTERPRISE_COURT_SHUN_TIME
	fondness[who] = 0
	body.remark(ENTERPRISE_WORK_LINE_BACK_OFF)
	change_mood(-1)
	enterprise.note_chronicle("hand_harassed", list("who" = who, "hand" = name))
	var/chased = enterprise.raise_alarm(suitor)
	var/russian = get_preferred_ui_language(suitor) == "ru"
	to_chat(suitor, span_warning(russian \
		? "Мне трижды отказали, а я не отстаю. Теперь [name] знать меня не хочет[chased ? ", и сюда зовут вышибалу" : ""]." \
		: "I was turned down three times and kept pressing. Now [name] wants nothing to do with me[chased ? ", and the bouncer is called" : ""]."))
	return TRUE

/datum/enterprise_hand/proc/slip_away(mob/living/carbon/human/suitor, russian)
	var/turf/den = enterprise.find_den_spot()
	if(den)
		if(enterprise.is_den(body) && enterprise.is_den(suitor))
			return !!begin_tryst(suitor, TRUE)
		body.remark(ENTERPRISE_WORK_LINE_LEAD)
		body.take_chore(new /datum/enterprise_chore/tryst(src, suitor, den))
		to_chat(suitor, span_notice(russian ? "[name] кивает мне идти следом в комнату утех." : "[name] nods for me to follow to the pleasure room."))
		return TRUE
	var/mob/living/witness = enterprise.find_witness(body, suitor)
	if(witness && temper != "flirty" && get_fondness(suitor) < enterprise.court_bold)
		body.remark(ENTERPRISE_WORK_LINE_NOT_HERE)
		return FALSE
	if(witness && !enterprise.audience.agrees(suitor, \
		russian ? "Нас видят. На людях это непристойность, гости возмутятся. Всё равно?" : "We are being watched. In public this is indecency, and the guests take offence. Go on anyway?", \
		russian ? "На людях" : "In public", russian ? "Всё равно" : "Go on", russian ? "Не здесь" : "Not here"))
		return FALSE
	if(QDELETED(body) || QDELETED(suitor) || get_dist(suitor, body) > 1 || !may_be_courted_by(suitor) || tryst)
		return FALSE
	if(!begin_tryst(suitor, FALSE))
		return FALSE
	if(witness)
		enterprise.report_indecency(suitor, body)
	return TRUE

/datum/enterprise_hand/proc/begin_tryst(mob/living/carbon/human/suitor, mutual)
	if(tryst || QDELETED(body) || QDELETED(suitor))
		return null
	tryst = new(src, suitor, mutual)
	return tryst

/datum/enterprise_hand/proc/tip_suitor(mob/living/carbon/human/suitor)
	var/amount = min(purse, max(ENTERPRISE_TRYST_TIP_MIN, round(purse * ENTERPRISE_TRYST_TIP_SHARE / 100)))
	if(amount <= 0)
		return 0
	purse -= amount
	for(var/obj/item/coin/coin as anything in enterprise_make_coins(amount, get_turf(suitor)))
		suitor.put_in_hands(coin)
	playsound(body, 'sound/foley/coins1.ogg', 50, TRUE, -2)
	return amount

/datum/enterprise_chore/tryst
	id = "tryst"
	duration = ENTERPRISE_DEN_WAIT
	fixed_time = TRUE
	effort = 0
	var/datum/weakref/suitor_ref
	var/met = FALSE

/datum/enterprise_chore/tryst/New(datum/enterprise_hand/hand, mob/living/carbon/human/suitor, turf/den)
	..()
	suitor_ref = WEAKREF(suitor)
	spot = den

/datum/enterprise_chore/tryst/keep()
	var/mob/living/carbon/human/suitor = suitor_ref?.resolve()
	if(met || !suitor || suitor.z != worker.z || get_dist(suitor, worker) > 1 || !hand.enterprise.is_den(suitor))
		return
	met = TRUE
	done_at = world.time
	hand.begin_tryst(suitor, TRUE)

/datum/enterprise_chore/tryst/give_up()
	if(!met)
		worker.remark(ENTERPRISE_WORK_LINE_DEN_CANCEL)

/datum/enterprise_chore/tryst/finish()
	give_up()
	return TRUE

/datum/enterprise_tryst
	var/datum/enterprise_hand/hand
	var/mob/living/carbon/human/suitor
	var/mob/living/simple_animal/enterprise_folk/worker/partner
	var/mutual = FALSE
	var/partner_pct = 0
	var/own_pct = 0
	var/last
	var/last_at = 0
	var/next_step = 0
	var/ends_at = 0
	var/halfway = FALSE
	var/over = FALSE
	var/timer_id

/datum/enterprise_tryst/New(datum/enterprise_hand/hand, mob/living/carbon/human/suitor, mutual)
	src.hand = hand
	src.suitor = suitor
	src.mutual = mutual
	partner = hand.body
	var/limit = mutual ? ENTERPRISE_TRYST_MUTUAL_TIME : ENTERPRISE_TRYST_TIME
	ends_at = world.time + limit
	last_at = world.time
	hand.away_until = ends_at + ENTERPRISE_COURT_AWAY_TIME
	partner.drop_chore()
	partner.halt()
	partner.setDir(get_dir(partner, suitor))
	timer_id = addtimer(CALLBACK(src, PROC_REF(finish), FALSE), limit, TIMER_STOPPABLE)
	var/russian = get_preferred_ui_language(suitor) == "ru"
	to_chat(suitor, span_notice(russian ? "Мы остаёмся вдвоём. Времени немного." : "We are alone together. There is little time."))
	ui_interact(suitor)

/datum/enterprise_tryst/Destroy()
	if(timer_id)
		deltimer(timer_id)
	SStgui.close_uis(src)
	if(hand?.tryst == src)
		hand.tryst = null
	hand = null
	suitor = null
	partner = null
	return ..()

/datum/enterprise_tryst/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "EnterpriseTryst")
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/enterprise_tryst/ui_state(mob/user)
	return GLOB.always_state

/datum/enterprise_tryst/ui_data(mob/user)
	var/list/steps = list()
	for(var/id in hand?.enterprise.tryst_gains)
		steps += id
	if(mutual)
		steps += ENTERPRISE_TRYST_YIELD
	return list(
		"language" = get_preferred_ui_language(user),
		"partner" = partner?.name,
		"mutual" = mutual,
		"partner_pct" = round(partner_pct),
		"own_pct" = round(own_pct),
		"left" = max(0, round((ends_at - world.time) / (1 SECONDS))),
		"last" = last,
		"steps" = steps,
	)

/datum/enterprise_tryst/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || over || ui.user != suitor)
		return
	switch(action)
		if("step")
			return take_step("[params["id"]]")
		if("leave")
			finish(FALSE)
			return FALSE

/datum/enterprise_tryst/ui_close(mob/user)
	if(!over && user == suitor)
		finish(FALSE)

/datum/enterprise_tryst/proc/cool_off()
	var/idle = world.time - last_at - ENTERPRISE_TRYST_IDLE
	if(idle <= 0)
		return
	var/lost = idle / (1 SECONDS) * ENTERPRISE_TRYST_DECAY
	partner_pct = max(0, partner_pct - lost)
	own_pct = max(0, own_pct - lost)

/datum/enterprise_tryst/proc/take_step(id)
	if(world.time < next_step)
		return FALSE
	var/list/gains = hand.enterprise.tryst_gains
	if(!(id in gains) && !(mutual && id == ENTERPRISE_TRYST_YIELD))
		return FALSE
	if(QDELETED(partner) || QDELETED(suitor) || suitor.stat != CONSCIOUS || get_dist(suitor, partner) > 1)
		finish(FALSE)
		return FALSE
	next_step = world.time + ENTERPRISE_TRYST_PACE
	cool_off()
	var/boost = 1 + hand.get_fondness(suitor) / (ENTERPRISE_COURT_FONDNESS_MAX * 2)
	if(id == last)
		boost *= 0.5
	if(id == ENTERPRISE_TRYST_YIELD)
		own_pct += gains["tease"] * boost
		partner_pct += gains["whisper"] * boost * 0.5
	else
		if(hand.enterprise.tryst_favourites[hand.temper] == id)
			boost *= 1.5
		partner_pct += gains[id] * boost
		if(mutual)
			own_pct += gains[id] * boost * 0.6
	partner_pct = min(partner_pct, ENTERPRISE_TRYST_FULL)
	own_pct = min(own_pct, ENTERPRISE_TRYST_FULL)
	last = id
	last_at = world.time
	if(!halfway && partner_pct >= ENTERPRISE_TRYST_FULL / 2)
		halfway = TRUE
		partner.remark(ENTERPRISE_WORK_LINE_TRYST_HALFWAY)
	if(partner_pct >= ENTERPRISE_TRYST_FULL && (!mutual || own_pct >= ENTERPRISE_TRYST_FULL))
		finish(TRUE)
	return TRUE

/datum/enterprise_tryst/proc/finish(success)
	if(over)
		return
	over = TRUE
	var/russian = get_preferred_ui_language(suitor) == "ru"
	if(success && hand && !QDELETED(suitor))
		hand.away_until = world.time + ENTERPRISE_COURT_AWAY_TIME
		hand.change_mood(ENTERPRISE_MOOD_GREAT - hand.mood)
		hand.grow_fondness(suitor, ENTERPRISE_COURT_TRYST)
		suitor.add_stress(/datum/stress_event/enterprise_tryst)
		partner?.remark(ENTERPRISE_WORK_LINE_TRYST_DONE)
		var/tip = hand.tip_suitor(suitor)
		to_chat(suitor, span_notice(russian ? "Остальное остаётся между нами.[tip ? " [hand.name] вкладывает мне в руку [tip]." : ""]" : "The rest stays between us.[tip ? " [hand.name] presses [tip] into my hand." : ""]"))
	else if(hand)
		hand.away_until = world.time
		partner?.remark(ENTERPRISE_WORK_LINE_TRYST_FAIL)
		if(!QDELETED(suitor))
			to_chat(suitor, span_notice(russian ? "Момент упущен." : "The moment is gone."))
	qdel(src)

/mob/living/simple_animal/enterprise_folk/worker/Topic(href, href_list)
	. = ..()
	var/step = href_list["enterprise_court"]
	if(!step || !hand || !enterprise)
		return
	var/mob/living/carbon/human/suitor = usr
	if(!istype(suitor) || suitor.stat != CONSCIOUS || suitor.z != z)
		return
	if(get_dist(suitor, src) > ENTERPRISE_COURT_REACH || !can_see(suitor, src, ENTERPRISE_COURT_REACH))
		to_chat(suitor, span_warning(get_preferred_ui_language(suitor) == "ru" ? "Отсюда не дотянуться, надо подойти ближе." : "Too far away; I have to come closer."))
		return
	hand.court(suitor, step)

#undef ENTERPRISE_COURT_REACH
#undef ENTERPRISE_COURT_PAUSE
#undef ENTERPRISE_COURT_REBUFF_TIME
#undef ENTERPRISE_COURT_REBUFF_LIMIT
#undef ENTERPRISE_COURT_SHUN_TIME
#undef ENTERPRISE_COURT_AWAY_TIME
#undef ENTERPRISE_COURT_FONDNESS_MAX
#undef ENTERPRISE_DEN_WAIT
#undef ENTERPRISE_TRYST_TIME
#undef ENTERPRISE_TRYST_MUTUAL_TIME
#undef ENTERPRISE_TRYST_PACE
#undef ENTERPRISE_TRYST_IDLE
#undef ENTERPRISE_TRYST_DECAY
#undef ENTERPRISE_TRYST_FULL
#undef ENTERPRISE_TRYST_TIP_SHARE
#undef ENTERPRISE_TRYST_TIP_MIN
#undef ENTERPRISE_TRYST_YIELD

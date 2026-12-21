/datum/enterprise_check/courting
	name = "Courting hired hands: by preference, by fondness, the quick game and the law"
	name_ru = "Ухаживания за наёмными: по префу, по симпатии, быстрая игра и закон"
	needs = list("hand_types")
	var/list/templates = list()

/datum/enterprise_check/courting/proc/allow(mob/living/carbon/human/suitor, flags)
	suitor.mind.set_cached_erp_preferences(list(/datum/erp_preference/bitflag/tavern_courting = flags), suitor.mind.cached_erp_preferences_revision + 1)

/datum/enterprise_check/courting/proc/try_step(datum/enterprise_hand/hand, mob/living/carbon/human/suitor, step)
	hand.court_next -= suitor.real_name
	hand.away_until = 0
	return hand.court(suitor, step)

/datum/enterprise_check/courting/proc/play(datum/enterprise_tryst/tryst)
	var/list/order = list("tease", "caress", "kiss", "embrace", "whisper")
	if(tryst.mutual)
		order += "yield"
	for(var/turn in 1 to 80)
		if(QDELETED(tryst) || tryst.over)
			return TRUE
		tryst.next_step = 0
		tryst.last_at = world.time
		tryst.take_step(order[(turn - 1) % length(order) + 1])
	return QDELETED(tryst) || tryst.over

/datum/enterprise_check/courting/proc/hide_dens()
	for(var/datum/enterprise_room/room as anything in get_rooms(ENTERPRISE_PURPOSE_HORNY_ROOM))
		templates[room] = room.template
		room.template = null

/datum/enterprise_check/courting/proc/show_dens()
	for(var/datum/enterprise_room/room as anything in templates)
		room.template = templates[room]
	templates.Cut()

/datum/enterprise_check/courting/conduct()
	var/datum/erp_preference/bitflag/tavern_courting/preference = new
	CHECK_THAT(!preference.get_default_value(), "The preference is on from the start")
	qdel(preference)
	clear_guests()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/datum/enterprise_hand/hand = hire_hand(enterprise.hand_types[1], 2, owner)
	CHECK_NEEDED(hand?.body, "The hand did not come to work")
	owner.moveToNullspace()
	var/mob/living/simple_animal/enterprise_folk/worker/body = hand.body
	hand.away_until = world.time + 5 MINUTES
	hand.temper = "calm"
	hand.mood = ENTERPRISE_MOOD_NEUTRAL
	var/mob/living/carbon/human/suitor = stage.hire(null, stage.get_spot_by(body))
	set_bank(suitor, 500)
	var/own = hand.gender == MALE ? HORNY_MOBS_TAG_MALES : HORNY_MOBS_TAG_FEMALES
	var/other = hand.gender == MALE ? HORNY_MOBS_TAG_FEMALES : HORNY_MOBS_TAG_MALES
	allow(suitor, NONE)
	CHECK_THAT(!hand.may_be_courted_by(suitor) && !length(hand.get_court_text(suitor)), "A hand may be courted without the preference")
	allow(suitor, other)
	CHECK_THAT(!hand.may_be_courted_by(suitor), "The preference does not mind whom it allows")
	allow(suitor, own)
	CHECK_NEEDED(hand.may_be_courted_by(suitor), "A suitor with the preference may not court")
	CHECK_SAME(length(hand.get_court_text(suitor)), 2, "The lines of courting on examining a hand")
	hand.court_next -= suitor.real_name
	CHECK_THAT(!hand.court(suitor, ENTERPRISE_COURT_COMPLIMENT), "A hand away from work takes a compliment")
	CHECK_THAT(try_step(hand, suitor, ENTERPRISE_COURT_COMPLIMENT), "A compliment is not taken")
	CHECK_SAME(hand.get_fondness(suitor), 1, "The fondness after a compliment")
	CHECK_THAT(!try_step(hand, suitor, ENTERPRISE_COURT_FLIRT), "A calm hand flirts with a stranger")
	CHECK_SAME(hand.get_fondness(suitor), 1, "The fondness after a refusal")
	hand.fondness[suitor.real_name] = hand.get_court_need(ENTERPRISE_COURT_KISS)
	CHECK_THAT(try_step(hand, suitor, ENTERPRISE_COURT_KISS), "A fond hand does not take a kiss")
	CHECK_THAT(suitor.has_stress_type(/datum/stress_event/enterprise_courted), "A kiss leaves no good mood")
	hide_dens()
	check_quiet_tryst(hand, suitor)
	check_in_public(hand, suitor)
	show_dens()
	check_den(hand, suitor)
	check_pressing(hand)

/datum/enterprise_check/courting/proc/check_quiet_tryst(datum/enterprise_hand/hand, mob/living/carbon/human/suitor)
	hand.fondness[suitor.real_name] = hand.get_court_need(ENTERPRISE_COURT_TRYST)
	hand.purse = 100
	var/fondness = hand.get_fondness(suitor)
	CHECK_NEEDED(try_step(hand, suitor, ENTERPRISE_COURT_TRYST), "A fond hand does not slip away unseen")
	var/datum/enterprise_tryst/tryst = hand.tryst
	CHECK_NEEDED(tryst && !tryst.mutual, "Slipping away unseen starts no game for one")
	CHECK_THAT(hand.away_until > world.time, "The hand goes on working during the game")
	CHECK_NEEDED(play(tryst), "The hand never reaches ecstasy")
	CHECK_THAT(isnull(hand.tryst), "The game stays after the ecstasy")
	CHECK_SAME(hand.mood, ENTERPRISE_MOOD_GREAT, "The mood of the hand after the ecstasy")
	CHECK_SAME(hand.get_fondness(suitor), fondness + 1, "The fondness after the ecstasy")
	CHECK_SAME(hand.purse, 60, "The purse of the hand after the tip")
	CHECK_SAME(count_coins(list(get_turf(suitor))), 40, "The coins pressed into the hand of the suitor")
	CHECK_THAT(suitor.has_stress_type(/datum/stress_event/enterprise_tryst), "The ecstasy leaves no good mood")
	CHECK_SAME(get_bank(suitor), 500, "The account after slipping away")
	hand.mood = ENTERPRISE_MOOD_NEUTRAL
	CHECK_NEEDED(try_step(hand, suitor, ENTERPRISE_COURT_TRYST) && hand.tryst, "A second game does not start")
	hand.tryst.finish(FALSE)
	CHECK_THAT(isnull(hand.tryst) && hand.away_until <= world.time, "A lost game keeps the hand from work")
	CHECK_SAME(hand.mood, ENTERPRISE_MOOD_NEUTRAL, "The mood of the hand after a lost game")

/datum/enterprise_check/courting/proc/check_in_public(datum/enterprise_hand/hand, mob/living/carbon/human/suitor)
	var/mob/living/carbon/human/onlooker = stage.hire(null, stage.get_spot_by(suitor))
	onlooker.setDir(get_dir(onlooker, suitor))
	CHECK_NEEDED(enterprise.find_witness(hand.body, suitor) == onlooker, "Nobody sees the pair")
	hand.temper = "calm"
	hand.fondness[suitor.real_name] = enterprise.court_bold - 1
	var/asked = stage.audience.asked
	CHECK_THAT(!try_step(hand, suitor, ENTERPRISE_COURT_TRYST), "A calm hand slips away in front of everyone")
	CHECK_SAME(stage.audience.asked, asked, "Questions before a refusal")
	hand.temper = "flirty"
	stage.audience.answer = FALSE
	CHECK_THAT(!try_step(hand, suitor, ENTERPRISE_COURT_TRYST) && isnull(hand.tryst), "A suitor who said not here slipped away")
	CHECK_SAME(stage.audience.asked, asked + 1, "The warning before slipping away in public")
	stage.audience.answer = TRUE
	CHECK_NEEDED(try_step(hand, suitor, ENTERPRISE_COURT_TRYST) && hand.tryst, "A bold hand does not slip away in public")
	CHECK_THAT(suitor in enterprise.get_offenders(), "The bouncer is not called to the offender")
	CHECK_THAT(has_chronicle("indecency"), "The chronicle says nothing of indecency in public")
	CHECK_SAME(get_bank(suitor), 500, "The account after indecency in public")
	hand.tryst.finish(FALSE)
	stage.dismiss(onlooker)

/datum/enterprise_check/courting/proc/check_den(datum/enterprise_hand/hand, mob/living/carbon/human/suitor)
	if(!length(enterprise.annex_types))
		return
	var/turf/den = enterprise.find_den_spot()
	CHECK_NEEDED(den, "The house with a pleasure room has no spot in it")
	var/turf/beside
	for(var/direction in GLOB.alldirs)
		var/turf/spot = get_step(den, direction)
		if(stage.is_free(spot) && enterprise.is_den(spot))
			beside = spot
			break
	CHECK_NEEDED(beside, "The pleasure room has no room for two")
	var/indecent = 0
	for(var/list/entry as anything in enterprise.chronicle)
		if(entry["kind"] == "indecency")
			indecent++
	hand.temper = "calm"
	hand.mood = ENTERPRISE_MOOD_NEUTRAL
	hand.fondness[suitor.real_name] = hand.get_court_need(ENTERPRISE_COURT_TRYST)
	CHECK_NEEDED(try_step(hand, suitor, ENTERPRISE_COURT_TRYST), "A fond hand does not lead to the pleasure room")
	CHECK_NEEDED(istype(hand.body.chore, /datum/enterprise_chore/tryst) && isnull(hand.tryst), "The hand does not lead the way first")
	hand.body.forceMove(den)
	suitor.forceMove(beside)
	var/mob/living/carbon/human/onlooker = stage.hire(null, stage.get_spot_by(suitor))
	onlooker.setDir(get_dir(onlooker, suitor))
	hand.body.plan()
	var/datum/enterprise_tryst/tryst = hand.tryst
	CHECK_NEEDED(tryst?.mutual, "The game in the pleasure room is not for both")
	CHECK_NEEDED(play(tryst), "Both never reach ecstasy in the pleasure room")
	CHECK_SAME(hand.mood, ENTERPRISE_MOOD_GREAT, "The mood of the hand after the pleasure room")
	var/indecent_now = 0
	for(var/list/entry as anything in enterprise.chronicle)
		if(entry["kind"] == "indecency")
			indecent_now++
	CHECK_SAME(indecent_now, indecent, "Indecency written down in the pleasure room")
	stage.dismiss(onlooker)

/datum/enterprise_check/courting/proc/check_pressing(datum/enterprise_hand/hand)
	var/mob/living/carbon/human/pest = stage.hire(null, stage.get_spot_by(hand.body))
	allow(pest, HORNY_MOBS_TAG_MALES | HORNY_MOBS_TAG_FEMALES)
	hand.temper = "calm"
	hand.mood = ENTERPRISE_MOOD_NEUTRAL
	CHECK_THAT(!try_step(hand, pest, ENTERPRISE_COURT_KISS), "A stranger gets a kiss")
	CHECK_THAT(!try_step(hand, pest, ENTERPRISE_COURT_KISS), "A stranger gets a kiss at the second try")
	CHECK_THAT(!(pest in enterprise.get_offenders()), "Two refusals already call the bouncer")
	CHECK_THAT(!try_step(hand, pest, ENTERPRISE_COURT_KISS), "A stranger gets a kiss at the third try")
	CHECK_THAT(pest in enterprise.get_offenders(), "Pressing after three refusals does not call the bouncer")
	CHECK_SAME(hand.mood, ENTERPRISE_MOOD_NEUTRAL - 1, "The mood of a hand pressed after three refusals")
	CHECK_THAT(!try_step(hand, pest, ENTERPRISE_COURT_COMPLIMENT), "A shunned suitor may still court")
	CHECK_THAT(has_chronicle("hand_harassed"), "The chronicle says nothing of the pressing")
	stage.dismiss(pest)

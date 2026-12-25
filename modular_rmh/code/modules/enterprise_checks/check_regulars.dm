/datum/enterprise_check/proc/forget_saves(key)
	var/datum/save_manager/manager = GLOB.player_save_managers[key]
	if(manager)
		GLOB.player_save_managers -= key
		manager.auto_save = FALSE
	fdel("data/player_saves/[copytext(key, 1, 2)]/[key]/")
	fdel(enterprise.get_journal_path())

/datum/enterprise_check/regulars
	name = "Regular guests from the first good evening to the gift"
	name_ru = "Постоянные гости: от первого хорошего вечера до подарка"
	needs = list("guest_kinds")
	var/owner_key = "enterprisecheckregulars"
	var/heir_key = "enterprisecheckheir"

/datum/enterprise_check/regulars/conduct()
	forget_saves(owner_key)
	forget_saves(heir_key)
	fill_menu()
	CHECK_SAME(length(enterprise.regulars), 0, "The regulars of a new house")
	check_first()
	var/datum/enterprise_regular/regular = length(enterprise.regulars) ? enterprise.regulars[1] : null
	CHECK_NEEDED(regular, "Nobody has become a regular")
	check_return(regular)
	check_gift(regular)
	check_saving(regular)
	regular = enterprise.regulars[1]
	check_loss(regular)
	check_cap()
	forget_saves(owner_key)
	forget_saves(heir_key)

/datum/enterprise_check/regulars/proc/treat(mob/living/simple_animal/enterprise_patron/guest)
	guest.rounds_had = ENTERPRISE_BAR_ROUNDS
	if(!serve(guest.meal_order))
		return FALSE
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	finish_meal(guest)
	return isnull(guest.meal_order)

/datum/enterprise_check/regulars/proc/check_first()
	var/mob/living/simple_animal/enterprise_patron/bored = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR))
	bored.guest_mood = ENTERPRISE_MOOD_GREAT
	bored.start_leaving()
	CHECK_SAME(length(enterprise.regulars), 0, "The regulars after a guest who had nothing")
	bored.leave()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR))
	CHECK_NEEDED(seat_to_wait(guest), "The guest at the bar asks for nothing")
	var/drink = guest.meal_order.drink_type
	CHECK_NEEDED(treat(guest), "The guest has not finished the drink")
	CHECK_SAME(guest.last_meal, drink, "What the guest had")
	guest.depart()
	CHECK_SAME(length(enterprise.regulars), 1, "The regulars after a good evening")
	var/datum/enterprise_regular/regular = guest.regular
	CHECK_NEEDED(regular, "The pleased guest is not a regular")
	CHECK_SAME(regular.favourite, drink, "The favourite of the regular")
	CHECK_SAME(regular.name, guest.name, "The name of the regular")
	CHECK_SAME(regular.look_type, guest.look_type, "The look of the regular")
	CHECK_THAT(has_chronicle("regular_new"), "The new regular is not in the chronicle")
	CHECK_THAT(!regular.may_come(), "The regular comes twice a day")
	guest.leave()

/datum/enterprise_check/regulars/proc/bring_back(datum/enterprise_regular/regular)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	enterprise.day_count++
	var/mob/living/simple_animal/enterprise_patron/guest = enterprise.welcome_regular(regular, enterprise.get_entrance_turf())
	guest.purse = CHECK_PURSE
	guest.next_prank = INFINITY
	guest.next_look = INFINITY
	guest.set_pace(CHECK_PACE)
	guest.goals = list(ENTERPRISE_PATRON_GOAL_BAR)
	return guest

/datum/enterprise_check/regulars/proc/check_return(datum/enterprise_regular/regular)
	enterprise.day_count++
	CHECK_THAT(regular.may_come(), "The regular does not come the next day")
	CHECK_THAT(regular.may_come(list(ENTERPRISE_MENU_BAR)), "A lover of drinks does not come to the bar")
	CHECK_THAT(!regular.may_come(list(ENTERPRISE_MENU_KITCHEN)), "A lover of drinks comes for a dish")
	CHECK_SAME(enterprise.pick_regular(), regular, "The regular who is due")
	var/mob/living/simple_animal/enterprise_patron/guest = bring_back(regular)
	CHECK_SAME(guest.name, regular.name, "The name of the guest who came back")
	CHECK_SAME(guest.look_type, regular.look_type, "The look of the guest who came back")
	CHECK_SAME(guest.look_variant, regular.look_variant, "The clothes of the guest who came back")
	CHECK_SAME(regular.visits, 2, "The visits of the regular")
	CHECK_THAT(has_chronicle("regular_came"), "The visit of the regular is not in the chronicle")
	CHECK_THAT(isnull(enterprise.pick_regular()), "The regular who is here is due again")
	guest.shift = null
	guest.roll_temper()
	CHECK_THAT(!guest.rowdy && !guest.light_fingered, "A regular came to make trouble")
	var/list/offer = enterprise.get_offer(ENTERPRISE_MENU_BAR)
	for(var/attempt in 1 to 5)
		CHECK_SAME(enterprise.pick_from_offer(offer, guest, CHECK_PURSE), regular.favourite, "The choice of the regular")
	CHECK_THAT(isnull(enterprise.pick_from_offer(offer, guest, 0)), "The regular picks a favourite without money")
	var/list/usual_whims = enterprise.whim_chances
	enterprise.whim_chances = list(100)
	CHECK_SAME(enterprise.pick_order(ENTERPRISE_MENU_BAR, guest, CHECK_PURSE), regular.favourite, "The choice of the regular whose favourite is on the menu")
	var/list/shown = enterprise.get_regulars_data()[1]
	CHECK_SAME(shown["state"], "here", "The state of the regular in the book")
	CHECK_THAT(shown["offered"], "The favourite on the menu is shown as missing")
	check_texts(shown["favourite"], shown["favourite_ru"], "The favourite of the regular")
	var/list/listing = enterprise.menu[ENTERPRISE_MENU_BAR]
	var/list/listed = listing.Copy()
	for(var/id in listed)
		if(enterprise.menu_types[id] == regular.favourite)
			listing -= id
	shown = enterprise.get_regulars_data()[1]
	CHECK_THAT(!shown["offered"], "The favourite off the menu is shown as served")
	var/other = enterprise.pick_from_offer(enterprise.get_offer(ENTERPRISE_MENU_BAR), guest, CHECK_PURSE)
	CHECK_THAT(other && other != regular.favourite, "The regular asks for what is off the menu")
	CHECK_SAME(enterprise.pick_order(ENTERPRISE_MENU_BAR, guest, CHECK_PURSE), regular.favourite, "The choice of the regular past the menu")
	enterprise.whim_chances = usual_whims
	listing.Cut()
	listing += listed
	CHECK_NEEDED(seat_to_wait(guest), "The regular asks for nothing")
	CHECK_SAME(guest.meal_order.drink_type, regular.favourite, "The order of the regular")
	CHECK_THAT(has_asked(guest, ENTERPRISE_PATRON_LINE_USUAL), "The regular does not ask for the usual: [json_encode(guest.remarks)]")
	CHECK_NEEDED(treat(guest), "The regular has not finished the drink")
	CHECK_THAT(guest.had_usual, "The favourite is not noticed")
	guest.depart()
	CHECK_SAME(regular.trust, ENTERPRISE_REGULAR_TRUST + 1, "The trust after a good visit")
	guest.leave()
	shown = enterprise.get_regulars_data()[1]
	CHECK_SAME(shown["state"], "gone", "The state of the regular after the visit")
	var/namesakes = 0
	for(var/stranger in 1 to CHECK_NAME_STRANGERS)
		namesakes += enterprise_person_name(regular.look_type) == regular.name
	CHECK_SAME(namesakes, 0, "The strangers with the name of the regular")

/datum/enterprise_check/regulars/proc/check_gift(datum/enterprise_regular/regular)
	regular.treats = ENTERPRISE_REGULAR_GIFT_VISITS - 1
	var/mob/living/simple_animal/enterprise_patron/guest = bring_back(regular)
	CHECK_NEEDED(seat_to_wait(guest), "The regular with a gift asks for nothing")
	var/mob/living/carbon/human/server = stage.hire(stage.get_staff_job(), stage.get_spot_by(guest))
	guest.meal_order.server = WEAKREF(server)
	var/list/known = range(ENTERPRISE_TIP_REACH, guest)
	CHECK_NEEDED(treat(guest), "The regular with a gift has not finished the drink")
	var/obj/item/storage/sack/gift = locate() in (server.held_items + range(ENTERPRISE_TIP_REACH, guest) - known)
	CHECK_NEEDED(gift, "The regular gave nothing to the one who served")
	CHECK_THAT(length(gift.contents), "The gift is empty")
	CHECK_SAME(regular.treats, 0, "The visits counted for the next gift")
	CHECK_THAT(has_chronicle("regular_gift"), "The gift is not in the chronicle")
	qdel(gift)
	guest.depart()
	guest.leave()
	stage.dismiss(server)

/datum/enterprise_check/regulars/proc/check_saving(datum/enterprise_regular/regular)
	var/list/kept = regular.get_save()
	var/day = enterprise.day_count
	enterprise.owner_ckey = owner_key
	CHECK_THAT(enterprise.save_regulars(), "The regulars cannot be saved")
	enterprise.change_regulars(heir_key)
	CHECK_SAME(length(enterprise.regulars), 0, "The regulars of another keeper")
	enterprise.owner_ckey = heir_key
	enterprise.change_regulars(owner_key)
	enterprise.owner_ckey = owner_key
	CHECK_NEEDED(length(enterprise.regulars) == 1, "The regulars have not come back with their keeper")
	regular = enterprise.regulars[1]
	CHECK_SAME(json_encode(regular.get_save()), json_encode(kept), "The regular after the round")
	CHECK_SAME(enterprise.day_count, day, "The day")
	CHECK_THAT(regular.may_come(), "The regular of the last round does not come")
	for(var/list/broken in list(list(), list("type" = "/nonsense", "look" = "/nonsense"), list("type" = kept["type"], "look" = kept["look"], "favourite" = "/obj/item", "name" = "Nobody"), list("type" = kept["type"], "look" = "/obj/item", "favourite" = kept["favourite"], "name" = "Nobody")))
		CHECK_THAT(isnull(enterprise.restore_regular(broken)), "A broken record became a regular: [json_encode(broken)]")
	enterprise.owner_ckey = null

/datum/enterprise_check/regulars/proc/check_loss(datum/enterprise_regular/regular)
	regular.trust = 2
	for(var/left in list(1, 0))
		var/mob/living/simple_animal/enterprise_patron/guest = bring_back(regular)
		CHECK_NEEDED(seat_to_wait(guest), "The regular who will be let down asks for nothing")
		guest.meal_order.deadline = world.time
		guest.tend_order()
		CHECK_SAME(guest.meals_missed, 1, "The orders the regular has not got")
		guest.start_leaving()
		CHECK_SAME(!!QDELETED(regular), !left, "The regular is gone with a trust of [left]")
		if(left)
			CHECK_SAME(regular.trust, left, "The trust after a missed order")
		else
			CHECK_THAT(isnull(guest.regular), "The guest is still a regular")
		guest.leave()
	CHECK_SAME(length(enterprise.regulars), 0, "The regulars after the last one was let down")
	CHECK_THAT(has_chronicle("regular_lost"), "The lost regular is not in the chronicle")

/datum/enterprise_check/regulars/proc/check_cap()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR))
	guest.last_meal = enterprise.menu_types[1]
	guest.meals_had = 1
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	enterprise.set_owner_level(0)
	while(length(enterprise.regulars) < ENTERPRISE_REGULARS_BASE)
		var/datum/enterprise_regular/regular = new(enterprise)
		regular.remember(guest)
	for(var/attempt in 1 to 20)
		CHECK_THAT(!enterprise.win_regular(guest), "The house has more regulars than its level allows")
	guest.death()
	CHECK_THAT(QDELETED(guest) || !guest.regular, "A dead guest is a regular")
	enterprise.set_owner_level(owner_level)
	QDEL_LIST(enterprise.regulars)
	enterprise.regulars = list()

/datum/enterprise_check/reviews
	name = "Reviews and the rating of the house"
	name_ru = "Отзывы гостей и рейтинг заведения"
	needs = list("guest_kinds")

/datum/enterprise_check/reviews/proc/bring_critic(amount, cause)
	var/mob/living/simple_animal/enterprise_patron/critic = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR))
	critic.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	critic.change_mood(amount, cause)
	critic.start_leaving()
	critic.leave()

/datum/enterprise_check/reviews/conduct()
	enterprise.set_owner_level(1)
	bring_critic(2, ENTERPRISE_MOOD_CAUSE_MUSIC)
	CHECK_SAME(length(enterprise.reviews), 0, "The reviews of a house whose guests have no moods")
	CHECK_THAT(isnull(enterprise.get_reviews_data()), "The reviews are shown too early")
	enterprise.set_owner_level(3)
	var/list/renown = list()
	for(var/list/grade as anything in list(list(2, ENTERPRISE_MOOD_CAUSE_MUSIC, 5), list(-2, ENTERPRISE_MOOD_CAUSE_LATE, 1)))
		enterprise.reviews = list()
		enterprise.review_marks = list()
		var/before = enterprise.get_renown()
		for(var/index in 1 to ENTERPRISE_REVIEW_MARKS_MAX + 2)
			CHECK_SAME(isnull(enterprise.get_rating()), index <= ENTERPRISE_REVIEW_MARKS_MIN, "The rating is unknown after [index - 1] reviews")
			bring_critic(grade[1], grade[2])
		CHECK_SAME(enterprise.get_rating(), grade[3], "The rating after equal reviews")
		CHECK_SAME(length(enterprise.reviews), ENTERPRISE_REVIEWS_MAX, "The reviews kept in the book")
		CHECK_SAME(length(enterprise.review_marks), ENTERPRISE_REVIEW_MARKS_MAX, "The marks the rating is made of")
		var/list/last = enterprise.get_reviews_data()["entries"][1]
		CHECK_SAME(last["mark"], grade[3], "The mark of the last guest")
		CHECK_SAME(last[grade[1] > 0 ? "praise" : "grudge"], grade[2], "The reason of the last guest")
		CHECK_THAT(isnull(last[grade[1] > 0 ? "grudge" : "praise"]), "The last guest gives a reason that never was")
		renown += enterprise.get_renown() - before
	CHECK_THAT(renown[1] > 0 || enterprise.get_renown() == ENTERPRISE_RENOWN_MAX, "Praise does not raise the renown")
	CHECK_THAT(renown[1] <= 1 && renown[2] <= 0 && renown[2] >= -1, "The renown jumps with the reviews: [json_encode(renown)]")
	var/list/window = read_window(enterprise, stage.hire(stage.get_staff_job(), enterprise.ledgers[1]))
	CHECK_SAME(length(window["guests"]["reviews"]["entries"]), ENTERPRISE_REVIEWS_MAX, "The reviews in the window")

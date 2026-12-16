/datum/enterprise
	var/list/rowdy_chances = list(25, 12, 6, 3)
	var/list/thief_chances = list(15, 5, 2, 0)
	var/list/tipsy_chances = list(30, 15, 8, 5)

/datum/enterprise/proc/get_pranks()
	var/static/list/datum/enterprise_prank/pranks
	if(!pranks)
		pranks = list()
		for(var/datum/enterprise_prank/prank_type as anything in subtypesof(/datum/enterprise_prank))
			if(!IS_ABSTRACT(prank_type))
				pranks += new prank_type
	return pranks

/datum/enterprise/proc/annoy_neighbours(mob/living/simple_animal/enterprise_patron/patron)
	for(var/mob/living/simple_animal/enterprise_patron/other as anything in patrons)
		if(other == patron || other.leaving || other.stat != CONSCIOUS || other.z != patron.z || get_dist(other, patron) > ENTERPRISE_PRANK_REACH)
			continue
		if(!COOLDOWN_FINISHED(other, grudge_cooldown))
			continue
		COOLDOWN_START(other, grudge_cooldown, ENTERPRISE_PRANK_GRUDGE)
		other.change_mood(-1, ENTERPRISE_MOOD_CAUSE_ROWDY)

/datum/enterprise/proc/show_out(mob/living/simple_animal/enterprise_patron/patron, mob/living/asker)
	if(!is_staff(asker) || patron.leaving || patron.brawl || patron.floored_until || !press(asker, "show_out"))
		return FALSE
	var/russian = get_preferred_ui_language(asker) == "ru"
	asker.visible_message(span_notice("[asker] shows [patron] the door."), span_notice(russian ? "Я указываю посетителю на дверь." : "I show [patron] the door."))
	log_game("[name]: [key_name(asker)] showed [patron.name] the door.")
	if(patron.is_unruly() && prob(ENTERPRISE_REFUSE_CHANCE))
		patron.exposed = TRUE
		patron.remark_trouble(ENTERPRISE_PATRON_LINE_REFUSE)
		patron.change_mood(-1, ENTERPRISE_MOOD_CAUSE_HURT)
		return FALSE
	patron.remark_trouble(ENTERPRISE_PATRON_LINE_YIELD)
	patron.abandon_order()
	patron.start_leaving()
	return TRUE

/mob/living/simple_animal/enterprise_patron
	var/drunkenness = 0
	var/rowdy = FALSE
	var/light_fingered = FALSE
	var/exposed = FALSE
	var/next_prank = 0
	var/flight_until = 0
	var/floored_until = 0
	var/thrown_out = FALSE
	var/list/obj/item/swag = list()
	var/datum/weakref/last_cup
	var/datum/weakref/held_worker
	var/static/list/trouble_lines = list(
		ENTERPRISE_PATRON_LINE_RUCKUS = list(
			"Another round for the whole house!",
			"Why is everyone so quiet? Sing, you dogs!",
			"I can drink any of you under this table!",
		),
		ENTERPRISE_PATRON_LINE_REFUSE = list(
			"Make me!",
			"I paid for this seat and I am staying in it!",
		),
		ENTERPRISE_PATRON_LINE_YIELD = list(
			"All right, all right, I am going!",
			"Hands off! I know where the door is.",
		),
		ENTERPRISE_PATRON_LINE_HURT = list(
			"What was that for?!",
			"Are you out of your mind? I did nothing!",
		),
		ENTERPRISE_PATRON_LINE_CAUGHT = list(
			"Let go! Take it, take it all!",
			"It was only a joke, I swear!",
		),
		ENTERPRISE_PATRON_LINE_BRAWL = list(
			"Say that again, I dare you!",
			"Right, that does it!",
		),
	)
	COOLDOWN_DECLARE(grudge_cooldown)

/mob/living/simple_animal/enterprise_patron/proc/remark_trouble(kind)
	var/list/choices = trouble_lines[kind]
	if(length(choices))
		remarks += pick(choices)

/mob/living/simple_animal/enterprise_patron/proc/roll_temper()
	var/rank = guest_status + 1
	rowdy = prob(enterprise.rowdy_chances[rank])
	light_fingered = prob(enterprise.thief_chances[rank])
	if(prob(enterprise.tipsy_chances[rank]))
		drunkenness = rand(ENTERPRISE_TIPSY, ENTERPRISE_DRUNK)
	plan_prank()

/mob/living/simple_animal/enterprise_patron/proc/plan_prank()
	next_prank = world.time + rand(ENTERPRISE_PRANK_MIN, ENTERPRISE_PRANK_MAX)

/mob/living/simple_animal/enterprise_patron/proc/get_drunk(datum/reagent/consumable/ethanol/drink_type)
	if(!ispath(drink_type, /datum/reagent/consumable/ethanol))
		return
	drunkenness = min(drunkenness + max(round(initial(drink_type.boozepwr) / ENTERPRISE_BOOZE_STEP, 1), 0), ENTERPRISE_DRUNK_MAX)

/mob/living/simple_animal/enterprise_patron/proc/is_unruly()
	return rowdy || drunkenness >= ENTERPRISE_DRUNK

/mob/living/simple_animal/enterprise_patron/proc/get_trouble()
	if(brawl)
		return "brawl"
	if(flight_until)
		return "flight"
	return exposed && is_unruly() ? "rowdy" : null

/mob/living/simple_animal/enterprise_patron/proc/get_drunk_step()
	if(drunkenness >= ENTERPRISE_DRUNK)
		return 2
	return drunkenness >= ENTERPRISE_TIPSY ? 1 : 0

/mob/living/simple_animal/enterprise_patron/proc/get_temper_text(russian)
	var/list/parts = list()
	switch(get_drunk_step())
		if(1)
			parts += russian ? "Навеселе." : "Merry with drink."
		if(2)
			parts += russian ? "Сильно пьян." : "Very drunk."
	switch(get_trouble())
		if("brawl")
			parts += russian ? "Дерётся." : "In a brawl."
		if("flight")
			parts += russian ? "Убегает с добычей!" : "Running off with the loot!"
		if("rowdy")
			parts += russian ? "Буянит." : "Making trouble."
	return length(parts) ? parts.Join(" ") : null

/mob/living/simple_animal/enterprise_patron/proc/think_of_prank()
	plan_prank()
	if(!shift?.active || leaving || goal_stage != ENTERPRISE_PATRON_STAGE_STAY)
		return FALSE
	var/list/options = list()
	for(var/datum/enterprise_prank/prank as anything in enterprise.get_pranks())
		if(prank.suits(src))
			options[prank] = prank.weight
	if(!length(options))
		return FALSE
	var/datum/enterprise_prank/chosen = pickweight(options)
	return chosen.play(src)

/mob/living/simple_animal/enterprise_patron/proc/find_worker(reach)
	for(var/datum/weakref/worker_ref as anything in shift?.workers)
		var/mob/living/carbon/human/worker = worker_ref.resolve()
		if(istype(worker) && worker.stat == CONSCIOUS && worker.z == z && get_dist(src, worker) <= reach && can_see(src, worker, reach))
			return worker
	return null

/mob/living/simple_animal/enterprise_patron/proc/set_pace(delay)
	if(istype(ai_controller))
		ai_controller.movement_delay = delay

/mob/living/simple_animal/enterprise_patron/proc/take_loot(obj/item/thing)
	if(QDELETED(thing))
		return FALSE
	var/mob/living/wearer = thing.loc
	if(istype(wearer))
		wearer.temporarilyRemoveItemFromInventory(thing)
	else if(!isturf(thing.loc))
		SEND_SIGNAL(thing.loc, COMSIG_TRY_STORAGE_TAKE, thing, src)
	if(thing.loc != src)
		thing.forceMove(src)
	if(thing.loc != src)
		return FALSE
	swag += thing
	return TRUE

/mob/living/simple_animal/enterprise_patron/proc/drop_swag()
	var/dropped = 0
	for(var/obj/item/thing as anything in swag)
		if(!QDELETED(thing) && thing.loc == src)
			thing.forceMove(get_turf(src))
			dropped++
	swag.Cut()
	return dropped

/mob/living/simple_animal/enterprise_patron/proc/take_flight()
	flight_until = world.time + ENTERPRISE_FLIGHT_TIME
	abandon_order()
	set_pace(ENTERPRISE_FLIGHT_DELAY)
	enterprise?.note_chronicle("theft", list("guest" = guest_kind, "count" = length(swag)))
	visible_message(span_danger("[src] bolts for the door with something under the coat!"))
	start_leaving()

/mob/living/simple_animal/enterprise_patron/proc/get_away()
	visible_message(span_warning("[src] slips away and is lost from sight."))
	leave()

/mob/living/simple_animal/enterprise_patron/proc/release_worker()
	var/mob/living/held = held_worker?.resolve()
	held_worker = null
	if(held)
		held.SetImmobilized(0)

/mob/living/simple_animal/enterprise_patron/proc/fall_down()
	if(floored_until)
		return FALSE
	floored_until = world.time + ENTERPRISE_FLOOR_TIME
	release_worker()
	restart_goal()
	transform = transform.Turn(90)
	playsound(src, "bodyfall", 80, TRUE)
	visible_message(span_warning("[src] goes down!"))
	if(flight_until)
		flight_until = 0
		set_pace(ENTERPRISE_PATRON_DELAY)
		if(drop_swag())
			remark_trouble(ENTERPRISE_PATRON_LINE_CAUGHT)
			enterprise?.note_chronicle("theft_stopped", list("guest" = guest_kind))
	enterprise?.guests_changed()
	return TRUE

/mob/living/simple_animal/enterprise_patron/proc/get_back_up()
	floored_until = 0
	transform = transform.Turn(-90)
	if(!thrown_out)
		return
	visible_message(span_notice("[src] is dragged outside by the scruff of the neck."))
	leave()

/mob/living/simple_animal/enterprise_patron/proc/get_manhandled(mob/living/handler, rough = TRUE)
	if(!istype(handler) || istype(handler, /mob/living/simple_animal/enterprise_patron))
		return
	release_worker()
	if(floored_until || brawl)
		return
	if(flight_until)
		if(prob(ENTERPRISE_TOPPLE_CHANCE))
			fall_down()
		return
	if(leaving)
		return
	if(is_unruly())
		exposed = TRUE
		if(health <= ENTERPRISE_BRAWL_KNOCKOUT || prob(ENTERPRISE_YIELD_CHANCE))
			remark_trouble(ENTERPRISE_PATRON_LINE_YIELD)
			abandon_order()
			start_leaving()
		return
	if(!rough || !COOLDOWN_FINISHED(src, throw_cooldown))
		return
	COOLDOWN_START(src, throw_cooldown, ENTERPRISE_MOOD_THROW_COOLDOWN)
	remark_trouble(ENTERPRISE_PATRON_LINE_HURT)
	change_mood(-2, ENTERPRISE_MOOD_CAUSE_HURT)

/datum/ai_planning_subtree/enterprise_patron_trouble/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron) || !patron.enterprise || patron.stat != CONSCIOUS)
		return
	if(patron.floored_until)
		if(world.time >= patron.floored_until)
			patron.get_back_up()
		return SUBTREE_RETURN_FINISH_PLANNING
	if(patron.brawl)
		patron.brawl.fight(patron)
		return SUBTREE_RETURN_FINISH_PLANNING
	if(patron.flight_until && world.time >= patron.flight_until)
		patron.get_away()
		return SUBTREE_RETURN_FINISH_PLANNING
	if(world.time >= patron.next_prank)
		patron.think_of_prank()

/datum/enterprise_prank
	abstract_type = /datum/enterprise_prank
	var/id
	var/weight = 10
	var/annoying = TRUE
	var/list/roles

/datum/enterprise_prank/proc/suits(mob/living/simple_animal/enterprise_patron/patron)
	return suits_role(patron) && patron.is_unruly()

/datum/enterprise_prank/proc/suits_role(mob/living/simple_animal/enterprise_patron/patron)
	return !length(roles) || (patron.shift?.id in roles)

/datum/enterprise_prank/proc/play(mob/living/simple_animal/enterprise_patron/patron)
	if(!perform(patron))
		return FALSE
	if(annoying && !QDELETED(patron))
		patron.exposed = TRUE
		patron.enterprise?.annoy_neighbours(patron)
		patron.enterprise?.guests_changed()
	return TRUE

/datum/enterprise_prank/proc/perform(mob/living/simple_animal/enterprise_patron/patron)
	return FALSE

/datum/enterprise_prank/ruckus
	id = "ruckus"
	weight = 15

/datum/enterprise_prank/ruckus/perform(mob/living/simple_animal/enterprise_patron/patron)
	patron.remark_trouble(ENTERPRISE_PATRON_LINE_RUCKUS)
	return TRUE

/datum/enterprise_prank/mess
	id = "mess"
	weight = 20

/datum/enterprise_prank/mess/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/turf/here = get_turf(patron)
	if(!isopenturf(here))
		return FALSE
	if(patron.drunkenness >= ENTERPRISE_DRUNK)
		new /obj/effect/decal/cleanable/vomit(here)
		playsound(patron, 'sound/vo/vomit.ogg', 60, TRUE)
		patron.visible_message(span_warning("[patron] is sick all over the floor!"))
	else
		new /obj/effect/decal/cleanable/food/mess(here)
		patron.visible_message(span_warning("[patron] sweeps the scraps off onto the floor."))
	return TRUE

/datum/enterprise_prank/smash
	id = "smash"
	weight = 15

/datum/enterprise_prank/smash/proc/find_cup(mob/living/simple_animal/enterprise_patron/patron)
	var/obj/item/reagent_containers/glass/cup/cup = patron.last_cup?.resolve()
	return (istype(cup) && isturf(cup.loc) && cup.z == patron.z && get_dist(cup, patron) <= 1) ? cup : null

/datum/enterprise_prank/smash/suits(mob/living/simple_animal/enterprise_patron/patron)
	return ..() && find_cup(patron)

/datum/enterprise_prank/smash/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/obj/item/reagent_containers/glass/cup/cup = find_cup(patron)
	if(!cup)
		return FALSE
	patron.last_cup = null
	patron.visible_message(span_warning("[patron] smashes [cup] to pieces!"))
	new /obj/effect/decal/cleanable/debris/glass(get_turf(patron))
	playsound(patron, "glassbreak", 80, TRUE)
	qdel(cup)
	return TRUE

/datum/enterprise_prank/chair
	id = "chair"

/datum/enterprise_prank/chair/proc/find_chair(mob/living/simple_animal/enterprise_patron/patron)
	for(var/obj/structure/chair/wood/alt/seat in range(1, patron))
		if(seat.item_chair && !length(seat.buckled_mobs) && !(locate(/mob/living) in seat.loc))
			return seat
	return null

/datum/enterprise_prank/chair/suits(mob/living/simple_animal/enterprise_patron/patron)
	return ..() && find_chair(patron)

/datum/enterprise_prank/chair/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/obj/structure/chair/wood/alt/seat = find_chair(patron)
	if(!seat)
		return FALSE
	patron.visible_message(span_warning("[patron] kicks [seat] over!"))
	seat.onkick(patron)
	return TRUE

/datum/enterprise_prank/trip
	id = "trip"
	weight = 30
	roles = list("waitress")

/datum/enterprise_prank/trip/suits(mob/living/simple_animal/enterprise_patron/patron)
	if(!..())
		return FALSE
	var/mob/living/carbon/human/worker = patron.find_worker(1)
	return worker && !worker.buckled && worker.body_position == STANDING_UP

/datum/enterprise_prank/trip/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = patron.find_worker(1)
	if(!worker)
		return FALSE
	worker.visible_message(span_warning("[patron] sticks out a foot, and [worker] goes sprawling!"), span_userdanger(get_preferred_ui_language(worker) == "ru" ? "Гость подставляет мне подножку!" : "[patron] trips me!"))
	playsound(worker, "bodyfall", 80, TRUE)
	worker.Knockdown(ENTERPRISE_TRIP_TIME)
	return TRUE

/datum/enterprise_prank/hold
	id = "hold"
	weight = 20
	roles = list("waitress")

/datum/enterprise_prank/hold/suits(mob/living/simple_animal/enterprise_patron/patron)
	return ..() && !patron.held_worker && patron.find_worker(1)

/datum/enterprise_prank/hold/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = patron.find_worker(1)
	if(!worker)
		return FALSE
	patron.held_worker = WEAKREF(worker)
	worker.visible_message(span_warning("[patron] catches [worker] by the sleeve and will not let go!"), span_userdanger(get_preferred_ui_language(worker) == "ru" ? "Гость хватает меня за рукав и не пускает! Толчок или удар его образумит." : "[patron] has me by the sleeve! A shove would cure that."))
	worker.Immobilize(ENTERPRISE_HOLD_TIME)
	addtimer(CALLBACK(patron, TYPE_PROC_REF(/mob/living/simple_animal/enterprise_patron, release_worker)), ENTERPRISE_HOLD_TIME)
	return TRUE

/datum/enterprise_prank/brawl
	id = "brawl"
	weight = 1000
	annoying = FALSE

/datum/enterprise_prank/brawl/suits(mob/living/simple_animal/enterprise_patron/patron)
	return ..() && !patron.enterprise.brawl && length(patron.enterprise.get_hotheads(patron)) >= ENTERPRISE_BRAWL_SIZE

/datum/enterprise_prank/brawl/perform(mob/living/simple_animal/enterprise_patron/patron)
	return !!patron.enterprise.start_brawl(patron.enterprise.get_hotheads(patron))

/datum/enterprise_prank/theft
	abstract_type = /datum/enterprise_prank/theft
	weight = 40
	annoying = FALSE

/datum/enterprise_prank/theft/suits(mob/living/simple_animal/enterprise_patron/patron)
	return suits_role(patron) && patron.light_fingered && find_loot(patron)

/datum/enterprise_prank/theft/proc/find_loot(mob/living/simple_animal/enterprise_patron/patron)
	return null

/datum/enterprise_prank/theft/perform(mob/living/simple_animal/enterprise_patron/patron)
	if(!patron.take_loot(find_loot(patron)))
		return FALSE
	patron.take_flight()
	return TRUE

/datum/enterprise_prank/theft/purse
	id = "purse"

/datum/enterprise_prank/theft/purse/find_loot(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = patron.find_worker(1)
	return worker ? (locate(/obj/item/coin) in worker.get_all_gear()) : null

/datum/enterprise_prank/theft/purse/perform(mob/living/simple_animal/enterprise_patron/patron)
	var/mob/living/carbon/human/worker = patron.find_worker(1)
	. = ..()
	if(. && worker)
		to_chat(worker, span_userdanger(get_preferred_ui_language(worker) == "ru" ? "Меня обокрали! Сбейте вора с ног, и он всё выронит." : "I have been robbed! Knock the thief down and it will all fall out."))

/datum/enterprise_prank/theft/tableware
	id = "tableware"
	weight = 25
	var/list/tempting = list(
		/obj/item/kitchen,
		/obj/item/plate,
		/obj/item/reagent_containers/glass/cup,
		/obj/item/candle,
	)

/datum/enterprise_prank/theft/tableware/find_loot(mob/living/simple_animal/enterprise_patron/patron)
	for(var/obj/structure/table/table in range(1, patron))
		for(var/obj/item/thing in table.loc)
			if(!thing.anchored && is_type_in_list(thing, tempting))
				return thing
	return null

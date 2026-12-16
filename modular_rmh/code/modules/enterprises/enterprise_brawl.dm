/datum/enterprise
	var/datum/enterprise_brawl/brawl

/datum/enterprise/proc/get_hotheads(mob/living/simple_animal/enterprise_patron/patron)
	var/list/hotheads = list()
	for(var/mob/living/simple_animal/enterprise_patron/other as anything in patrons)
		if(other.is_hothead() && other.z == patron.z && get_dist(other, patron) <= ENTERPRISE_BRAWL_REACH)
			hotheads += other
	return hotheads

/datum/enterprise/proc/start_brawl(list/fighters)
	if(brawl || length(fighters) < 2)
		return null
	var/datum/enterprise_brawl/started = new(src, fighters)
	brawl = started
	log_game("[name]: a brawl broke out between [length(fighters)] guests.")
	note_chronicle("brawl", list("count" = length(fighters)))
	guests_changed()
	return started

/datum/enterprise_brawl
	var/datum/enterprise/enterprise
	var/list/mob/living/simple_animal/enterprise_patron/members = list()
	var/ends_at = 0

/datum/enterprise_brawl/New(datum/enterprise/enterprise, list/fighters)
	src.enterprise = enterprise
	ends_at = world.time + ENTERPRISE_BRAWL_TIME
	for(var/mob/living/simple_animal/enterprise_patron/fighter as anything in fighters)
		members += fighter
		fighter.brawl = src
		fighter.exposed = TRUE
		fighter.release_worker()
		fighter.abandon_order()
		fighter.restart_goal()
	var/mob/living/simple_animal/enterprise_patron/first = members[1]
	first.remark_trouble(ENTERPRISE_PATRON_LINE_BRAWL)
	first.visible_message(span_danger("[first] hurls a mug across the hall, and a brawl breaks out!"))
	playsound(first, "glassbreak", 80, TRUE)
	new /obj/effect/decal/cleanable/debris/glass(get_turf(first))

/datum/enterprise_brawl/Destroy()
	for(var/mob/living/simple_animal/enterprise_patron/fighter as anything in members)
		fighter.brawl = null
	members = null
	if(enterprise?.brawl == src)
		enterprise.brawl = null
	enterprise = null
	return ..()

/datum/enterprise_brawl/proc/drop(mob/living/simple_animal/enterprise_patron/fighter)
	members -= fighter
	fighter.brawl = null
	if(length(members) <= 1)
		finish()

/datum/enterprise_brawl/proc/finish()
	var/datum/enterprise/house = enterprise
	for(var/mob/living/simple_animal/enterprise_patron/fighter as anything in members.Copy())
		fighter.brawl = null
		fighter.start_leaving()
	qdel(src)
	house?.guests_changed()

/datum/enterprise_brawl/proc/find_foe(mob/living/simple_animal/enterprise_patron/fighter)
	var/mob/living/carbon/human/challenger = world.time < fighter.attacked_at + ENTERPRISE_BRAWL_GRUDGE ? fighter.lastattacker_weakref?.resolve() : null
	if(istype(challenger) && challenger.stat == CONSCIOUS && challenger.z == fighter.z && get_dist(fighter, challenger) <= 2)
		return challenger
	var/mob/living/simple_animal/enterprise_patron/nearest
	for(var/mob/living/simple_animal/enterprise_patron/other as anything in members)
		if(other == fighter || other.floored_until || other.z != fighter.z)
			continue
		if(!nearest || get_dist(fighter, other) < get_dist(fighter, nearest))
			nearest = other
	return nearest

/datum/enterprise_brawl/proc/fight(mob/living/simple_animal/enterprise_patron/fighter)
	if(world.time >= ends_at)
		finish()
		return
	if(fighter.health <= ENTERPRISE_BRAWL_KNOCKOUT)
		fighter.get_knocked_out()
		return
	var/mob/living/foe = find_foe(fighter)
	if(!foe)
		finish()
		return
	if(world.time < fighter.next_punch)
		return
	if(get_dist(fighter, foe) > 1 && fighter.close_in(foe))
		return
	fighter.next_punch = world.time + ENTERPRISE_PUNCH_DELAY
	fighter.punch(foe)
	if(prob(ENTERPRISE_BREAK_CHANCE))
		break_something(fighter)

/datum/enterprise_brawl/proc/break_something(mob/living/simple_animal/enterprise_patron/fighter)
	for(var/obj/structure/chair/wood/alt/seat in range(1, fighter))
		if(seat.item_chair && !length(seat.buckled_mobs))
			seat.onkick(fighter)
			return
	for(var/obj/structure/table/table in range(1, fighter))
		var/obj/item/reagent_containers/glass/cup/cup = locate() in table.loc
		if(cup)
			new /obj/effect/decal/cleanable/debris/glass(table.loc)
			playsound(fighter, "glassbreak", 80, TRUE)
			qdel(cup)
			return

/mob/living/simple_animal/enterprise_patron
	var/datum/enterprise_brawl/brawl
	var/next_punch = 0

/mob/living/simple_animal/enterprise_patron/proc/is_hothead()
	return !leaving && !brawl && !floored_until && stat == CONSCIOUS && guest_mood == ENTERPRISE_MOOD_AGGRESSIVE && is_unruly()

/mob/living/simple_animal/enterprise_patron/proc/close_in(atom/foe)
	var/turf/step_to_take = get_step_towards(src, foe)
	if(!step_to_take || step_to_take.is_blocked_turf(TRUE, src))
		return FALSE
	return Move(step_to_take, get_dir(src, step_to_take))

/mob/living/simple_animal/enterprise_patron/proc/punch(mob/living/foe)
	setDir(get_dir(src, foe))
	if(get_dist(src, foe) > 1)
		visible_message(span_danger("[src] throws a mug at [foe]!"))
		playsound(foe, "glassbreak", 60, TRUE)
		new /obj/effect/decal/cleanable/debris/glass(get_turf(foe))
	else
		do_attack_animation(foe)
		playsound(foe, 'sound/combat/hits/punch/punch (1).ogg', 60, TRUE)
		foe.visible_message(span_danger("[src] punches [foe]!"), span_userdanger("[src] punches me!"))
	if(istype(foe, /mob/living/simple_animal/enterprise_patron))
		foe.adjustBruteLoss(rand(ENTERPRISE_PUNCH_MIN, ENTERPRISE_PUNCH_MAX))
	else
		foe.adjustBruteLoss(ENTERPRISE_PUNCH_PLAYER)

/mob/living/simple_animal/enterprise_patron/proc/get_knocked_out()
	thrown_out = TRUE
	leaving = TRUE
	var/datum/enterprise_brawl/fought = brawl
	fall_down()
	if(fought)
		fought.drop(src)

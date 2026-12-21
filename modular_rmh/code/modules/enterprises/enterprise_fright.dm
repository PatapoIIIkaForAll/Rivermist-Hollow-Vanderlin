/proc/enterprise_is_person(mob/living/someone)
	return ishuman(someone) || istype(someone, /mob/living/simple_animal/enterprise_folk)

/mob/living/set_last_attacker(mob/living/attacker)
	. = ..()
	if(attacker && attacker != src)
		SSenterprises.note_violence(src, attacker)

/datum/controller/subsystem/enterprises/proc/note_violence(mob/living/victim, mob/living/attacker)
	if(!initialized || !enterprise_is_person(victim) || !enterprise_is_person(attacker))
		return
	var/datum/enterprise/enterprise = get_enterprise_at(victim)
	enterprise?.witness_fight(victim, attacker)

/mob/living/enter_defeat(reason = DEFEAT_REASON_DAMAGE, severity = DEFEAT_SEVERITY_NORMAL, mob/living/source)
	. = ..()
	if(. && reason != DEFEAT_REASON_HORNY)
		SSenterprises.on_mob_death(null, src)

/datum/controller/subsystem/enterprises/proc/on_mob_death(datum/source, mob/living/victim, gibbed)
	SIGNAL_HANDLER
	if(!initialized || !enterprise_is_person(victim))
		return
	var/datum/enterprise/enterprise = get_enterprise_at(victim)
	enterprise?.witness_death(victim)

/datum/enterprise
	var/next_fight_fright = 0
	var/next_death_fright = 0

/datum/enterprise/proc/is_keeping_order(mob/living/simple_animal/enterprise_patron/victim, mob/living/attacker)
	return istype(victim) && victim.get_trouble() && is_staff(attacker)

/datum/enterprise/proc/witness_fight(mob/living/victim, mob/living/attacker)
	if(world.time < next_fight_fright || is_keeping_order(victim, attacker))
		return 0
	next_fight_fright = world.time + ENTERPRISE_FRIGHT_COOLDOWN
	return startle(victim, ENTERPRISE_FRIGHT_FIGHT, list(victim, attacker))

/datum/enterprise/proc/witness_death(mob/living/victim)
	if(world.time < next_death_fright)
		return 0
	next_death_fright = world.time + ENTERPRISE_FRIGHT_COOLDOWN
	next_fight_fright = next_death_fright
	var/mob/living/killer = victim.lastattacker_weakref?.resolve()
	if(killer && (killer.z != victim.z || get_dist(killer, victim) > ENTERPRISE_PATRON_SIGHT_RANGE))
		killer = null
	if(ishuman(killer) && !is_staff(killer))
		raise_alarm(killer)
	return startle(victim, killer ? ENTERPRISE_FRIGHT_KILL : ENTERPRISE_FRIGHT_DEATH, list(victim, killer))

/datum/enterprise/proc/startle(atom/scene, kind, list/involved)
	. = 0
	var/turf/place = get_turf(scene)
	if(!place)
		return
	for(var/mob/living/simple_animal/enterprise_folk/watcher in hearers(ENTERPRISE_PATRON_SIGHT_RANGE, place))
		if((watcher in involved) || !watcher.can_take_alarm())
			continue
		addtimer(CALLBACK(watcher, TYPE_PROC_REF(/mob/living/simple_animal/enterprise_folk, take_alarm), kind, place, !.), rand(1, 1.5 SECONDS))
		.++

/mob/living/simple_animal/enterprise_folk/proc/can_take_alarm()
	return enterprise && stat == CONSCIOUS

/mob/living/simple_animal/enterprise_folk/proc/get_alarm_lines(kind)
	return get_lines(kind)

/mob/living/simple_animal/enterprise_folk/proc/take_alarm(kind, turf/place, first)
	if(QDELETED(src) || !can_take_alarm())
		return FALSE
	if(place.z == z && place != loc)
		setDir(get_dir(src, place))
	var/list/choices = get_alarm_lines(kind)
	if(length(choices) && (first || prob(ENTERPRISE_FRIGHT_SHOUT_CHANCE)))
		say(pronounce(pick(choices)), forced = "fright")
	if(kind == ENTERPRISE_FRIGHT_KILL && prob(ENTERPRISE_FRIGHT_SCREAM_CHANCE))
		scream()
	return TRUE

/mob/living/simple_animal/enterprise_folk/proc/scream()
	var/static/list/screams = list(
		'sound/vo/male/gen/scream (1).ogg',
		'sound/vo/male/gen/scream (2).ogg',
		'sound/vo/male/gen/scream (3).ogg',
	)
	var/static/list/female_screams = list(
		'sound/vo/female/gen/scream (1).ogg',
		'sound/vo/female/gen/scream (2).ogg',
		'sound/vo/female/gen/scream (3).ogg',
	)
	playsound(src, pick(gender == FEMALE ? female_screams : screams), 70, TRUE)
	manual_emote("screams!")

/mob/living/simple_animal/enterprise_patron/proc/is_brave()
	return might >= ENTERPRISE_BRAVE_MIGHT

/mob/living/simple_animal/enterprise_patron/can_take_alarm()
	return ..() && !leaving && !brawl && !floored_until

/mob/living/simple_animal/enterprise_patron/take_alarm(kind, turf/place, first)
	. = ..()
	if(!.)
		return
	if(kind == ENTERPRISE_FRIGHT_KILL && !is_brave())
		run_away()
		return
	if(!COOLDOWN_FINISHED(src, grudge_cooldown))
		return
	COOLDOWN_START(src, grudge_cooldown, ENTERPRISE_PRANK_GRUDGE)
	change_mood(-1, ENTERPRISE_MOOD_CAUSE_ROWDY)

/mob/living/simple_animal/enterprise_patron/proc/run_away()
	abandon_order()
	set_pace(ENTERPRISE_FLIGHT_DELAY)
	start_leaving()

/mob/living/simple_animal/enterprise_folk/worker/can_take_alarm()
	return ..() && !leaving && !floored_until

/mob/living/simple_animal/enterprise_folk/worker/get_alarm_lines(kind)
	return get_lines("work_[kind]")

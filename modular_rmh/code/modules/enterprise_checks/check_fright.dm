/datum/enterprise_check/fright
	name = "Shouts at a fight, a theft and a killing"
	name_ru = "Крики при драке, краже и убийстве"
	needs = list("guest_kinds")

/datum/enterprise_check/fright/proc/bring_onlooker(atom/near, patron_type = /mob/living/simple_animal/enterprise_patron, might = 10)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	var/mob/living/simple_animal/enterprise_patron/guest = invite(patron_type)
	guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	guest.forceMove(stage.get_spot_by(near))
	guest.might = might
	guest.remarks.Cut()
	return guest

/datum/enterprise_check/fright/proc/calm_down()
	enterprise.next_fight_fright = 0
	enterprise.next_death_fright = 0

/datum/enterprise_check/fright/conduct()
	var/datum/enterprise_room/hall = get_room(ENTERPRISE_PURPOSE_SERVICE_HALL)
	var/turf/scene = stage.get_free_turf(hall)
	for(var/turf/member as anything in hall.turfs)
		if(stage.is_free(member) && get_dist(member, hall.turfs[1]) > 4)
			scene = member
			break
	check_lines()
	check_fight(scene)
	check_peacekeeper(scene)
	check_kill(scene)
	check_death(scene)
	check_workers(scene)

/datum/enterprise_check/fright/proc/check_lines()
	for(var/kind in list(ENTERPRISE_FRIGHT_FIGHT, ENTERPRISE_FRIGHT_THEFT, ENTERPRISE_FRIGHT_KILL, ENTERPRISE_FRIGHT_DEATH))
		CHECK_THAT(length(GLOB.enterprise_folk_lines[kind]) >= 3, "Guests have few words for [kind]")
		CHECK_THAT(length(GLOB.enterprise_folk_lines["work_[kind]"]) >= 2, "Workers have few words for [kind]")

/datum/enterprise_check/fright/proc/check_fight(turf/scene)
	calm_down()
	var/mob/living/carbon/human/first = stage.hire(null, scene)
	var/mob/living/carbon/human/second = stage.hire(null, first)
	var/mob/living/simple_animal/enterprise_patron/near = bring_onlooker(first)
	var/mob/living/simple_animal/enterprise_patron/fighter = bring_onlooker(first)
	fighter.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	near.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	var/heard = enterprise.witness_fight(first, second)
	CHECK_THAT(heard >= 2, "A fight of two players is seen by [heard] guests")
	CHECK_SAME(enterprise.witness_fight(first, second), 0, "The fright right after the first one")
	calm_down()
	COOLDOWN_RESET(near, grudge_cooldown)
	first.set_last_attacker(second)
	CHECK_THAT(enterprise.next_fight_fright > world.time, "A blow between players is not noticed")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_upset), near), 4 SECONDS), "The guest does not mind a fight: the mood is [near.guest_mood]")
	CHECK_THAT(!near.leaving, "The guest runs away from a mere fight")
	calm_down()
	CHECK_SAME(enterprise.witness_fight(near, fighter), enterprise.startle(near, ENTERPRISE_FRIGHT_FIGHT, list(near, fighter)), "Those who fight are counted among the onlookers")
	clear_guests()
	stage.dismiss(first)
	stage.dismiss(second)

/datum/enterprise_check/fright/proc/is_upset(mob/living/simple_animal/enterprise_patron/guest)
	return guest.guest_mood < ENTERPRISE_MOOD_NEUTRAL

/datum/enterprise_check/fright/proc/check_peacekeeper(turf/scene)
	calm_down()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), scene)
	var/mob/living/simple_animal/enterprise_patron/brute = bring_onlooker(worker)
	var/mob/living/simple_animal/enterprise_patron/quiet = bring_onlooker(worker)
	bring_onlooker(worker)
	brute.rowdy = TRUE
	brute.exposed = TRUE
	CHECK_SAME(enterprise.witness_fight(brute, worker), 0, "The guests who mind a worker keeping order")
	CHECK_THAT(enterprise.witness_fight(quiet, worker) > 0, "Nobody minds a worker who strikes a quiet guest")
	clear_guests()
	stage.dismiss(worker)

/datum/enterprise_check/fright/proc/check_kill(turf/scene)
	calm_down()
	var/mob/living/carbon/human/killer = stage.hire(null, scene)
	var/mob/living/simple_animal/enterprise_patron/victim = bring_onlooker(killer)
	var/mob/living/simple_animal/enterprise_patron/timid = bring_onlooker(killer)
	var/mob/living/simple_animal/enterprise_patron/brave = bring_onlooker(killer, /mob/living/simple_animal/enterprise_patron/knight, 15)
	brave.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	victim.set_last_attacker(killer)
	calm_down()
	victim.death()
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_running), timid), 4 SECONDS), "A timid guest stays next to a killer")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_upset), brave), 4 SECONDS), "A brave guest does not mind a killing")
	CHECK_THAT(!brave.leaving, "A brave guest runs away")
	CHECK_THAT(killer in enterprise.get_offenders(), "Nobody is after the killer")
	GLOB.outlawed_players -= killer.real_name
	GLOB.enterprise_wanted -= killer.real_name
	qdel(victim)
	clear_guests()
	stage.dismiss(killer)

/datum/enterprise_check/fright/proc/is_running(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest) || guest.leaving

/datum/enterprise_check/fright/proc/check_death(turf/scene)
	calm_down()
	var/mob/living/carbon/human/stray = stage.hire(null, scene)
	var/mob/living/simple_animal/enterprise_patron/timid = bring_onlooker(stray)
	timid.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	stray.defeat_explicit_death()
	CHECK_THAT(enterprise.next_death_fright > world.time, "The death of a player is not noticed")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_upset), timid), 4 SECONDS), "The guest does not mind a death")
	CHECK_THAT(!timid.leaving, "The guest runs from a death without a killer")
	clear_guests()
	stage.dismiss(stray)

/datum/enterprise_check/fright/proc/check_workers(turf/scene)
	var/mob/living/carbon/human/owner = stage.hire_owner()
	enterprise.book_balance = 1000
	var/datum/enterprise_hand/barman = enterprise.make_hand(/datum/enterprise_hand/barman, 2)
	CHECK_NEEDED(barman.start_work(owner), "The barman has not come to work")
	barman.body.ai_controller.set_ai_status(AI_STATUS_OFF)
	barman.body.forceMove(scene)
	calm_down()
	var/seen = enterprise.startle(scene, ENTERPRISE_FRIGHT_KILL, list(owner))
	CHECK_SAME(seen, 1, "The workers who saw a killing")
	sleep(2 SECONDS)
	CHECK_THAT(!barman.body.leaving && barman.on_duty, "A worker runs away from a killing")
	qdel(barman)

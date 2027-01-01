/// Farm animals stop breeding once enough young are around, and males never strike a female that cannot mate yet.
/datum/unit_test/animal_breeding
	abstract_type = /datum/unit_test/animal_breeding

/datum/unit_test/animal_breeding/proc/spawn_animal(animal_type, animal_gender, steps_up)
	var/mob/living/simple_animal/animal = allocate(animal_type, locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + steps_up, run_loc_floor_bottom_left.z))
	animal.gender = animal_gender
	return animal

/// Spawns an adult that can breed; some species only do so once tamed.
/datum/unit_test/animal_breeding/proc/spawn_breeder(animal_type, animal_gender, steps_up)
	var/mob/living/simple_animal/animal = spawn_animal(animal_type, animal_gender, steps_up)
	if(!animal.GetComponent(/datum/component/breed))
		animal.tamed()
	return animal

/// Sends the male looking for a partner once and returns whom he picked.
/datum/unit_test/animal_breeding/proc/pick_partner(mob/living/male)
	var/datum/ai_behavior/search = GET_AI_BEHAVIOR(/datum/ai_behavior/find_partner)
	male.ai_controller.clear_blackboard_key(BB_BABIES_TARGET)
	search.perform(1, male.ai_controller, BB_BABIES_TARGET, BB_BABIES_PARTNER_TYPES, BB_BABIES_CHILD_TYPES)
	return male.ai_controller.blackboard[BB_BABIES_TARGET]

/// Sends the male to mate with the female once.
/datum/unit_test/animal_breeding/proc/try_mating(mob/living/male, mob/living/female)
	var/datum/ai_behavior/mating = GET_AI_BEHAVIOR(/datum/ai_behavior/make_babies)
	male.ai_controller.set_blackboard_key(BB_BABIES_TARGET, female)
	mating.perform(1, male.ai_controller, BB_BABIES_TARGET, BB_BABIES_CHILD_TYPES)

/datum/unit_test/animal_breeding/young_stop_the_search

/datum/unit_test/animal_breeding/young_stop_the_search/Run()
	// male = list(female, young female, young male)
	var/list/species = list(
		/mob/living/simple_animal/hostile/retaliate/bull = list(/mob/living/simple_animal/hostile/retaliate/cow, /mob/living/simple_animal/hostile/retaliate/cow/cowlet, /mob/living/simple_animal/hostile/retaliate/cow/cowlet/bullet),
		/mob/living/simple_animal/hostile/retaliate/goatmale = list(/mob/living/simple_animal/hostile/retaliate/goat, /mob/living/simple_animal/hostile/retaliate/goat/goatlet, /mob/living/simple_animal/hostile/retaliate/goat/goatlet/boy),
		/mob/living/simple_animal/hostile/retaliate/trufflepig/male = list(/mob/living/simple_animal/hostile/retaliate/trufflepig/female, /mob/living/simple_animal/hostile/retaliate/trufflepig/piglet, /mob/living/simple_animal/hostile/retaliate/trufflepig/piglet/boy),
		/mob/living/simple_animal/hostile/retaliate/saigabuck = list(/mob/living/simple_animal/hostile/retaliate/saiga, /mob/living/simple_animal/hostile/retaliate/saiga/saigakid, /mob/living/simple_animal/hostile/retaliate/saiga/saigakid/boy),
		/mob/living/simple_animal/hostile/retaliate/saiga/horse/male = list(/mob/living/simple_animal/hostile/retaliate/saiga/horse, /mob/living/simple_animal/hostile/retaliate/saiga/horse/kid, /mob/living/simple_animal/hostile/retaliate/saiga/horse/kid/boy),
		/mob/living/simple_animal/hostile/retaliate/saiga/terrorbird = list(/mob/living/simple_animal/hostile/retaliate/saiga/terrorbird, /mob/living/simple_animal/hostile/retaliate/saiga/terrorbird/chick, /mob/living/simple_animal/hostile/retaliate/saiga/terrorbird/chick),
		/mob/living/simple_animal/hostile/retaliate/honse/male = list(/mob/living/simple_animal/hostile/retaliate/honse, /mob/living/simple_animal/hostile/retaliate/honse/kid, /mob/living/simple_animal/hostile/retaliate/honse/kid/male),
		/mob/living/simple_animal/hostile/retaliate/dog/male = list(/mob/living/simple_animal/hostile/retaliate/dog/female, /mob/living/simple_animal/hostile/retaliate/dog/puppy, /mob/living/simple_animal/hostile/retaliate/dog/puppy),
	)
	for(var/male_type in species)
		var/list/family = species[male_type]
		var/mob/living/male = spawn_breeder(male_type, MALE, 0)
		var/mob/living/female = spawn_breeder(family[1], FEMALE, 1)
		var/list/young = list(spawn_animal(family[2], FEMALE, 2), spawn_animal(family[3], MALE, 2))
		if(pick_partner(male) != female)
			TEST_FAIL("[male_type] should pick a ready female while only two young are around.")
		young += spawn_animal(family[2], FEMALE, 3)
		if(pick_partner(male))
			TEST_FAIL("[male_type] should not look for a partner with three young around.")
		qdel(male)
		qdel(female)
		QDEL_LIST(young)

/datum/unit_test/animal_breeding/mating_never_strikes

/datum/unit_test/animal_breeding/mating_never_strikes/Run()
	var/mob/living/simple_animal/cow = spawn_animal(/mob/living/simple_animal/hostile/retaliate/cow, FEMALE, 1)
	var/mob/living/simple_animal/first_bull = spawn_animal(/mob/living/simple_animal/hostile/retaliate/bull, MALE, 0)
	var/mob/living/simple_animal/second_bull = spawn_animal(/mob/living/simple_animal/hostile/retaliate/bull, MALE, 2)
	var/datum/component/breed/cow_breeding = cow.GetComponent(/datum/component/breed)

	try_mating(first_bull, cow)
	TEST_ASSERT(cow_breeding.pregnant, "The first bull should have bred with the cow.")
	TEST_ASSERT_EQUAL(cow.health, cow.maxHealth, "Mating should not hurt the cow.")
	for(var/i in 1 to 5)
		try_mating(second_bull, cow)
	TEST_ASSERT_EQUAL(cow.health, cow.maxHealth, "A second bull should leave a cow that is not ready unhurt.")

	second_bull.cmode = TRUE
	for(var/i in 1 to 10)
		second_bull.AttackingTarget(cow)
	TEST_ASSERT(cow.health < cow.maxHealth, "A bull in combat mode should still hurt the cow.")

/datum/unit_test/animal_breeding/full_level_stops_the_search

/datum/unit_test/animal_breeding/full_level_stops_the_search/Run()
	var/mob/living/bull = spawn_breeder(/mob/living/simple_animal/hostile/retaliate/bull, MALE, 0)
	var/mob/living/cow = spawn_breeder(/mob/living/simple_animal/hostile/retaliate/cow, FEMALE, 1)
	spawn_animal(/mob/living/simple_animal/hostile/retaliate/cow/cowlet, FEMALE, 2)
	var/mob/living/dead_cow = spawn_animal(/mob/living/simple_animal/hostile/retaliate/cow, FEMALE, 2)
	dead_cow.death()
	var/turf/other_level = locate(1, 1, run_loc_floor_bottom_left.z == 1 ? 2 : 1)
	var/mob/living/far_cow = allocate(/mob/living/simple_animal/hostile/retaliate/cow, other_level)
	TEST_ASSERT_EQUAL(far_cow.z, other_level.z, "Test setup needs a cow on another level.")

	var/datum/ai_behavior/find_partner/search = GET_AI_BEHAVIOR(/datum/ai_behavior/find_partner)
	search.max_herd = 4
	if(pick_partner(bull) != cow)
		TEST_FAIL("Three living cattle under a limit of four should leave the bull looking; dead ones and other levels do not count.")
	spawn_animal(/mob/living/simple_animal/hostile/retaliate/cow/cowlet/bullet, MALE, 2)
	if(pick_partner(bull))
		TEST_FAIL("Four living cattle under a limit of four should stop the bull.")
	search.max_herd = initial(search.max_herd)

/datum/unit_test/animal_breeding/mating_costs_hunger

/datum/unit_test/animal_breeding/mating_costs_hunger/Run()
	var/mob/living/bull = spawn_breeder(/mob/living/simple_animal/hostile/retaliate/bull, MALE, 0)
	var/mob/living/cow = spawn_breeder(/mob/living/simple_animal/hostile/retaliate/cow, FEMALE, 1)
	SEND_SIGNAL(bull, COMSIG_MOB_FILL_HUNGER)
	SEND_SIGNAL(cow, COMSIG_MOB_FILL_HUNGER)
	try_mating(bull, cow)
	TEST_ASSERT_EQUAL(round(SEND_SIGNAL(bull, COMSIG_MOB_RETURN_HUNGER), 0.1), 80, "Mating should take a fifth of the male's fill.")
	TEST_ASSERT_EQUAL(round(SEND_SIGNAL(cow, COMSIG_MOB_RETURN_HUNGER), 0.1), 60, "Mating should take two fifths of the female's fill.")

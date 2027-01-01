/// The blow that breaks the ice of a frost trap lands twice, and only that one.
/datum/unit_test/frost_trap_doubles_the_blow

/datum/unit_test/frost_trap_doubles_the_blow/Run()
	var/mob/living/simple_animal/victim = allocate(/mob/living/simple_animal/hostile/retaliate/cow)
	TEST_ASSERT(victim.apply_status_effect(/datum/status_effect/frost_trap), "Test setup needs a trapped animal.")
	victim.apply_damage(5, BRUTE)
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 10, "The blow that breaks the ice should hurt twice.")
	TEST_ASSERT(!victim.has_status_effect(/datum/status_effect/frost_trap), "The blow should break the ice.")
	victim.apply_damage(5, BRUTE)
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 15, "A blow after the ice is gone should hurt once.")

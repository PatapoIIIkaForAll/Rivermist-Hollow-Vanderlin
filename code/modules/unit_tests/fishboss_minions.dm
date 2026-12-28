/datum/unit_test/fishboss_minions

/datum/unit_test/fishboss_minions/Run()
	var/mob/living/simple_animal/hostile/boss/fishboss/duke = allocate(/mob/living/simple_animal/hostile/boss/fishboss)
	var/datum/ai_controller/controller = duke.ai_controller
	var/datum/component/minion_tracker/tracker = duke.GetComponent(/datum/component/minion_tracker)
	var/datum/ai_behavior/summon = GET_AI_BEHAVIOR(/datum/ai_behavior/fishboss_summon_minions)
	var/datum/ai_behavior/deep_call = GET_AI_BEHAVIOR(/datum/ai_behavior/fishboss_deep_call)
	var/datum/ai_planning_subtree/planning = locate(/datum/ai_planning_subtree/fishboss_summon_minions) in controller.planning_subtrees
	controller.set_blackboard_key(BB_RAGE_PHASE, 3)

	controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	planning.SelectBehaviors(controller, 0.5)
	TEST_ASSERT(!LAZYACCESS(controller.current_behaviors, summon), "The Duke calls his folk with nobody to fight")
	controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, allocate(/mob/living/carbon/human))
	planning.SelectBehaviors(controller, 0.5)
	TEST_ASSERT(LAZYACCESS(controller.current_behaviors, summon), "The Duke does not call his folk in a fight")

	summon.perform(1, controller, BB_MINIONS_TO_SPAWN)
	TEST_ASSERT_EQUAL(length(tracker.tracked_minions), duke.max_minions, "The first wave does not fill the Duke's guard")
	summon.perform(1, controller, BB_MINIONS_TO_SPAWN)
	deep_call.perform(1, controller)
	TEST_ASSERT_EQUAL(length(tracker.tracked_minions), duke.max_minions, "The Duke calls more folk than he may keep")

	var/mob/living/fallen = tracker.tracked_minions[1]
	fallen.death()
	TEST_ASSERT_EQUAL(duke.get_minion_places(), 1, "A dead minion does not free its place")

	var/waves = duke.minion_reserve + 1
	for(var/wave in 1 to waves)
		for(var/mob/living/minion as anything in tracker.tracked_minions.Copy())
			qdel(minion)
		summon.perform(1, controller, BB_MINIONS_TO_SPAWN)
	TEST_ASSERT_EQUAL(duke.minion_reserve, 0, "The Duke's reserve does not run out")
	TEST_ASSERT_EQUAL(length(tracker.tracked_minions), 0, "The Duke calls folk with no reserve left")

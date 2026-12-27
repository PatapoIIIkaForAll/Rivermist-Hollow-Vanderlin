/datum/unit_test/body_storage_destroy_clears_organ_and_owner_refs
#ifdef FOCUS_GC_RUNTIME_REGRESSION_TEST
	focus = TRUE
#endif

/datum/unit_test/body_storage_destroy_clears_organ_and_owner_refs/Run()
	var/mob/living/carbon/human/organ_owner = allocate(/mob/living/carbon/human)
	var/obj/item/organ/genitals/penis/penis = allocate(/obj/item/organ/genitals/penis)

	TEST_ASSERT(penis.Insert(organ_owner), "Penis organ should insert into the test owner.")
	var/datum/component/body_storage/penis/storage = penis.GetComponent(/datum/component/body_storage/penis)
	TEST_ASSERT_NOTNULL(storage, "Inserted penis should have body storage.")

	qdel(penis)

	TEST_ASSERT(QDELETED(penis), "Penis organ should be qdeleted.")
	TEST_ASSERT_NULL(storage.organ_storing, "Body storage should not keep a strong reference to its qdeleted organ.")
	TEST_ASSERT_NULL(storage.owner, "Body storage should not keep a strong reference to the organ owner after deletion.")

/datum/unit_test/split_personality_backseat_destroy_clears_trauma_ref
#ifdef FOCUS_GC_RUNTIME_REGRESSION_TEST
	focus = TRUE
#endif

/datum/unit_test/split_personality_backseat_destroy_clears_trauma_ref/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	var/datum/brain_trauma/severe/split_personality/trauma = allocate(/datum/brain_trauma/severe/split_personality)
	var/mob/living/split_personality/backseat = allocate(/mob/living/split_personality, body, trauma)

	TEST_ASSERT_EQUAL(backseat.trauma, trauma, "Split personality backseat should keep the trauma reference before deletion.")
	TEST_ASSERT_EQUAL(backseat.body, body, "Split personality backseat should keep the body reference before deletion.")

	qdel(backseat)

	TEST_ASSERT(QDELETED(backseat), "Split personality backseat should be qdeleted.")
	TEST_ASSERT_NULL(backseat.trauma, "Split personality backseat should clear its trauma reference when deleted.")
	TEST_ASSERT_NULL(backseat.body, "Split personality backseat should clear its body reference when deleted.")

/datum/unit_test/minotaur_ground_slam_skips_targets_deleted_by_damage
#ifdef FOCUS_GC_RUNTIME_REGRESSION_TEST
	focus = TRUE
#endif

/mob/living/simple_animal/hostile/retaliate/unit_test_shockwave_deleted_victim
	name = "unit test shockwave victim"
	health = 1
	maxHealth = 1

/mob/living/simple_animal/hostile/retaliate/unit_test_shockwave_deleted_victim/adjustBruteLoss(amount, updating_health = TRUE, forced = FALSE, damage_type, can_crit = FALSE, true_heal = FALSE)
	. = ..()
	qdel(src)

/datum/unit_test/minotaur_ground_slam_skips_targets_deleted_by_damage/Run()
	var/mob/living/simple_animal/hostile/retaliate/minotaur/boss = allocate(/mob/living/simple_animal/hostile/retaliate/minotaur)
	var/turf/victim_turf = get_step(get_turf(boss), EAST)
	TEST_ASSERT_NOTNULL(victim_turf, "Test map should have an adjacent turf for the shockwave victim.")
	var/mob/living/simple_animal/hostile/retaliate/unit_test_shockwave_deleted_victim/victim = allocate(/mob/living/simple_animal/hostile/retaliate/unit_test_shockwave_deleted_victim, victim_turf)
	var/datum/ai_controller/minotaur/controller = boss.ai_controller
	var/datum/ai_behavior/minotaur_ground_slam/slam = allocate(/datum/ai_behavior/minotaur_ground_slam)

	slam.shockwave_effect(controller, 1)

	TEST_ASSERT(QDELETED(victim), "Shockwave damage should delete the low-health victim without throwing it afterward.")

/// A ghost deleted with nobody connected leaves no new ghost behind and lets go of the mind; a chain of them once pinned a mind.
/datum/unit_test/deleted_ghost_leaves_no_ghost
#ifdef FOCUS_GC_RUNTIME_REGRESSION_TEST
	focus = TRUE
#endif

/datum/unit_test/deleted_ghost_leaves_no_ghost/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	body.mind_initialize()
	var/datum/mind/body_mind = body.mind
	body.ckey = "deletedghosttest"
	var/mob/dead/observer/ghost = body.ghostize(FALSE)
	TEST_ASSERT(istype(ghost), "Test setup: a keyed body should leave a ghost.")
	TEST_ASSERT_EQUAL(ghost.mind, body_mind, "Test setup: the ghost should point at the body's mind.")
	var/turf/spot = get_turf(ghost)

	qdel(ghost)

	TEST_ASSERT_NULL(ghost.mind, "A deleted ghost must let go of the mind at once.")
	TEST_ASSERT_NULL(body_mind.current_ghost, "The mind must forget a deleted ghost.")
	for(var/mob/dead/observer/other in spot)
		if(other.mind == body_mind)
			ghost = null
			qdel(other)
			TEST_FAIL("A deleted ghost with nobody connected must not leave another ghost holding its mind.")
			return
	ghost = null

/// Buttons and the drop landing call back into the palette while the HUD holding it is being deleted.
/datum/unit_test/hud_with_palette_buttons_deletes_cleanly
#ifdef FOCUS_GC_RUNTIME_REGRESSION_TEST
	focus = TRUE
#endif

/datum/unit_test/hud_with_palette_buttons_deletes_cleanly/Run()
	var/mob/living/carbon/human/viewer = allocate(/mob/living/carbon/human)
	var/datum/hud/human/hud = new(viewer)
	viewer.set_hud_used(hud)
	var/list/buttons = list()
	for(var/i in 1 to 2)
		var/datum/action/action = allocate(/datum/action)
		action.Grant(viewer)
		var/atom/movable/screen/movable/action_button/button = action.viewers[hud]
		TEST_ASSERT_NOTNULL(button, "Test setup needs a button on the HUD.")
		hud.position_action(button, SCRN_OBJ_IN_PALETTE)
		buttons += button
	hud.generate_landings()
	TEST_ASSERT_EQUAL(length(hud.palette_actions.actions), 2, "Test setup needs both buttons in the palette.")

	qdel(hud)

	TEST_ASSERT(QDELETED(hud), "The HUD should be deleted.")
	for(var/atom/movable/screen/movable/action_button/button as anything in buttons)
		TEST_ASSERT(QDELETED(button), "A palette button outlived its HUD.")

/// Organs and limbs left by a gib must not keep the deleted body in memory.
/datum/unit_test/gore_lets_go_of_deleted_body
#ifdef FOCUS_GC_RUNTIME_REGRESSION_TEST
	focus = TRUE
#endif

/datum/unit_test/gore_lets_go_of_deleted_body/Run()
	for(var/body_type in list(/mob/living/carbon/human, /mob/living/carbon/human/species/elf/dark, /mob/living/carbon/human/species/dullahan))
		var/mob/living/carbon/human/body = allocate(body_type)
		var/list/remains = body.bodyparts + body.internal_organs
		body.gib()
		if(!QDELETED(body))
			qdel(body)
		var/limbs_left = 0
		var/organs_left = 0
		for(var/obj/item/remain as anything in remains)
			if(QDELETED(remain))
				continue
			if(isorgan(remain))
				organs_left++
			for(var/var_name in remain.vars)
				if(remain.vars[var_name] == body)
					TEST_FAIL("[remain.type] still holds the deleted [body_type] in [var_name].")
			if(!isbodypart(remain))
				continue
			limbs_left++
			var/obj/item/bodypart/limb = remain
			limb.update_icon_dropped()
			limb.get_blood_splatter_color()
		if(!limbs_left || !organs_left)
			TEST_FAIL("Gibbing [body_type] left [limbs_left] limbs and [organs_left] organs; the test needs both.")

/// A limb sewn onto somebody else keeps its own look, also after its first body is gone.
/datum/unit_test/foreign_limb_keeps_its_look
#ifdef FOCUS_GC_RUNTIME_REGRESSION_TEST
	focus = TRUE
#endif

/datum/unit_test/foreign_limb_keeps_its_look/Run()
	var/mob/living/carbon/human/donor = allocate(/mob/living/carbon/human/species/human/northern)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/species/human/northern)
	donor.skin_tone = "112233"
	patient.skin_tone = "445566"
	donor.update_body_parts(TRUE)
	patient.update_body_parts(TRUE)
	var/obj/item/bodypart/arm = donor.get_bodypart(BODY_ZONE_L_ARM)
	arm.drop_limb(TRUE)
	var/own_tone = arm.skin_tone
	arm.replace_limb(patient, TRUE)
	TEST_ASSERT_EQUAL(arm.owner, patient, "Test setup needs the arm on the patient.")
	var/obj/item/bodypart/patient_leg = patient.get_bodypart(BODY_ZONE_L_LEG)
	TEST_ASSERT_NOTEQUAL(own_tone, patient_leg.skin_tone, "Test setup needs two different skin tones.")
	arm.update_limb()
	TEST_ASSERT_EQUAL(arm.skin_tone, own_tone, "A foreign arm should keep its look while its first body exists.")

	qdel(donor)
	arm.update_limb()
	TEST_ASSERT_EQUAL(arm.skin_tone, own_tone, "A foreign arm should keep its look after its first body is deleted.")

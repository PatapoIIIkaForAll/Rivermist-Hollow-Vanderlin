/// Sharpness of blades: what it does to damage, what a parry costs, what a stone restores.
/datum/unit_test/weapon_sharpness
	abstract_type = /datum/unit_test/weapon_sharpness
	/// Middle of the test room.
	var/turf/centre
	/// Fighters given a mind, which has to come off before they are deleted.
	var/list/mob/living/minded = list()

/datum/unit_test/weapon_sharpness/New()
	. = ..()
	centre = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)

/datum/unit_test/weapon_sharpness/Destroy()
	for(var/mob/living/fighter as anything in minded)
		fighter.mind = null
	minded.Cut()
	centre = null
	return ..()

/// A skilled fighter of average strength holding a new weapon_type.
/datum/unit_test/weapon_sharpness/proc/make_fighter(weapon_type, turf/where = centre)
	var/mob/living/carbon/human/fighter = allocate(/mob/living/carbon/human, where)
	var/obj/item/weapon = allocate(weapon_type, where)
	fighter.put_in_active_hand(weapon)
	if(weapon.associated_skill)
		fighter.set_skillrank(weapon.associated_skill, 5)
	fighter.update_a_intents()
	fighter.cmode = TRUE
	set_strength(fighter, 10)
	set_sharpness(weapon, 100)
	return fighter

/datum/unit_test/weapon_sharpness/proc/set_strength(mob/living/fighter, strength)
	fighter.attributes.raw_attribute_list[STAT_STRENGTH] = strength
	fighter.attributes.attribute_list[STAT_STRENGTH] = strength

/datum/unit_test/weapon_sharpness/proc/set_sharpness(obj/item/blade, percent)
	blade.blade_int = blade.max_blade_int * percent / 100

/// Selects one of the intents the held weapon offers. Returns FALSE if it does not offer it.
/datum/unit_test/weapon_sharpness/proc/use_intent(mob/living/fighter, intent_type)
	for(var/datum/intent/candidate as anything in fighter.possible_a_intents)
		if(candidate.type != intent_type)
			continue
		fighter.a_intent = candidate
		fighter.used_intent = candidate
		candidate.afterchange()
		return TRUE
	return FALSE

/// A dulling sword loses the strength bonus first and its own damage last.
/datum/unit_test/weapon_sharpness/damage_by_sharpness

/datum/unit_test/weapon_sharpness/damage_by_sharpness/Run()
	var/mob/living/carbon/human/attacker = make_fighter(/obj/item/weapon/sword)
	var/obj/item/sword = attacker.get_active_held_item()
	TEST_ASSERT(istype(sword, /obj/item/weapon/sword), "Test setup: the attacker could not hold the sword.")
	TEST_ASSERT(use_intent(attacker, /datum/intent/sword/cut), "Test setup: the sword offers no cut.")
	var/list/percents = list(100, 80, 62.5, 45, 21, 19, 10, 0)
	var/list/expected_by_strength = list(
		"10" = list(20, 20, 20, 20, 20, 8, 4, 1),
		"14" = list(28, 28, 24, 20, 20, 8, 4, 1),
	)
	for(var/strength in expected_by_strength)
		set_strength(attacker, text2num(strength))
		var/list/expected = expected_by_strength[strength]
		for(var/i in 1 to length(percents))
			set_sharpness(sword, percents[i])
			TEST_ASSERT_EQUAL(get_complex_damage(sword, attacker), expected[i], "Wrong sword cut damage at Strength [strength] with the edge at [percents[i]]%.")

/// The bonus of a strong attack needs an edge; the weapon's own damage does not.
/datum/unit_test/weapon_sharpness/intent_bonus_fades

/datum/unit_test/weapon_sharpness/intent_bonus_fades/Run()
	var/mob/living/carbon/human/attacker = make_fighter(/obj/item/weapon/axe/iron)
	var/obj/item/axe = attacker.get_active_held_item()
	TEST_ASSERT(istype(axe, /obj/item/weapon/axe/iron), "Test setup: the attacker could not hold the axe.")
	TEST_ASSERT(axe.max_blade_int > 0, "Test setup: the axe has no edge.")
	TEST_ASSERT(use_intent(attacker, /datum/intent/axe/chop), "Test setup: the axe offers no chop.")
	var/damfactor = attacker.used_intent.damfactor
	TEST_ASSERT(damfactor > 1, "Test setup: the chop needs a damage bonus.")
	var/full_damage = round(axe.force * damfactor, 1)
	var/base_damage = round(axe.force, 1)
	TEST_ASSERT(full_damage > base_damage, "Test setup: the bonus is lost in rounding.")

	TEST_ASSERT_EQUAL(get_complex_damage(axe, attacker), full_damage, "A sharp axe should chop with its whole bonus.")
	set_sharpness(axe, 80)
	TEST_ASSERT_EQUAL(get_complex_damage(axe, attacker), full_damage, "An axe at 80% should still chop with its whole bonus.")
	set_sharpness(axe, 45)
	TEST_ASSERT_EQUAL(get_complex_damage(axe, attacker), base_damage, "An axe at 45% should have lost the bonus and nothing else.")

/// A weapon without an edge cannot be dull, whatever the attack.
/datum/unit_test/weapon_sharpness/edgeless_stab

/datum/unit_test/weapon_sharpness/edgeless_stab/Run()
	var/mob/living/carbon/human/attacker = make_fighter(/obj/item/weapon/mace/warhammer/steel)
	var/obj/item/hammer = attacker.get_active_held_item()
	TEST_ASSERT(istype(hammer, /obj/item/weapon/mace/warhammer/steel), "Test setup: the attacker could not hold the warhammer.")
	TEST_ASSERT(!hammer.max_blade_int, "Test setup: the warhammer has an edge.")
	TEST_ASSERT(use_intent(attacker, /datum/intent/mace/warhammer/stab), "Test setup: the warhammer offers no thrust.")
	TEST_ASSERT_EQUAL(get_complex_damage(hammer, attacker), round(hammer.force * attacker.used_intent.damfactor, 1), "A thrust with an edgeless warhammer should deal full damage.")

/// A pommel strike does not care about the edge.
/datum/unit_test/weapon_sharpness/blunt_intent_on_dull_blade

/datum/unit_test/weapon_sharpness/blunt_intent_on_dull_blade/Run()
	var/mob/living/carbon/human/attacker = make_fighter(/obj/item/weapon/sword)
	var/obj/item/sword = attacker.get_active_held_item()
	TEST_ASSERT(istype(sword, /obj/item/weapon/sword), "Test setup: the attacker could not hold the sword.")
	sword.toggle_altgrip(attacker, TRUE)
	TEST_ASSERT(use_intent(attacker, /datum/intent/sword/strike), "Test setup: the turned sword offers no pommel strike.")
	set_sharpness(sword, 0)
	TEST_ASSERT_EQUAL(get_complex_damage(sword, attacker), round(sword.force * attacker.used_intent.damfactor, 1), "A pommel strike with a dull sword should deal full damage.")

	set_strength(attacker, 14)
	var/dull_damage = get_complex_damage(sword, attacker)
	set_sharpness(sword, 100)
	TEST_ASSERT_EQUAL(dull_damage, get_complex_damage(sword, attacker), "A strong pommel strike should hit as hard with a dull sword as with a sharp one.")

/// Blades are made fully sharp.
/datum/unit_test/weapon_sharpness/new_blades_are_sharp

/datum/unit_test/weapon_sharpness/new_blades_are_sharp/Run()
	for(var/i in 1 to 10)
		var/obj/item/weapon/sword/fresh = allocate(/obj/item/weapon/sword, centre)
		TEST_ASSERT(fresh.max_blade_int > 0, "Test setup: the sword has no edge.")
		TEST_ASSERT_EQUAL(fresh.blade_int, fresh.max_blade_int, "A new sword should be fully sharp (sword [i]).")

/// A parry wears the parrying blade once, and only its own wielder's trait softens that.
/datum/unit_test/weapon_sharpness/parry_cost

/// A swordsman with a mind, cutting at chest height.
/datum/unit_test/weapon_sharpness/parry_cost/proc/make_attacker()
	var/mob/living/carbon/human/attacker = make_fighter(/obj/item/weapon/sword, get_step(centre, EAST))
	attacker.mind = allocate(/datum/mind, "weapon-sharpness-test")
	minded += attacker
	attacker.zone_selected = BODY_ZONE_CHEST
	return attacker

/// Sharpness one successful parry takes off the parrying sword, or null if no try worked.
/datum/unit_test/weapon_sharpness/parry_cost/proc/get_parry_cost(defender_trait, attacker_trait)
	var/mob/living/carbon/human/attacker = make_attacker()
	if(!use_intent(attacker, /datum/intent/sword/cut))
		return null
	var/mob/living/carbon/human/defender = make_fighter(/obj/item/weapon/sword)
	// Aiming elsewhere keeps the parry from turning into a weapon bind.
	defender.zone_selected = BODY_ZONE_HEAD
	if(defender_trait)
		ADD_TRAIT(defender, TRAIT_SHARPER_BLADES, TRAIT_SOURCE_UNIT_TESTS)
	if(attacker_trait)
		ADD_TRAIT(attacker, TRAIT_SHARPER_BLADES, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/guard = defender.get_active_held_item()
	for(var/attempt in 1 to 20)
		defender.last_parry = -INFINITY
		defender.stamina = 0
		defender.remove_parrying_penalty()
		var/before = guard.blade_int
		if(defender.attempt_parry(attacker.used_intent, attacker))
			return round(before - guard.blade_int, 0.01)
	return null

/datum/unit_test/weapon_sharpness/parry_cost/Run()
	var/full_cost = round(SHARPNESS_ONHIT_DECAY, 0.01)
	var/reduced_cost = round(SHARPNESS_ONHIT_DECAY * 0.7, 0.01)
	var/plain = get_parry_cost(FALSE, FALSE)
	TEST_ASSERT_NOTNULL(plain, "Test setup: an even swordsman never parried.")
	TEST_ASSERT_EQUAL(plain, full_cost, "One parry should wear the parrying blade once.")
	TEST_ASSERT_EQUAL(get_parry_cost(TRUE, FALSE), reduced_cost, "Sharper Blades on the defender should save the defender's blade.")
	TEST_ASSERT_EQUAL(get_parry_cost(FALSE, TRUE), full_cost, "Sharper Blades on the attacker should not save the defender's blade.")

/// A weapon bind wears the attacker's blade, softened by the attacker's own trait.
/datum/unit_test/weapon_sharpness/parry_cost/bind

/datum/unit_test/weapon_sharpness/parry_cost/bind/Run()
	var/mob/living/carbon/human/attacker = make_attacker()
	var/mob/living/carbon/human/defender = make_fighter(/obj/item/weapon/sword)
	attacker.zone_selected = BODY_ZONE_HEAD
	defender.zone_selected = BODY_ZONE_HEAD
	ADD_TRAIT(attacker, TRAIT_SHARPER_BLADES, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/blade = attacker.get_active_held_item()
	var/before = blade.blade_int
	TEST_ASSERT(defender.try_bind(defender.get_active_held_item(), attacker), "Test setup: matching aim should bind.")
	TEST_ASSERT_EQUAL(round(before - blade.blade_int, 0.01), round(SHARPNESS_ONHIT_DECAY * 0.7, 0.01), "Sharper Blades on the attacker should save the attacker's bound blade.")

/// One use of a stone sharpens a blade all the way, at a small cost per stroke.
/datum/unit_test/weapon_sharpness/stone

/// Someone with a stone in the active hand and a new sword in the other.
/datum/unit_test/weapon_sharpness/stone/proc/make_sharpener()
	var/mob/living/carbon/human/sharpener = make_fighter(/obj/item/natural/stone)
	sharpener.cmode = FALSE
	sharpener.put_in_inactive_hand(allocate(/obj/item/weapon/sword, centre))
	return sharpener

/datum/unit_test/weapon_sharpness/stone/Run()
	var/mob/living/carbon/human/sharpener = make_sharpener()
	var/obj/item/natural/stone/stone = sharpener.get_active_held_item()
	var/obj/item/weapon/sword/sword = sharpener.get_inactive_held_item()
	TEST_ASSERT(istype(stone) && istype(sword), "Test setup: the stone and the sword are not in hand.")
	var/old_max = sword.max_blade_int
	set_sharpness(sword, 85)

	// Two strokes of 10% close a gap of 15%.
	var/start = world.time
	stone.interact_with_atom(sword, sharpener, list())
	var/taken = world.time - start
	TEST_ASSERT_EQUAL(sword.blade_int, sword.max_blade_int, "One use of a stone should leave the blade fully sharp.")
	TEST_ASSERT_EQUAL(old_max - sword.max_blade_int, 1, "Two strokes should take 0.5 each off the blade's maximum.")
	TEST_ASSERT(taken > 0, "The second stroke should take time.")

	var/sharpened_max = sword.max_blade_int
	start = world.time
	stone.interact_with_atom(sword, sharpener, list())
	TEST_ASSERT_EQUAL(world.time - start, 0, "A stone should not be worked along a full edge.")
	TEST_ASSERT_EQUAL(sword.max_blade_int, sharpened_max, "A stone should not wear a blade that is already sharp.")
	TEST_ASSERT_EQUAL(sword.blade_int, sharpened_max, "A stone should not change a blade that is already sharp.")

/// Dropping the blade ends the sharpening after the stroke already made.
/datum/unit_test/weapon_sharpness/stone/interrupted

/datum/unit_test/weapon_sharpness/stone/interrupted/Run()
	var/mob/living/carbon/human/sharpener = make_sharpener()
	var/obj/item/natural/stone/stone = sharpener.get_active_held_item()
	var/obj/item/weapon/sword/sword = sharpener.get_inactive_held_item()
	TEST_ASSERT(istype(stone) && istype(sword), "Test setup: the stone and the sword are not in hand.")
	var/old_max = sword.max_blade_int
	set_sharpness(sword, 50)

	INVOKE_ASYNC(stone, TYPE_PROC_REF(/obj/item, interact_with_atom), sword, sharpener, list())
	TEST_ASSERT_EQUAL(old_max - sword.max_blade_int, 0.5, "The first stroke should come at once.")
	var/after_first = sword.blade_int
	TEST_ASSERT(after_first > old_max * 0.5, "The first stroke should sharpen the blade.")
	sharpener.dropItemToGround(sword, TRUE)
	sleep(1.5 SECONDS)
	TEST_ASSERT_EQUAL(sword.blade_int, after_first, "A dropped blade should not go on being sharpened.")
	TEST_ASSERT_EQUAL(old_max - sword.max_blade_int, 0.5, "A dropped blade should not go on wearing down.")

/// Rolls a parry or dodge to order and remembers the chance it was rolled on.
/mob/living/carbon/human/unit_test_parry_roll
	var/last_chance
	var/forced_result = DICE_FAILURE

/mob/living/carbon/human/unit_test_parry_roll/defense_diceroll(chance, mob/living/attacker)
	last_chance = chance
	return forced_result

/// The chance a parry is rolled on, and the roll itself.
/datum/unit_test/parry_rolls
	abstract_type = /datum/unit_test/parry_rolls
	/// Middle of the test room, where the defender stands.
	var/turf/centre
	/// Fighters given a mind, which has to come off before they are deleted.
	var/list/mob/living/minded = list()

/datum/unit_test/parry_rolls/New()
	. = ..()
	centre = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)

/datum/unit_test/parry_rolls/Destroy()
	for(var/mob/living/fighter as anything in minded)
		fighter.mind = null
	minded.Cut()
	centre = null
	return ..()

/// A parrying fighter of average attributes holding weapon_type, with that weapon's skill at skill_rank (0-6), or untrained if null.
/datum/unit_test/parry_rolls/proc/make_fighter(turf/where, weapon_type, skill_rank, with_mind = FALSE)
	var/mob/living/carbon/human/unit_test_parry_roll/fighter = allocate(/mob/living/carbon/human/unit_test_parry_roll, where)
	var/obj/item/weapon = allocate(weapon_type, where)
	fighter.put_in_active_hand(weapon)
	if(!isnull(skill_rank))
		fighter.set_skillrank(weapon.associated_skill, skill_rank)
	fighter.update_a_intents()
	fighter.cmode = TRUE
	fighter.d_intent = INTENT_PARRY
	// A new human stands in the feint stance, which helps the guard a little; the tests count from none.
	fighter.rmb_intent = null
	for(var/stat in list(STAT_STRENGTH, STAT_SPEED, STAT_PERCEPTION))
		set_stat(fighter, stat, 10)
	if(with_mind)
		fighter.mind = allocate(/datum/mind, "parry-rolls-test")
		minded += fighter
	return fighter

/datum/unit_test/parry_rolls/proc/make_attacker(weapon_type = /obj/item/weapon/sword, intent_type = /datum/intent/sword/cut, skill_rank = 3, with_mind = TRUE)
	var/mob/living/carbon/human/attacker = make_fighter(get_step(centre, EAST), weapon_type, skill_rank, with_mind)
	for(var/datum/intent/candidate as anything in attacker.possible_a_intents)
		if(candidate.type != intent_type)
			continue
		attacker.a_intent = candidate
		attacker.used_intent = candidate
		candidate.afterchange()
		break
	TEST_ASSERT_EQUAL(attacker.used_intent?.type, intent_type, "Test setup: [weapon_type] does not offer the attack.")
	return attacker

/datum/unit_test/parry_rolls/proc/set_stat(mob/living/target, stat, value)
	target.attributes.raw_attribute_list[stat] = value
	target.attributes.attribute_list[stat] = value

/// The chance a rested defender's next parry is rolled on, or null if it never came to a roll.
/datum/unit_test/parry_rolls/proc/get_chance(mob/living/carbon/human/unit_test_parry_roll/defender, mob/living/attacker)
	defender.last_chance = null
	defender.last_parry = -INFINITY
	defender.stamina = 0
	defender.attempt_parry(attacker.used_intent, attacker)
	return defender.last_chance

/// Skill decides a parry, within the limits for defenders with and without a mind.
/datum/unit_test/parry_rolls/skill

/datum/unit_test/parry_rolls/skill/Run()
	var/sword = /obj/item/weapon/sword
	var/mob/living/carbon/human/attacker = make_attacker()
	TEST_ASSERT_EQUAL(GET_MOB_SKILL_VALUE(attacker, /datum/attribute/skill/combat/swords), 35, "Test setup: wrong attacker skill.")
	var/mob/living/carbon/human/untrained = make_fighter(centre, sword, null, TRUE)
	TEST_ASSERT_EQUAL(GET_MOB_SKILL_VALUE(untrained, /datum/attribute/skill/combat/swords), 5, "Test setup: wrong untrained skill.")
	TEST_ASSERT_EQUAL(get_chance(untrained, attacker), 10, "Wrong chance for an untrained defender.")
	TEST_ASSERT_EQUAL(get_chance(make_fighter(centre, sword, 1, TRUE), attacker), 21, "Wrong chance for a novice.")
	var/mob/living/carbon/human/journeyman = make_fighter(centre, sword, 3, TRUE)
	TEST_ASSERT_EQUAL(get_chance(journeyman, attacker), 61, "Wrong chance for a journeyman.")
	TEST_ASSERT_EQUAL(get_chance(make_fighter(centre, sword, 5, TRUE), attacker), 95, "Wrong chance for a master.")

	var/mob/living/carbon/human/mindless_attacker = make_attacker(with_mind = FALSE)
	TEST_ASSERT_EQUAL(get_chance(journeyman, mindless_attacker), 95, "Wrong chance for a journeyman against a mindless attacker.")
	TEST_ASSERT_EQUAL(get_chance(make_fighter(centre, sword, 5), attacker), 80, "Wrong upper limit for a mindless defender.")
	var/mob/living/carbon/human/master_attacker = make_attacker(skill_rank = 5)
	TEST_ASSERT_EQUAL(get_chance(make_fighter(centre, sword, null), master_attacker), 0, "Wrong lower limit for a mindless defender.")

/// What is held matters: the guard of the item, and a knife's short reach.
/datum/unit_test/parry_rolls/weapons

/datum/unit_test/parry_rolls/weapons/Run()
	var/mob/living/carbon/human/attacker = make_attacker()
	var/mob/living/carbon/human/swordsman = make_fighter(centre, /obj/item/weapon/sword, 2)
	var/obj/item/guard = swordsman.get_active_held_item()
	guard.wdefense = GREAT_PARRY
	var/good_guard = get_chance(swordsman, attacker)
	guard.wdefense = BAD_PARRY
	TEST_ASSERT_EQUAL(good_guard - get_chance(swordsman, attacker), 16, "Four points of an item's guard should be worth 16%.")

	// Mindless attackers bring no skill of their own into it.
	var/mob/living/carbon/human/swordsman_attacker = make_attacker(with_mind = FALSE)
	var/mob/living/carbon/human/knife_attacker = make_attacker(/obj/item/weapon/knife, /datum/intent/dagger/cut, with_mind = FALSE)
	var/mob/living/carbon/human/knifeman = make_fighter(centre, /obj/item/weapon/knife, 2)
	TEST_ASSERT_EQUAL(get_chance(knifeman, knife_attacker), 64, "Wrong chance for a knife against a knife.")
	TEST_ASSERT_EQUAL(get_chance(knifeman, swordsman_attacker), 39, "A knife should parry a sword 25% worse than a knife.")

/// Posture, stance, magic and quick hands.
/datum/unit_test/parry_rolls/modifiers

/datum/unit_test/parry_rolls/modifiers/Run()
	var/mob/living/carbon/human/attacker = make_attacker()
	var/mob/living/carbon/human/defender = make_fighter(centre, /obj/item/weapon/sword, 3)
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 61, "Test setup: wrong plain chance.")

	defender.d_intent = INTENT_DODGE
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 51, "The parry stance should be worth 10%.")
	defender.d_intent = INTENT_PARRY

	var/datum/rmb_intent/old_stance = defender.rmb_intent
	defender.rmb_intent = new /datum/rmb_intent/riposte()
	var/defend_chance = get_chance(defender, attacker)
	QDEL_NULL(defender.rmb_intent)
	defender.rmb_intent = old_stance
	TEST_ASSERT_EQUAL(defend_chance, 66, "The defend stance should add half its bonus.")

	defender.set_body_position(LYING_DOWN)
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 41, "Lying down should cost 20%.")
	defender.set_body_position(STANDING_UP)

	attacker.attributes.add_diceroll_modifier(/datum/diceroll_modifier/guidance)
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 51, "A guided attacker should cost 10%.")
	attacker.attributes.remove_diceroll_modifier(/datum/diceroll_modifier/guidance)
	attacker.attributes.add_diceroll_modifier(/datum/diceroll_modifier/fervor)
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 56, "A fervent attacker should cost 5%.")
	attacker.attributes.remove_diceroll_modifier(/datum/diceroll_modifier/fervor)

	set_stat(attacker, STAT_SPEED, 13)
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 61, "Speed alone should not matter.")
	var/obj/item/blade = attacker.get_active_held_item()
	blade.wbalance = HARD_TO_DODGE
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 46, "A fast weapon should cost 5% per point of Speed.")

/// Each parry that works makes the next one harder, until the hands rest.
/datum/unit_test/parry_rolls/penalty

/datum/unit_test/parry_rolls/penalty/Run()
	var/mob/living/carbon/human/attacker = make_attacker(with_mind = FALSE)
	var/mob/living/carbon/human/unit_test_parry_roll/defender = make_fighter(centre, /obj/item/weapon/sword, 1)
	// Aiming elsewhere keeps the parry from turning into a weapon bind.
	attacker.zone_selected = BODY_ZONE_CHEST
	defender.zone_selected = BODY_ZONE_HEAD
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 56, "Test setup: wrong plain chance.")
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 56, "A failed parry should not tire the hands.")

	defender.forced_result = DICE_SUCCESS
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 56, "The first parry should not be penalized.")
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 51, "One parry should cost the next 5%.")
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 46, "Two parries should cost the next 10%.")
	TEST_ASSERT(abs(timeleft(defender.parrying_penalty_timer) - PARRYING_PENALTY_COOLDOWN_DURATION) <= 1, "The rest should be counted from the last parry.")

	defender.remove_parrying_penalty()
	defender.forced_result = DICE_FAILURE
	TEST_ASSERT_EQUAL(get_chance(defender, attacker), 56, "Rested hands should parry as well as before.")

/// The percentage roll behind parries and dodges.
/datum/unit_test/parry_rolls/roll

/// How often each result came up in a number of rolls at chance, by result as text.
/datum/unit_test/parry_rolls/roll/proc/tally(mob/living/defender, chance, rolls)
	var/list/results = list("[DICE_CRIT_SUCCESS]" = 0, "[DICE_SUCCESS]" = 0, "[DICE_FAILURE]" = 0, "[DICE_CRIT_FAILURE]" = 0)
	for(var/i in 1 to rolls)
		results["[defender.defense_diceroll(chance, null)]"]++
	return results

/datum/unit_test/parry_rolls/roll/Run()
	var/rolls = 4000
	var/mob/living/carbon/human/defender = allocate(/mob/living/carbon/human, centre)
	TEST_ASSERT_EQUAL(defender.attributes.get_diceroll_modifier(), 0, "Test setup: the defender's rolls are already modified.")

	var/list/certain = tally(defender, 100, rolls)
	TEST_ASSERT_EQUAL(certain["[DICE_FAILURE]"] + certain["[DICE_CRIT_FAILURE]"], 0, "A chance of 100 should never fail.")
	var/perfect = certain["[DICE_CRIT_SUCCESS]"] / rolls
	TEST_ASSERT(perfect > 0.03 && perfect < 0.07, "About 5% of successes should be perfect, not [perfect * 100]%.")

	var/list/hopeless = tally(defender, 0, rolls)
	TEST_ASSERT_EQUAL(hopeless["[DICE_SUCCESS]"] + hopeless["[DICE_CRIT_SUCCESS]"], 0, "A chance of 0 should never succeed.")
	var/fumbled = hopeless["[DICE_CRIT_FAILURE]"] / rolls
	TEST_ASSERT(fumbled > 0.03 && fumbled < 0.07, "About 5% of failures should be fumbles, not [fumbled * 100]%.")

	var/list/even = tally(defender, 50, rolls)
	var/passed = (even["[DICE_SUCCESS]"] + even["[DICE_CRIT_SUCCESS]"]) / rolls
	TEST_ASSERT(passed > 0.45 && passed < 0.55, "A chance of 50 passed [passed * 100]% of rolls.")

/// Armor against slashes and stabs: what is stopped, what goes through, and what the piece loses.
/datum/unit_test/armor_penetration
	abstract_type = /datum/unit_test/armor_penetration
	/// Where the defender stands.
	var/turf/centre
	/// Next to the defender.
	var/turf/beside
	/// Two tiles from the defender.
	var/turf/far
	/// Mobs with a mind, which has to come off before they are deleted.
	var/list/mob/living/minded = list()
	/// Chest damage of the last strike().
	var/last_wound = 0
	/// Integrity the armor lost to the last strike().
	var/last_wear = 0

/datum/unit_test/armor_penetration/New()
	. = ..()
	centre = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	beside = get_step(centre, EAST)
	far = locate(centre.x - 2, centre.y, centre.z)

/datum/unit_test/armor_penetration/Destroy()
	for(var/mob/living/fighter as anything in minded)
		fighter.mind = null
	minded.Cut()
	centre = null
	beside = null
	far = null
	return ..()

/datum/unit_test/armor_penetration/proc/set_stat(mob/living/fighter, stat, value)
	fighter.attributes.raw_attribute_list[stat] = value
	fighter.attributes.attribute_list[stat] = value

/// Someone of average stats holding a sharp weapon_type, aiming at the chest. Null if the weapon lacks the intent.
/datum/unit_test/armor_penetration/proc/make_attacker(weapon_type, intent_type, turf/where = beside)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, where)
	var/obj/item/weapon = allocate(weapon_type, where)
	attacker.put_in_active_hand(weapon)
	if(weapon.associated_skill)
		attacker.set_skillrank(weapon.associated_skill, 3)
	attacker.update_a_intents()
	attacker.cmode = TRUE
	attacker.zone_selected = BODY_ZONE_CHEST
	set_stat(attacker, STAT_STRENGTH, 10)
	set_stat(attacker, STAT_SPEED, 10)
	// Better than average Fortune can add to a wound.
	set_stat(attacker, STAT_FORTUNE, 10)
	set_sharpness(weapon, 100)
	for(var/datum/intent/candidate as anything in attacker.possible_a_intents)
		if(candidate.type != intent_type)
			continue
		attacker.a_intent = candidate
		attacker.used_intent = candidate
		candidate.afterchange()
		return attacker
	return null

/datum/unit_test/armor_penetration/proc/set_sharpness(obj/item/blade, percent)
	if(blade.max_blade_int)
		blade.blade_int = blade.max_blade_int * percent / 100

/// Someone standing in the middle of the room in new armor_type. Null if it cannot be worn.
/datum/unit_test/armor_penetration/proc/make_defender(armor_type)
	var/mob/living/carbon/human/defender = allocate(/mob/living/carbon/human, centre)
	var/obj/item/clothing/armor = allocate(armor_type, centre)
	defender.equip_to_slot_or_del(armor, ITEM_SLOT_ARMOR)
	return defender.wear_armor == armor ? defender : null

/// One blow that lands. Fills last_wound and last_wear.
/datum/unit_test/armor_penetration/proc/strike(mob/living/carbon/human/attacker, mob/living/carbon/human/defender)
	var/obj/item/bodypart/chest = defender.get_bodypart(BODY_ZONE_CHEST)
	var/wound_before = chest.brute_dam
	var/integrity_before = defender.wear_armor.get_integrity()
	defender.attacked_by(attacker.get_active_held_item(), attacker)
	last_wound = chest.brute_dam - wound_before
	last_wear = round(integrity_before - defender.wear_armor.get_integrity(), 0.1)

/// Ratings and the tiers they stand for.
/datum/unit_test/armor_penetration/tiers

/datum/unit_test/armor_penetration/tiers/Run()
	var/list/ratings = list(0, 5, 9, 10, 24, 25, 49, 50, 74, 75)
	var/list/tiers = list(0, 0, 0, 1, 1, 2, 2, 3, 3, 4)
	for(var/i in 1 to length(ratings))
		TEST_ASSERT_EQUAL(normalize_armor_rating(SLASH, ratings[i]), tiers[i], "Wrong tier for a slash rating of [ratings[i]].")
		TEST_ASSERT_EQUAL(normalize_armor_rating(STAB, ratings[i]), tiers[i], "Wrong tier for a stab rating of [ratings[i]].")
	for(var/flag in list(SLASH, STAB, PIERCE, BLUNT, FIRE, ACID))
		TEST_ASSERT_EQUAL(normalize_armor_rating(flag, 9), 0, "A [flag] rating of 9 should give no tier.")
		TEST_ASSERT_EQUAL(get_armor_blocked_damage(flag, 5, 0, 20, 1), 0, "A [flag] rating of 5 should not block anything.")
	TEST_ASSERT_EQUAL(normalize_armor_rating(BLUNT, 65), 4, "The blunt rating of 65 should keep its own tier.")
	TEST_ASSERT_EQUAL(normalize_armor_rating(BLUNT, 75), 5, "A blunt rating of 75 should be the top tier.")

	var/list/penetrations = list(9, 10, 24, 25, 34, 35, 49, 50)
	var/list/penetration_tiers = list(0, 1, 1, 2, 2, 3, 3, 4)
	for(var/i in 1 to length(penetrations))
		TEST_ASSERT_EQUAL(normalize_penetration(penetrations[i]), penetration_tiers[i], "Wrong tier for a penetration of [penetrations[i]].")

/// Cloth with a rating of 5 does not stop a sword.
/datum/unit_test/armor_penetration/thin_cloth

/datum/unit_test/armor_penetration/thin_cloth/Run()
	var/mob/living/carbon/human/attacker = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/cut)
	TEST_ASSERT_NOTNULL(attacker, "Test setup: the sword offers no cut.")
	var/mob/living/carbon/human/defender = make_defender(/obj/item/clothing/armor/leather)
	TEST_ASSERT_NOTNULL(defender, "Test setup: the armor is not worn.")
	defender.wear_armor.set_armor(/datum/armor/boots/anklet/cloth)
	TEST_ASSERT_EQUAL(defender.wear_armor.get_armor_rating(SLASH), 5, "Test setup: the piece should have a slash rating of 5.")
	strike(attacker, defender)
	TEST_ASSERT(last_wound >= 15, "A sword cut through a rating of 5 should land in full, but wounded for [last_wound].")

/// Tiers, passthrough points and the share of the damage that reaches the body.
/datum/unit_test/armor_penetration/shares

/// Compares one attack with the expected passthrough points (null when the armor stops it) and share of damage passed.
/datum/unit_test/armor_penetration/shares/proc/check(label, weapon_type, intent_type, armor_type, penetration, points, share, strength = 10, sharpness = 100)
	var/mob/living/carbon/human/attacker = make_attacker(weapon_type, intent_type)
	TEST_ASSERT_NOTNULL(attacker, "Test setup: no such intent for the [label].")
	var/mob/living/carbon/human/defender = make_defender(armor_type)
	TEST_ASSERT_NOTNULL(defender, "Test setup: the armor is not worn for the [label].")
	var/obj/item/weapon = attacker.get_active_held_item()
	set_stat(attacker, STAT_STRENGTH, strength)
	set_sharpness(weapon, sharpness)
	var/datum/intent/intent = attacker.used_intent
	var/flag = intent.item_damage_type
	var/rating = defender.wear_armor.get_armor_rating(flag)

	var/found_points = get_pen_info(attacker, weapon, intent, penetration, rating)
	if(!isnull(points))
		TEST_ASSERT_EQUAL(found_points, points, "Wrong passthrough points for the [label].")
	var/passed = max(0, 20 - get_armor_blocked_damage(flag, rating, penetration, 20, found_points)) / 20
	TEST_ASSERT_EQUAL(round(passed, 0.01), round(share, 0.01), "Wrong share of damage passed for the [label].")
	var/checked = defender.run_armor_check(BODY_ZONE_CHEST, flag, "", "", penetration, damage = 20, used_weapon = weapon, attacker = attacker, used_intent = intent)
	passed = max(0, 20 - checked) / 20
	TEST_ASSERT_EQUAL(round(passed, 0.01), round(share, 0.01), "The armor check of a dressed defender disagrees for the [label].")

/datum/unit_test/armor_penetration/shares/Run()
	var/mob/living/carbon/human/swordsman = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/cut)
	TEST_ASSERT_NOTNULL(swordsman, "Test setup: the sword offers no cut.")
	var/obj/item/sword = swordsman.get_active_held_item()
	TEST_ASSERT_EQUAL(sword.armor_penetration + swordsman.used_intent.penfactor, 5, "Wrong penetration of a sword cut.")
	swordsman = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/thrust)
	TEST_ASSERT_NOTNULL(swordsman, "Test setup: the sword offers no thrust.")
	sword = swordsman.get_active_held_item()
	TEST_ASSERT_EQUAL(sword.armor_penetration + swordsman.used_intent.penfactor, 30, "Wrong penetration of a sword thrust.")
	var/mob/living/carbon/human/spearman = make_attacker(/obj/item/weapon/polearm/spear, /datum/intent/polearm/thrust/spear)
	TEST_ASSERT_NOTNULL(spearman, "Test setup: the spear offers no thrust.")
	var/obj/item/spear = spearman.get_active_held_item()
	TEST_ASSERT_EQUAL(spear.armor_penetration + spearman.used_intent.penfactor, 40, "Wrong penetration of a spear thrust.")
	var/datum/intent/sword/chop/chop = /datum/intent/sword/chop
	TEST_ASSERT_EQUAL(initial(chop.penfactor), 10, "A sword chop should penetrate lightly.")

	check("sword cut on leather", /obj/item/weapon/sword, /datum/intent/sword/cut, /obj/item/clothing/armor/leather, 5, null, 0)
	check("sword thrust on a gambeson", /obj/item/weapon/sword, /datum/intent/sword/thrust, /obj/item/clothing/armor/gambeson, 30, 3, 0.55)
	check("sword thrust on mail", /obj/item/weapon/sword, /datum/intent/sword/thrust, /obj/item/clothing/armor/chainmail, 30, null, 0)
	check("spear thrust on mail", /obj/item/weapon/polearm/spear, /datum/intent/polearm/thrust/spear, /obj/item/clothing/armor/chainmail, 40, 2, 0.5)
	check("close spear thrust on mail", /obj/item/weapon/polearm/spear, /datum/intent/polearm/thrust/spear, /obj/item/clothing/armor/chainmail, 20, null, 0)
	check("close spear thrust on a gambeson", /obj/item/weapon/polearm/spear, /datum/intent/polearm/thrust/spear, /obj/item/clothing/armor/gambeson, 20, 2, 0.5)
	check("strong sword thrust on a gambeson", /obj/item/weapon/sword, /datum/intent/sword/thrust, /obj/item/clothing/armor/gambeson, 30, 7, 0.75, strength = 14)
	check("dulled sword thrust on a gambeson", /obj/item/weapon/sword, /datum/intent/sword/thrust, /obj/item/clothing/armor/gambeson, 30, 2, 0.5, sharpness = 40)
	check("blunted sword thrust on a gambeson", /obj/item/weapon/sword, /datum/intent/sword/thrust, /obj/item/clothing/armor/gambeson, 30, null, 0, sharpness = 15)

	// Blunt blows and projectiles keep their own rules.
	TEST_ASSERT_EQUAL(get_armor_blocked_damage(BLUNT, 10, 50, 20, 8), 20, "Armor should absorb a blunt blow whole.")
	TEST_ASSERT_EQUAL(round(get_armor_blocked_damage(PIERCE, 50, 35, 20), 0.01), 16, "Armor should stop 80% of a projectile of its own tier.")
	TEST_ASSERT_EQUAL(round(get_armor_blocked_damage(PIERCE, 50, 50, 20), 0.01), 4, "Armor should stop 20% of a projectile above its tier.")

/// What the edge, the balance and the wielder's stats add to a thrust one tier above the armor, worth 2 points itself.
/datum/unit_test/armor_penetration/points

/datum/unit_test/armor_penetration/points/Run()
	var/mob/living/carbon/human/attacker = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/thrust)
	TEST_ASSERT_NOTNULL(attacker, "Test setup: the sword offers no thrust.")
	var/obj/item/sword = attacker.get_active_held_item()
	// Strength, Speed, balance, sharpness, expected points.
	var/list/cases = list(
		list(10, 10, 0, 100, 3),
		list(10, 10, 0, 80, 2),
		list(8, 8, 0, 100, 3),
		list(14, 10, 0, 46, 6),
		list(14, 10, 0, 45, 2),
		list(14, 10, 0, 20, 2),
		list(18, 10, 0, 100, 7),
		list(10, 14, 0, 100, 3),
		list(10, 13, 1, 100, 6),
		list(12, 11, 1, 100, 5),
		list(10, 18, 1, 100, 7),
		list(10, 14, -1, 100, 5),
		list(12, 10, -1, 100, 7),
		list(18, 10, -1, 100, 8),
	)
	for(var/list/case as anything in cases)
		set_stat(attacker, STAT_STRENGTH, case[1])
		set_stat(attacker, STAT_SPEED, case[2])
		sword.wbalance = case[3]
		set_sharpness(sword, case[4])
		TEST_ASSERT_EQUAL(get_pen_info(attacker, sword, attacker.used_intent, 30, 10), case[5], "Wrong passthrough points at Strength [case[1]], Speed [case[2]], balance [case[3]] and [case[4]]% sharpness.")

/// Which blows reach the body, and what they cost the armor.
/datum/unit_test/armor_penetration/blows

/datum/unit_test/armor_penetration/blows/Run()
	for(var/armor_type in list(/obj/item/clothing/armor/leather, /obj/item/clothing/armor/chainmail))
		var/mob/living/carbon/human/cutter = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/cut)
		TEST_ASSERT_NOTNULL(cutter, "Test setup: the sword offers no cut.")
		var/mob/living/carbon/human/target = make_defender(armor_type)
		TEST_ASSERT_NOTNULL(target, "Test setup: [armor_type] is not worn.")
		strike(cutter, target)
		TEST_ASSERT_EQUAL(last_wound, 0, "A sword cut should be stopped by [armor_type].")
		TEST_ASSERT_EQUAL(last_wear, 20, "A stopped sword cut should wear [armor_type] by its full damage.")

	var/mob/living/carbon/human/thruster = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/thrust)
	TEST_ASSERT_NOTNULL(thruster, "Test setup: the sword offers no thrust.")
	var/mob/living/carbon/human/padded = make_defender(/obj/item/clothing/armor/gambeson)
	TEST_ASSERT_NOTNULL(padded, "Test setup: the gambeson is not worn.")
	strike(thruster, padded)
	TEST_ASSERT(last_wound >= 5, "A sword thrust should wound through a gambeson, but wounded for [last_wound].")
	// 3 points spare the piece 15% of the damage.
	TEST_ASSERT_EQUAL(last_wear, 17, "A penetrating thrust should wear a gambeson less than its full damage.")

	thruster = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/thrust)
	padded = make_defender(/obj/item/clothing/armor/gambeson)
	TEST_ASSERT(thruster && padded, "Test setup: the second pair is not ready.")
	var/obj/item/sword = thruster.get_active_held_item()
	set_sharpness(sword, 15)
	var/dull_damage = get_complex_damage(sword, thruster)
	strike(thruster, padded)
	TEST_ASSERT_EQUAL(last_wound, 0, "A thrust with a blunted sword should not get through a gambeson.")
	TEST_ASSERT_EQUAL(last_wear, dull_damage, "A thrust with a blunted sword should wear the gambeson like any stopped blow.")

/// An opening adds to the wear of one stopped blow per application.
/datum/unit_test/armor_penetration/openings

/// Checks one state on fresh mail: full bonus, none while the state goes on, and again after a new application.
/datum/unit_test/armor_penetration/openings/proc/check(state_type, multiplier)
	var/mob/living/carbon/human/attacker = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/cut)
	TEST_ASSERT_NOTNULL(attacker, "Test setup: the sword offers no cut.")
	var/mob/living/carbon/human/defender = make_defender(/obj/item/clothing/armor/chainmail)
	TEST_ASSERT_NOTNULL(defender, "Test setup: the mail is not worn.")
	for(var/application in 1 to 2)
		defender.apply_status_effect(state_type)
		TEST_ASSERT(defender.has_status_effect(state_type), "Test setup: [state_type] was not applied.")
		strike(attacker, defender)
		TEST_ASSERT_EQUAL(last_wear, round(20 * multiplier, 0.1), "The first stopped cut after application [application] of [state_type] should wear the mail more.")
		TEST_ASSERT(defender.has_status_effect(state_type), "The first cut should not end [state_type].")
		strike(attacker, defender)
		TEST_ASSERT_EQUAL(last_wear, 20, "The second stopped cut after application [application] of [state_type] should wear the mail normally.")

/datum/unit_test/armor_penetration/openings/Run()
	check(/datum/status_effect/debuff/exposed, EXPOSED_ARMOR_WEAR_MULT)
	check(/datum/status_effect/debuff/vulnerable, VULNERABLE_ARMOR_WEAR_MULT)

	// A blow the armor absorbs counts as well.
	var/mob/living/carbon/human/clubber = make_attacker(/obj/item/weapon/mace, /datum/intent/mace/strike)
	TEST_ASSERT_NOTNULL(clubber, "Test setup: the mace offers no strike.")
	var/mob/living/carbon/human/defender = make_defender(/obj/item/clothing/armor/chainmail)
	TEST_ASSERT_NOTNULL(defender, "Test setup: the mail is not worn.")
	defender.apply_status_effect(/datum/status_effect/debuff/exposed)
	strike(clubber, defender)
	var/open_wear = last_wear
	strike(clubber, defender)
	TEST_ASSERT(last_wear > 0, "Test setup: the mace did not wear the mail.")
	TEST_ASSERT(abs(open_wear - last_wear * EXPOSED_ARMOR_WEAR_MULT) < 0.5, "An absorbed blow on an Exposed wearer wore the mail by [open_wear], a plain one by [last_wear].")

	// A blow that goes through does not use the opening up.
	var/mob/living/carbon/human/thruster = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/thrust)
	var/mob/living/carbon/human/cutter = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/cut)
	defender = make_defender(/obj/item/clothing/armor/gambeson)
	TEST_ASSERT(thruster && cutter && defender, "Test setup: the gambeson fighters are not ready.")
	defender.apply_status_effect(/datum/status_effect/debuff/exposed)
	strike(thruster, defender)
	TEST_ASSERT_EQUAL(last_wear, 17, "A penetrating thrust should not wear the armor of an Exposed wearer more.")
	strike(cutter, defender)
	TEST_ASSERT_EQUAL(last_wear, round(20 * EXPOSED_ARMOR_WEAR_MULT, 0.1), "The first stopped blow should still get the opening after a penetrating one.")

/// Beasts have no armor to wear down, so an opening adds to the wound.
/datum/unit_test/armor_penetration/beast_openings

/datum/unit_test/armor_penetration/beast_openings/proc/check(state_type, multiplier)
	var/mob/living/carbon/human/attacker = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/cut)
	TEST_ASSERT_NOTNULL(attacker, "Test setup: the sword offers no cut.")
	var/obj/item/sword = attacker.get_active_held_item()
	var/mob/living/simple_animal/hostile/retaliate/wolf/wolf = allocate(/mob/living/simple_animal/hostile/retaliate/wolf, centre)
	wolf.maxHealth = 1000
	wolf.health = 1000
	var/before = wolf.getBruteLoss()
	wolf.attacked_by(sword, attacker)
	var/plain_wound = wolf.getBruteLoss() - before
	TEST_ASSERT(plain_wound > 0, "Test setup: the cut did not wound the wolf.")
	for(var/application in 1 to 2)
		wolf.apply_status_effect(state_type)
		before = wolf.getBruteLoss()
		wolf.attacked_by(sword, attacker)
		TEST_ASSERT_EQUAL(round(wolf.getBruteLoss() - before, 0.1), round(plain_wound * multiplier, 0.1), "The first cut after application [application] of [state_type] should wound a wolf more.")
		TEST_ASSERT(wolf.has_status_effect(state_type), "The first cut should not end [state_type] on a wolf.")
		before = wolf.getBruteLoss()
		wolf.attacked_by(sword, attacker)
		TEST_ASSERT_EQUAL(round(wolf.getBruteLoss() - before, 0.1), round(plain_wound, 0.1), "The second cut after application [application] of [state_type] should wound a wolf normally.")

/datum/unit_test/armor_penetration/beast_openings/Run()
	check(/datum/status_effect/debuff/exposed, EXPOSED_ARMOR_WEAR_MULT)
	check(/datum/status_effect/debuff/vulnerable, VULNERABLE_ARMOR_WEAR_MULT)

/// A long weapon needs room, or a target on the ground.
/datum/unit_test/armor_penetration/reach

/datum/unit_test/armor_penetration/reach/Run()
	TEST_ASSERT_EQUAL(get_dist(far, centre), 2, "Test setup: the far spot should be two tiles away.")
	var/thrust = /datum/intent/polearm/thrust/spear
	var/mob/living/carbon/human/spearman = make_attacker(/obj/item/weapon/polearm/spear, thrust, far)
	var/mob/living/carbon/human/defender = make_defender(/obj/item/clothing/armor/chainmail)
	TEST_ASSERT(spearman && defender, "Test setup: the distant pair is not ready.")
	TEST_ASSERT_EQUAL(spearman.used_intent.reach, 2, "Test setup: the spear thrust should reach two tiles.")
	strike(spearman, defender)
	TEST_ASSERT(last_wound >= 5, "A spear thrust from two tiles should wound through mail, but wounded for [last_wound].")
	TEST_ASSERT_EQUAL(last_wear, round(16.2, 0.1), "Wrong wear of mail pierced from two tiles.")

	spearman = make_attacker(/obj/item/weapon/polearm/spear, thrust)
	defender = make_defender(/obj/item/clothing/armor/chainmail)
	TEST_ASSERT(spearman && defender, "Test setup: the close pair is not ready.")
	strike(spearman, defender)
	TEST_ASSERT(last_wound < 5, "A spear thrust from an adjacent tile should be stopped by mail, but wounded for [last_wound].")
	TEST_ASSERT_EQUAL(last_wear, 18, "A stopped spear thrust should wear the mail by its full damage.")

	spearman = make_attacker(/obj/item/weapon/polearm/spear, thrust)
	defender = make_defender(/obj/item/clothing/armor/chainmail)
	TEST_ASSERT(spearman && defender, "Test setup: the pair with a lying target is not ready.")
	defender.set_body_position(LYING_DOWN)
	strike(spearman, defender)
	TEST_ASSERT(last_wound >= 5, "A spear thrust down at a lying target should wound through mail, but wounded for [last_wound].")
	TEST_ASSERT_EQUAL(last_wear, round(16.2, 0.1), "Wrong wear of mail pierced on a lying target.")

	// Half the penetration still matches a gambeson, with 2 points instead of 5.
	spearman = make_attacker(/obj/item/weapon/polearm/spear, thrust)
	defender = make_defender(/obj/item/clothing/armor/gambeson)
	TEST_ASSERT(spearman && defender, "Test setup: the close pair with a gambeson is not ready.")
	strike(spearman, defender)
	TEST_ASSERT(last_wound >= 5, "A spear thrust from an adjacent tile should wound through a gambeson, but wounded for [last_wound].")
	TEST_ASSERT_EQUAL(last_wear, round(16.2, 0.1), "Wrong wear of a gambeson pierced by a spear from an adjacent tile.")

	// A sword is made for this distance: 3 points, not the 2 of a halved thrust.
	var/mob/living/carbon/human/swordsman = make_attacker(/obj/item/weapon/sword, /datum/intent/sword/thrust)
	defender = make_defender(/obj/item/clothing/armor/gambeson)
	TEST_ASSERT(swordsman && defender, "Test setup: the swordsman's pair is not ready.")
	TEST_ASSERT_EQUAL(swordsman.used_intent.reach, 1, "Test setup: the sword thrust should reach one tile.")
	strike(swordsman, defender)
	TEST_ASSERT_EQUAL(last_wear, 17, "A sword thrust from an adjacent tile should keep its penetration.")

/// Ordinary humanoid NPCs start with worn body armor, the toughest ones and everyone else with whole armor.
/datum/unit_test/armor_penetration/npc_armor

/datum/unit_test/armor_penetration/npc_armor/proc/check(npc_type, condition, with_mind = FALSE)
	var/mob/living/carbon/human/npc = allocate(npc_type, centre)
	// The more skilled ones make a mind of their own.
	minded += npc
	if(with_mind)
		npc.mind = allocate(/datum/mind, "armor-penetration-test")
	npc.after_creation()
	var/obj/item/clothing/armor = npc.wear_armor
	TEST_ASSERT_NOTNULL(armor, "Test setup: [npc_type] wears no body armor.")
	TEST_ASSERT_EQUAL(armor.get_integrity(), round(armor.max_integrity * condition, 1), "Wrong condition of the armor of [npc_type][with_mind ? " with a mind" : ""].")
	TEST_ASSERT(!armor.obj_broken, "The armor of [npc_type] should not start broken.")

/datum/unit_test/armor_penetration/npc_armor/Run()
	check(/mob/living/carbon/human/species/skeleton/npc/warrior, 0.6)
	// Dressed twice; the armor should be worn down once.
	check(/mob/living/carbon/human/species/skeleton/npc/warrior/skilled, 0.6)
	check(/mob/living/carbon/human/species/orc/npc/marauder, 0.6)
	check(/mob/living/carbon/human/species/human/northern/searaider, 0.6)
	check(/mob/living/carbon/human/species/skeleton/npc/warrior, 1, with_mind = TRUE)

	check(/mob/living/carbon/human/species/orc/warlord, 1)
	check(/mob/living/carbon/human/species/orc/npc/warlord, 1)
	check(/mob/living/carbon/human/species/skeleton/npc/hard, 1)
	check(/mob/living/carbon/human/species/human/northern/deranged_knight, 1)
	check(/mob/living/carbon/human/species/human/northern/mad_touched_treasure_hunter, 1)
	check(/mob/living/carbon/human/species/human/northern/base/skilled/heavy_gear, 1)

	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human, centre)
	person.equipOutfit(new /datum/outfit/species/skeleton/npc/warrior)
	TEST_ASSERT_NOTNULL(person.wear_armor, "Test setup: the outfit has no body armor.")
	TEST_ASSERT_EQUAL(person.wear_armor.get_integrity(), person.wear_armor.max_integrity, "The armor of someone who is not an NPC should be whole.")

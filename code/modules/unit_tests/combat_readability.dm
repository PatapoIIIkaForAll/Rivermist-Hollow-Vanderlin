/// Counts the balloons about a broken piece shown over this wearer.
/mob/living/carbon/human/unit_test_break_cue
	var/break_cues = 0

/mob/living/carbon/human/unit_test_break_cue/balloon_alert_to_viewers(message, self_message, vision_distance = DEFAULT_MESSAGE_RANGE, list/ignored_mobs, balloon_flag, x_offset = 0, y_offset = 0)
	if(findtext(message, "break"))
		break_cues++
	return ..()

/// What a fighter can aim at, and what the fight shows: dull edges, broken armor, long windups.
/datum/unit_test/combat_readability
	abstract_type = /datum/unit_test/combat_readability
	/// Middle of the test room.
	var/turf/centre
	/// Fighters given a mind, which has to come off before they are deleted.
	var/list/mob/living/minded = list()

/datum/unit_test/combat_readability/New()
	. = ..()
	centre = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)

/datum/unit_test/combat_readability/Destroy()
	for(var/mob/living/fighter as anything in minded)
		fighter.mind = null
	minded.Cut()
	centre = null
	return ..()

/// Aiming at a body zone, by zone, Perception and stance.
/datum/unit_test/combat_readability/accuracy
	var/mob/living/carbon/human/attacker
	var/mob/living/carbon/human/target

/datum/unit_test/combat_readability/accuracy/Destroy()
	attacker = null
	target = null
	return ..()

/datum/unit_test/combat_readability/accuracy/proc/check(label, zone, perception, stance_type, expected)
	attacker.attributes.raw_attribute_list[STAT_PERCEPTION] = perception
	attacker.attributes.attribute_list[STAT_PERCEPTION] = perception
	// A new human stands in the feint stance; the plain cases count from none.
	var/datum/rmb_intent/old_stance = attacker.rmb_intent
	attacker.rmb_intent = stance_type ? new stance_type() : null
	var/chance = calculate_hit_chance(zone, attacker, target, /datum/attribute/skill/combat/swords, attacker.used_intent, attacker.get_active_held_item())
	QDEL_NULL(attacker.rmb_intent)
	attacker.rmb_intent = old_stance
	TEST_ASSERT_EQUAL(round(chance, 0.01), expected, "Wrong chance for the [label].")

/datum/unit_test/combat_readability/accuracy/Run()
	attacker = allocate(/mob/living/carbon/human, get_step(centre, EAST))
	var/obj/item/weapon/sword/sword = allocate(/obj/item/weapon/sword, centre)
	attacker.put_in_active_hand(sword)
	attacker.set_skillrank(/datum/attribute/skill/combat/swords, 3)
	attacker.mind = allocate(/datum/mind, "combat-readability-test")
	minded += attacker
	attacker.update_a_intents()
	for(var/datum/intent/candidate as anything in attacker.possible_a_intents)
		if(candidate.type == /datum/intent/sword/cut)
			attacker.used_intent = candidate
			break
	TEST_ASSERT_EQUAL(attacker.used_intent?.type, /datum/intent/sword/cut, "Test setup: the sword offers no cut.")
	TEST_ASSERT_EQUAL(GET_MOB_SKILL_VALUE(attacker, /datum/attribute/skill/combat/swords), 35, "Test setup: wrong attacker skill.")

	target = allocate(/mob/living/carbon/human, centre)
	target.setDir(get_dir(target, attacker))

	check("head", BODY_ZONE_HEAD, 10, null, 50)
	check("neck", BODY_ZONE_PRECISE_NECK, 10, null, 40)
	check("head at Perception 13", BODY_ZONE_HEAD, 13, null, 74)
	check("head at Perception 15", BODY_ZONE_HEAD, 15, null, 90)
	check("neck at Perception 20", BODY_ZONE_PRECISE_NECK, 20, null, 80)
	check("head at Perception 16 in the aimed stance", BODY_ZONE_HEAD, 16, /datum/rmb_intent/aimed, 95)
	check("head in the swift stance", BODY_ZONE_HEAD, 10, /datum/rmb_intent/swift, 30)
	check("head at Perception 8", BODY_ZONE_HEAD, 8, null, 34)
	check("neck at Perception 3", BODY_ZONE_PRECISE_NECK, 3, null, 5)

/// The properties of a blade say in words how dull it is.
/datum/unit_test/combat_readability/sharpness_notes

/datum/unit_test/combat_readability/sharpness_notes/Run()
	var/obj/item/weapon/sword/sword = allocate(/obj/item/weapon/sword, centre)
	var/list/notes = list("losing its bite", "blunted", "ruined")
	// The note expected at each percentage, by its place in the list above; 0 for none.
	var/list/expected = list("100" = 0, "80" = 0, "79" = 1, "46" = 1, "45" = 2, "20" = 2, "19" = 3, "0" = 3)
	for(var/percent in expected)
		sword.blade_int = sword.max_blade_int * text2num(percent) / 100
		var/list/entries = sword.get_inspect_entries(list())
		var/text = entries.Join()
		TEST_ASSERT(findtext(text, "[percent]%"), "The sharpness of [percent]% should be shown as such.")
		for(var/i in 1 to length(notes))
			var/shown = !!findtext(text, notes[i])
			TEST_ASSERT_EQUAL(shown, i == expected[percent], "Wrong answer for the note '[notes[i]]' at [percent]%.")

/// A worn piece gives one cue each time it breaks; a piece that is not worn gives none.
/datum/unit_test/combat_readability/break_cue

/datum/unit_test/combat_readability/break_cue/Run()
	var/mob/living/carbon/human/unit_test_break_cue/wearer = allocate(/mob/living/carbon/human/unit_test_break_cue, centre)
	var/obj/item/clothing/armor/leather/armor = allocate(/obj/item/clothing/armor/leather, centre)
	wearer.equip_to_slot_or_del(armor, ITEM_SLOT_ARMOR)
	TEST_ASSERT_EQUAL(wearer.wear_armor, armor, "Test setup: the armor is not worn.")
	armor.take_damage(armor.max_integrity * 0.5, BRUTE, "", FALSE)
	TEST_ASSERT_EQUAL(wearer.break_cues, 0, "A damaged piece should not claim to be broken.")
	armor.take_damage(armor.max_integrity * 0.45, BRUTE, "", FALSE)
	TEST_ASSERT(armor.obj_broken, "Test setup: the armor did not break.")
	TEST_ASSERT_EQUAL(wearer.break_cues, 1, "A worn piece should give one cue when it breaks.")
	armor.take_damage(1, BRUTE, "", FALSE)
	TEST_ASSERT_EQUAL(wearer.break_cues, 1, "Hitting a broken piece should not repeat the cue.")

	armor.repair_damage(armor.max_integrity)
	TEST_ASSERT(!armor.obj_broken, "Test setup: the armor was not repaired.")
	armor.take_damage(armor.max_integrity * 0.95, BRUTE, "", FALSE)
	TEST_ASSERT_EQUAL(wearer.break_cues, 2, "A mended piece should give the cue again when it breaks again.")

	var/obj/item/clothing/armor/leather/held = allocate(/obj/item/clothing/armor/leather, centre)
	wearer.put_in_active_hand(held)
	TEST_ASSERT(wearer.is_holding(held), "Test setup: the second armor is not in hand.")
	held.take_damage(held.max_integrity * 0.95, BRUTE, "", FALSE)
	TEST_ASSERT(held.obj_broken, "Test setup: the held armor did not break.")
	TEST_ASSERT_EQUAL(wearer.break_cues, 2, "A held piece should not give the cue of a worn one.")

	var/obj/item/clothing/armor/leather/dropped = allocate(/obj/item/clothing/armor/leather, centre)
	dropped.take_damage(dropped.max_integrity * 0.95, BRUTE, "", FALSE)
	TEST_ASSERT(dropped.obj_broken, "Test setup: the armor on the floor did not break.")
	TEST_ASSERT_EQUAL(wearer.break_cues, 2, "A piece on the floor should not give a cue.")

/// Long windups outline the swinger, and the outline never stays behind.
/datum/unit_test/combat_readability/telegraph

/datum/unit_test/combat_readability/telegraph/Run()
	var/mob/living/carbon/human/swinger = allocate(/mob/living/carbon/human, centre)
	swinger.update_a_intents()
	var/datum/intent/swing = swinger.possible_a_intents[1]
	swing.swingdelay_type = SWINGDELAY_NORMAL
	var/plain = "swingdelay_telegraph"
	var/disrupt = "swingdelay_disrupt_telegraph"

	swing.swingdelay = 2
	INVOKE_ASYNC(swinger, TYPE_PROC_REF(/mob/living, do_swing_windup), swing)
	TEST_ASSERT(swinger.is_swinging(), "Test setup: the short swing did not start.")
	TEST_ASSERT_NULL(swinger.get_filter(plain), "A short windup should not outline the swinger.")
	sleep(1 SECONDS)
	TEST_ASSERT(!swinger.is_swinging(), "Test setup: the short swing did not end.")

	swing.swingdelay = 7
	INVOKE_ASYNC(swinger, TYPE_PROC_REF(/mob/living, do_swing_windup), swing)
	TEST_ASSERT_NOTNULL(swinger.get_filter(plain), "A long windup should outline the swinger.")
	sleep(2 SECONDS)
	TEST_ASSERT_NULL(swinger.get_filter(plain), "The outline should go with the swing.")

	// Every other way for the effect to end.
	var/long = 7 + SWING_WINDUP_GRACE
	swinger.apply_status_effect(/datum/status_effect/swingdelay, long)
	swinger.apply_status_effect(/datum/status_effect/swingdelay, long)
	TEST_ASSERT_NOTNULL(swinger.get_filter(plain), "A swing that replaces another should keep the outline.")
	swinger.remove_status_effect(/datum/status_effect/swingdelay)
	TEST_ASSERT_NULL(swinger.get_filter(plain), "Removing the effect should remove the outline.")

	swinger.apply_status_effect(/datum/status_effect/swingdelay, long)
	swinger.apply_status_effect(/datum/status_effect/swingdelay, 2 + SWING_WINDUP_GRACE)
	TEST_ASSERT_NULL(swinger.get_filter(plain), "A short swing that replaces a long one should take the outline off.")
	swinger.remove_status_effect(/datum/status_effect/swingdelay)

	var/datum/status_effect/swingdelay/disrupt/interruptible = swinger.apply_status_effect(/datum/status_effect/swingdelay/disrupt, long, FALSE)
	TEST_ASSERT_NOTNULL(swinger.get_filter(disrupt), "An interruptible windup should outline the swinger.")
	TEST_ASSERT(interruptible.telegraph_color != /datum/status_effect/swingdelay::telegraph_color, "An interruptible windup should have a colour of its own.")
	interruptible.attacked()
	TEST_ASSERT_NULL(swinger.get_filter(disrupt), "An interrupted windup should lose the outline at once.")
	swinger.remove_status_effect(/datum/status_effect/swingdelay/disrupt)

/// The animals that hit hardest wind up; the others do not.
/datum/unit_test/combat_readability/heavy_beasts

/datum/unit_test/combat_readability/heavy_beasts/Run()
	// These fight with attack code of their own.
	var/list/exempt = typesof(/mob/living/simple_animal/hostile/retaliate/blood)
	for(var/mob/living/simple_animal/beast_type as anything in subtypesof(/mob/living/simple_animal) - exempt)
		var/expected = initial(beast_type.melee_damage_upper) >= 40 ? BEAST_HEAVY_WINDUP : 0
		TEST_ASSERT_EQUAL(initial(beast_type.attack_windup), expected, "Wrong windup for [beast_type], which deals up to [initial(beast_type.melee_damage_upper)].")

	var/mob/living/simple_animal/hostile/retaliate/wolf/wolf = allocate(/mob/living/simple_animal/hostile/retaliate/wolf, centre)
	wolf.ai_controller?.set_ai_status(AI_STATUS_OFF)
	wolf.update_a_intents()
	for(var/datum/intent/bite as anything in wolf.possible_a_intents)
		TEST_ASSERT(wolf.get_swing_windup(bite) < SWING_TELEGRAPH_MIN, "A wolf should bite without a visible windup.")

	var/mob/living/simple_animal/hostile/retaliate/troll/troll = allocate(/mob/living/simple_animal/hostile/retaliate/troll, get_step(centre, EAST))
	troll.ai_controller?.set_ai_status(AI_STATUS_OFF)
	troll.update_a_intents()
	for(var/datum/intent/blow as anything in troll.possible_a_intents)
		TEST_ASSERT_EQUAL(troll.get_swing_windup(blow), BEAST_HEAVY_WINDUP, "A troll should wind up whatever its attack.")

	troll.a_intent = troll.possible_a_intents[1]
	troll.used_intent = troll.a_intent
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, centre)
	INVOKE_ASYNC(victim, TYPE_PROC_REF(/atom, attack_animal), troll)
	TEST_ASSERT(troll.swinging, "Test setup: the troll did not attack.")
	TEST_ASSERT_NOTNULL(troll.get_filter("swingdelay_telegraph"), "A troll winding up should be outlined.")
	victim.forceMove(run_loc_floor_bottom_left)
	sleep(2 SECONDS)
	TEST_ASSERT(!troll.swinging, "The troll should be done with its attack.")
	TEST_ASSERT_NULL(troll.get_filter("swingdelay_telegraph"), "The outline should go with the attack.")
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 0, "Someone who stepped out of reach should not be hit.")

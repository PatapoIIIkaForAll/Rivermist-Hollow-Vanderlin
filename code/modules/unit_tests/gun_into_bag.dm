/// A click with a shooting intent puts the gun into storage and still shoots at everything else.
/datum/unit_test/gun_into_bag
	var/shots = 0

/datum/unit_test/gun_into_bag/proc/on_fired()
	SIGNAL_HANDLER
	shots++

/// Gives the shooter a loaded gun with its shooting intent ready.
/datum/unit_test/gun_into_bag/proc/ready_gun(mob/living/carbon/human/shooter)
	var/obj/item/gun/ballistic/revolver/grenadelauncher/pistol/gun = allocate(/obj/item/gun/ballistic/revolver/grenadelauncher/pistol)
	gun.chambered = new /obj/item/ammo_casing/caseless/bullet(gun)
	gun.cocked = TRUE
	gun.rammed = TRUE
	gun.powdered = TRUE
	gun.wound = TRUE
	RegisterSignal(gun, COMSIG_GUN_FIRED, PROC_REF(on_fired))
	shooter.dropItemToGround(shooter.get_active_held_item(), force = TRUE)
	shooter.put_in_active_hand(gun)
	shooter.used_intent = shooter.a_intent
	shooter.next_move = 0
	shooter.next_click = 0
	return gun

/datum/unit_test/gun_into_bag/proc/click(mob/living/carbon/human/shooter, atom/target)
	shooter.setDir(get_dir(shooter, target) || SOUTH)
	shooter.ClickOn(target, list(LEFT_CLICK = "1"))

/datum/unit_test/gun_into_bag/Run()
	var/turf/here = run_loc_floor_bottom_left
	var/turf/beside = get_step(here, EAST)
	var/mob/living/carbon/human/shooter = allocate(/mob/living/carbon/human, here)
	var/obj/item/gun/gun = ready_gun(shooter)
	TEST_ASSERT(shooter.used_intent.tranged, "Test setup needs a shooting intent, got [shooter.used_intent].")

	// On the ground, in and out of combat mode.
	for(var/in_combat in list(FALSE, TRUE))
		var/obj/item/storage/backpack/satchel/ground_bag = allocate(/obj/item/storage/backpack/satchel, beside)
		gun = ready_gun(shooter)
		shooter.cmode = in_combat
		click(shooter, ground_bag)
		TEST_ASSERT_EQUAL(gun.loc, ground_bag, "The gun should go into a bag on the ground (combat mode [in_combat]).")
		qdel(ground_bag)
	shooter.cmode = FALSE

	// In the other hand and on the back.
	var/obj/item/storage/backpack/satchel/own_bag = allocate(/obj/item/storage/backpack/satchel, here)
	gun = ready_gun(shooter)
	shooter.put_in_inactive_hand(own_bag)
	click(shooter, own_bag)
	TEST_ASSERT_EQUAL(gun.loc, own_bag, "The gun should go into a bag in the other hand.")
	qdel(gun)
	shooter.equip_to_slot_if_possible(own_bag, ITEM_SLOT_BACK_L, disable_warning = TRUE)
	TEST_ASSERT_EQUAL(shooter.get_item_by_slot(ITEM_SLOT_BACK_L), own_bag, "Test setup needs the bag on the back.")
	gun = ready_gun(shooter)
	click(shooter, own_bag)
	TEST_ASSERT_EQUAL(gun.loc, own_bag, "The gun should go into a worn bag.")

	// A bag that refuses the gun.
	var/obj/item/storage/belt/pouch/small_bag = allocate(/obj/item/storage/belt/pouch, beside)
	var/bag_integrity = small_bag.get_integrity()
	gun = ready_gun(shooter)
	click(shooter, small_bag)
	TEST_ASSERT_EQUAL(gun.loc, shooter, "A pouch too small for the gun should leave it in the hand.")
	TEST_ASSERT_EQUAL(small_bag.get_integrity(), bag_integrity, "A bag that refuses the gun should not be hurt.")
	qdel(small_bag)
	sleep(2 SECONDS)
	TEST_ASSERT_EQUAL(shots, 0, "Clicks on bags should not fire the gun.")

	// A person wearing a bag is still a target, whatever he carries.
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, beside)
	var/obj/item/storage/backpack/satchel/target_bag = allocate(/obj/item/storage/backpack/satchel, beside)
	target.equip_to_slot_if_possible(target_bag, ITEM_SLOT_BACK_L, disable_warning = TRUE)
	gun = ready_gun(shooter)
	click(shooter, target)
	sleep(2 SECONDS) // The lock falls before the shot
	TEST_ASSERT_EQUAL(gun.loc, shooter, "The gun should stay in the hand when aimed at a person.")
	TEST_ASSERT_EQUAL(shots, 1, "A click on a person who wears a bag should still shoot.")

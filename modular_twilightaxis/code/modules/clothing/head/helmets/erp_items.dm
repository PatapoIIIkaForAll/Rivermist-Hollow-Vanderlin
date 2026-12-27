/obj/item/clothing/head/helmet/pony_harness
	name = "pony harness gag"
	desc = "A leather muzzle-harness with a gag piece. Talking becomes a suggestion."
	icon = 'modular_twilightaxis/icons/clothing/erp_cloth.dmi'
	mob_overlay_icon = 'modular_twilightaxis/icons/clothing/onmob/erp_cloth.dmi'
	sleeved = null
	icon_state = "hbit"
	item_state = "hbit"
	sewrepair = TRUE
	salvage_amount = 1
	salvage_result = /obj/item/natural/hide/cured
	smeltresult = null
	armor_type = /datum/armor/none
	ported_clothing = TRUE

// Gags only on the head, not while it hangs from the hip.
/obj/item/clothing/head/helmet/pony_harness/equipped(mob/user, slot)
	. = ..()
	if(slot & ITEM_SLOT_HEAD)
		clothing_flags |= BLOCKS_SPEECH
	else
		clothing_flags &= ~BLOCKS_SPEECH

/obj/item/clothing/armor/corset/pony
	name = "pony corset"
	desc = "A tight leather corset with straps and rings. It forces posture, breath, and obedience."
	icon = 'modular_twilightaxis/icons/clothing/erp_cloth.dmi'
	mob_overlay_icon = 'modular_twilightaxis/icons/clothing/onmob/erp_cloth.dmi'
	sleeved = null
	boobed = FALSE
	icon_state = "hcorset"
	item_state = "hcorset"
	slot_flags = ITEM_SLOT_ARMOR|ITEM_SLOT_SHIRT
	armor_class = null
	body_parts_covered = CHEST
	// Straps frame the bare chest and hips; only the waist is covered.
	flags_inv = HIDEBELLY
	surgery_cover = FALSE
	salvage_result = /obj/item/natural/hide/cured
	salvage_amount = 1
	ported_clothing = TRUE

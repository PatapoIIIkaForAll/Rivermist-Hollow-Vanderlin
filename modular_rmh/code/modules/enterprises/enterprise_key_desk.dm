/obj/structure/fake_machine/vendor/add_merchandise(obj/item/I, mob/user)
	var/datum/enterprise/house = istype(I, /obj/item/key) ? SSenterprises.get_enterprise_at(src) : null
	var/datum/enterprise_room/room = house?.get_key_room(I)
	if(room && !locked() && house.find_stock_key(room))
		to_chat(user, span_info(get_preferred_ui_language(user) == "ru" \
			? "Ключ от комнаты «[room.name]» уже продаётся." \
			: "The key to [room.name] is on sale already."))
		return
	. = ..()
	if(room && (I in held_items))
		room.take_back(I)
		house.adopt_key_desk(src)
		house.hang_key(room, src, I)

/obj/structure/fake_machine/vendor/Topic(href, list/href_list)
	if(href_list["buy"])
		var/obj/item/key/key = locate(href_list["buy"]) in held_items
		var/datum/enterprise/house = istype(key) ? SSenterprises.get_enterprise_at(src) : null
		if(house?.get_key_room(key))
			return
	return ..()

/datum/enterprise/proc/adopt_key_desk(obj/structure/fake_machine/vendor/vendor)
	if(!(vendor in get_key_vendors()))
		key_vendors += WEAKREF(vendor)
	watch_key_desk(vendor)

/datum/enterprise/proc/on_vendor_touched(obj/structure/fake_machine/vendor/vendor, mob/living/user)
	SIGNAL_HANDLER
	if(!ishuman(user) || !is_key_desk(vendor))
		return NONE
	if(vendor.obj_broken)
		to_chat(user, span_warning(get_preferred_ui_language(user) == "ru" \
			? "Автомат сломан: пока его не починят, ключ здесь не взять и не сдать." \
			: "The machine is broken: until it is mended, no key can be taken or given back here."))
		return COMPONENT_CANCEL_ATTACK_CHAIN
	INVOKE_ASYNC(src, PROC_REF(open_key_desk), user, vendor)
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/enterprise/proc/open_key_desk(mob/living/user, obj/structure/fake_machine/vendor/vendor)
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(vendor, 'sound/misc/beep.ogg', 100, FALSE, -1)
	show_key_desk(user, vendor)

/datum/enterprise/proc/show_key_desk(mob/living/user, obj/structure/fake_machine/vendor/vendor)
	if(!user?.client || QDELETED(vendor) || !user.Adjacent(vendor))
		return
	var/datum/browser/popup = new(user, "VENDORTHING", "", 460, 440)
	popup.set_content(get_key_desk_page(user, vendor))
	popup.open()

/datum/enterprise/Topic(href, list/href_list)
	. = ..()
	var/action = href_list["keys"]
	var/mob/living/carbon/human/user = usr
	if(!action || !ishuman(user))
		return
	var/obj/structure/fake_machine/vendor/vendor = locate(href_list["desk"]) in get_key_vendors()
	var/datum/enterprise_room/room = get_room_by_id(text2num(href_list["room"]))
	if(!vendor || !room || !can_use_desk(user, vendor) || !press(user, "keys"))
		return
	use_key_desk(user, room, vendor, action)
	show_key_desk(user, vendor)

/datum/enterprise/proc/use_key_desk(mob/living/carbon/human/user, datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor, action)
	switch(action)
		if("rent")
			return rent_room(user, room, vendor)
		if("copy")
			return copy_key(user, room, vendor)
		if("leave")
			return give_up_room(user, room, vendor)
		if("hang")
			return put_on_sale(user, room, vendor)
	return FALSE

/datum/enterprise/proc/desk_link(datum/enterprise_room/room, obj/structure/fake_machine/vendor/vendor, action, label)
	return "<a href='byond://?src=[REF(src)];desk=[REF(vendor)];room=[room.uid];keys=[action]'>[label]</a>"

/datum/enterprise/proc/vendor_link(obj/structure/fake_machine/vendor/vendor, action, target, label)
	return "<a href='byond://?src=[REF(vendor)];[action]=[target]'>[label]</a>"

/datum/enterprise/proc/get_key_desk_page(mob/living/user, obj/structure/fake_machine/vendor/vendor)
	var/russian = get_preferred_ui_language(user) == "ru"
	var/legible = user.can_read(vendor, TRUE)
	var/selling = vendor.locked()
	var/list/page = list("<center><b>[legible ? vendor.name : stars(vendor.name)]</b><br>")
	if(selling)
		page += "[russian ? "Внесено" : "Put in"]: [vendor.budget]"
		if(vendor.budget)
			page += " [vendor_link(vendor, "change", 1, russian ? "Вернуть" : "Give back")]"
	else
		page += "[russian ? "Выручка" : "Profits"]: [vendor.wgain]"
		if(vendor.wgain)
			page += " [vendor_link(vendor, "withdrawgain", 1, russian ? "Забрать" : "Take")]"
	page += "</center>"
	page += selling ? get_sale_rows(user, vendor, russian, legible) : get_stock_rows(user, vendor, russian, legible)
	page += get_goods_rows(user, vendor, russian, legible)
	return page.Join()

/datum/enterprise/proc/get_sale_rows(mob/living/user, obj/structure/fake_machine/vendor/vendor, russian, legible)
	var/list/rows = list()
	var/debt = get_debt(user)
	if(debt)
		rows += "<p>[russian ? "Мой долг" : "My debt"]: <b>[debt]</b></p>"
	var/datum/enterprise_room/rented = get_rented_room(user)
	if(rented)
		rows += "<p><b>[russian ? "Моя комната" : "My room"]</b><br>[name_room(rented, russian, legible)]<br>"
		rows += "[count_keys(rented, russian)]<br>"
		if(rented.keys_made < rented.get_key_limit())
			rows += "[desk_link(rented, vendor, "copy", russian ? "Взять ещё ключ" : "Take another key")] "
		else if(rented.spare_day != day_count)
			rows += "[desk_link(rented, vendor, "copy", russian ? "Заменить пропавший ключ" : "Replace a missing key")] "
		rows += "[desk_link(rented, vendor, "leave", russian ? "Выселиться" : "Move out")]</p>"
	rows += "<p><b>[russian ? "Свободные комнаты" : "Rooms to let"]</b><br>"
	var/may_rent = !rented && !is_staff(user)
	var/free = 0
	for(var/lock_id in key_types)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		if(!room || room.tenant_name || room.get_patron())
			continue
		var/obj/item/key/key = find_stock_key(room)
		if(key?.loc != vendor)
			continue
		free++
		var/price = price_key(room, vendor.held_items[key])
		rows += "[icon2html(key, user)] [name_room(room, russian, legible)]. [russian ? "Ключ" : "Key"]: <b>[price]</b>"
		if(may_rent)
			rows += " [desk_link(room, vendor, "rent", russian ? "Купить" : "Buy")]"
		rows += "<br>"
	if(!free)
		rows += russian ? "Все заняты." : "All are taken."
	rows += "</p>"
	return rows.Join()

/datum/enterprise/proc/name_room(datum/enterprise_room/room, russian, legible)
	var/about = "[room.name]: [room.describe_grade(russian)]"
	return legible ? about : stars(about)

/datum/enterprise/proc/count_keys(datum/enterprise_room/room, russian)
	var/count = length(room.get_keys())
	return russian ? "Ключей: [count] из [room.get_key_limit()]" : "Keys: [count] of [room.get_key_limit()]"

/datum/enterprise/proc/get_stock_rows(mob/living/user, obj/structure/fake_machine/vendor/vendor, russian, legible)
	var/list/rows = list("<p><b>[russian ? "Гостевые комнаты" : "Guest rooms"]</b><br>")
	for(var/lock_id in key_types)
		var/datum/enterprise_room/room = guest_rooms[lock_id]
		if(!room)
			continue
		var/lodger = room.get_occupant_name()
		var/obj/item/key/key = find_stock_key(room)
		var/sold_here = key?.loc == vendor
		if(sold_here)
			rows += "[icon2html(key, user)] "
		rows += "[name_room(room, russian, legible)]."
		if(lodger)
			rows += russian ? " Живёт: [lodger]." : " Taken by [lodger]."
		if(room.tenant_name)
			rows += " [count_keys(room, russian)]."
		if(sold_here)
			var/price = price_key(room, vendor.held_items[key])
			rows += " [russian ? "Ключ" : "Key"]: [vendor_link(vendor, "setprice", REF(key), price)]"
			rows += " [vendor_link(vendor, "retrieve", REF(key), russian ? "Забрать" : "Take")]"
		else if(!lodger && !key && is_staff(user))
			rows += " [desk_link(room, vendor, "hang", russian ? "Выставить на продажу" : "Put on sale")]"
		rows += "<br>"
	rows += "</p>"
	return rows.Join()

/datum/enterprise/proc/get_goods_rows(mob/living/user, obj/structure/fake_machine/vendor/vendor, russian, legible)
	var/selling = vendor.locked()
	var/list/rows = list()
	for(var/obj/item/thing as anything in vendor.held_items)
		if(istype(thing, /obj/item/key) && get_key_room(thing))
			continue
		var/list/entry = vendor.held_items[thing]
		var/label = entry["NAME"] || thing.name
		if(!legible)
			label = stars(label)
		var/price = entry["PRICE"] || 0
		rows += "[icon2html(thing, user)] "
		if(selling)
			rows += "[label]: <b>[price]</b> [vendor_link(vendor, "buy", REF(thing), russian ? "Купить" : "Buy")]<br>"
		else
			rows += "[vendor_link(vendor, "setname", REF(thing), label)]: [vendor_link(vendor, "setprice", REF(thing), price)]"
			rows += " [vendor_link(vendor, "retrieve", REF(thing), russian ? "Забрать" : "Take")]<br>"
	if(!length(rows))
		return ""
	return "<p><b>[russian ? "Прочее" : "Other goods"]</b><br>[rows.Join()]</p>"

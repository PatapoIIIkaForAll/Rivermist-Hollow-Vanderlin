/datum/enterprise_delivery
	var/datum/weakref/dish_ref
	var/datum/weakref/customer_ref
	var/datum/weakref/hand_ref
	var/retry_at = 0
	var/tries = 0

/datum/enterprise_delivery/New(obj/item/dish, mob/living/customer)
	dish_ref = WEAKREF(dish)
	customer_ref = WEAKREF(customer)

/datum/enterprise_delivery/proc/get_receiver(datum/enterprise/house)
	var/mob/living/customer = tries ? null : customer_ref?.resolve()
	return (customer && customer.stat == CONSCIOUS && house.contains(customer)) ? customer : null

/datum/enterprise_delivery/proc/tell(russian, english)
	var/mob/living/customer = customer_ref?.resolve()
	var/obj/item/dish = dish_ref?.resolve()
	if(customer && dish)
		to_chat(customer, span_notice("[get_preferred_ui_language(customer) == "ru" ? russian : english] [enterprise_shown_name(dish.type, customer)]."))

/datum/enterprise
	var/list/datum/enterprise_delivery/deliveries = list()

/datum/enterprise/proc/order_delivery(obj/item/dish, mob/living/customer)
	var/datum/enterprise_delivery/delivery = new(dish, customer)
	deliveries += delivery
	ADD_TRAIT(dish, TRAIT_ENTERPRISE_RESERVED, "house")
	delivery.tell("Моё блюдо готово, его сейчас принесут:", "My dish is ready and on its way to me:")
	return delivery

/datum/enterprise/proc/end_delivery(datum/enterprise_delivery/delivery, set_free = TRUE)
	deliveries -= delivery
	var/obj/item/dish = delivery.dish_ref?.resolve()
	if(dish && set_free)
		REMOVE_TRAIT(dish, TRAIT_ENTERPRISE_RESERVED, "house")

/datum/enterprise/proc/leave_dish(datum/enterprise_delivery/delivery)
	delivery.tell("Моё блюдо не донесли, оно ждёт на столе в кухне:", "Nobody could bring my dish, it waits on the kitchen table:")
	end_delivery(delivery, FALSE)

/datum/enterprise/proc/drop_deliveries()
	if(!length(deliveries) || count_on_duty("waitress") || count_on_duty("cook"))
		return
	for(var/datum/enterprise_delivery/delivery as anything in deliveries.Copy())
		leave_dish(delivery)

/datum/enterprise/proc/has_carrier()
	for(var/datum/enterprise_hand/waitress/hand in hands)
		if(hand.on_duty && !hand.resting)
			return TRUE
	return FALSE

/datum/enterprise/proc/get_next_delivery(datum/enterprise_hand/carrier)
	RETURN_TYPE(/datum/enterprise_delivery)
	for(var/datum/enterprise_delivery/delivery as anything in deliveries.Copy())
		var/datum/enterprise_hand/other = delivery.hand_ref?.resolve()
		if(other && other != carrier && other.on_duty)
			continue
		var/obj/item/dish = delivery.dish_ref.resolve()
		if(!dish || !isturf(dish.loc) || !contains(dish) || !delivery.customer_ref.resolve())
			end_delivery(delivery)
			continue
		if(delivery.tries >= ENTERPRISE_DELIVERY_TRIES)
			leave_dish(delivery)
			continue
		if(world.time >= delivery.retry_at)
			return delivery
	return null

/datum/enterprise/proc/hand_over(obj/item/thing, mob/living/receiver)
	var/turf/front = receiver.buckled ? get_step(receiver, receiver.dir) : null
	if(front && (locate(/obj/structure/table) in front))
		thing.forceMove(front)
	else
		receiver.put_in_hands(thing)

/datum/enterprise_chore/proc/return_thing(obj/item/thing)
	if(QDELETED(thing) || thing.loc != worker)
		return
	var/datum/enterprise/house = hand?.enterprise
	thing.forceMove(house?.get_pass_turf() || get_turf(worker))

/datum/enterprise_chore/deliver
	id = "serve"
	duration = 2 SECONDS
	var/datum/enterprise_delivery/delivery
	var/turf/counter
	var/carried = FALSE

/datum/enterprise_chore/deliver/New(datum/enterprise_hand/hand, datum/enterprise_delivery/delivery)
	..()
	src.delivery = delivery
	delivery.hand_ref = WEAKREF(hand)

/datum/enterprise_chore/deliver/Destroy()
	if(delivery)
		return_thing(delivery.dish_ref.resolve())
		delivery.hand_ref = null
	delivery = null
	counter = null
	return ..()

/datum/enterprise_chore/deliver/take()
	var/obj/item/dish = delivery.dish_ref.resolve()
	spot = dish ? hand.enterprise.get_note_stand(get_turf(dish), worker) : null
	if(!spot && delivery)
		delivery.retry_at = world.time + ENTERPRISE_HAND_CLEAN_TIME

/datum/enterprise_chore/deliver/give_up()
	delivery.tries++
	delivery.retry_at = world.time + ENTERPRISE_HAND_CLEAN_TIME

/datum/enterprise_chore/deliver/is_possible()
	var/obj/item/dish = delivery.dish_ref.resolve()
	return spot && dish && (carried ? dish.loc == worker : isturf(dish.loc))

/datum/enterprise_chore/deliver/get_spot()
	if(!carried)
		return spot
	var/mob/living/receiver = delivery.get_receiver(hand.enterprise)
	near = !!receiver
	return receiver || counter

/datum/enterprise_chore/deliver/begin()
	var/atom/aim = carried ? delivery.get_receiver(hand.enterprise) : delivery.dish_ref.resolve()
	if(aim)
		worker.setDir(get_dir(worker, aim))
	return TRUE

/datum/enterprise_chore/deliver/finish()
	var/datum/enterprise/house = hand.enterprise
	var/obj/item/dish = delivery.dish_ref.resolve()
	if(!carried)
		dish.forceMove(worker)
		counter = house.find_bar_stand(worker)
		carried = TRUE
		started = FALSE
		return FALSE
	var/mob/living/receiver = delivery.get_receiver(house)
	house.end_delivery(delivery, !!receiver)
	if(receiver)
		house.hand_over(dish, receiver)
		worker.visible_message(span_notice("[worker] serves [dish] to [receiver]."))
		worker.remark(ENTERPRISE_WORK_LINE_SERVED)
		return TRUE
	dish.forceMove(house.get_bar_piece(get_turf(worker)) || get_turf(worker))
	delivery.tell("Моё блюдо ждёт на стойке:", "My dish waits on the counter:")
	return TRUE

#define ENTERPRISE_PLAN_FRESH (30 SECONDS)
#define ENTERPRISE_PLAN_DEPTH 3

/datum/enterprise_brush
	var/icon
	var/plane = GAME_PLANE
	var/layer = OBJ_LAYER
	var/dir = SOUTH
	var/x = 0
	var/y = 0
	var/tint
	var/alpha = 255
	var/matrix/turn

/datum/enterprise_brush/New(atom/source)
	if(!source)
		return
	plane = source.plane
	layer = source.layer
	dir = source.dir

/datum/enterprise_brush/proc/dip(image/look)
	var/datum/enterprise_brush/brush = new
	var/flags = look.appearance_flags
	brush.icon = look.icon || icon
	brush.plane = look.plane == FLOAT_PLANE ? plane : look.plane
	brush.layer = look.layer < 0 ? layer : look.layer
	brush.dir = (!look.dir || look.dir == SOUTH) ? dir : look.dir
	brush.x = x + look.pixel_x + look.pixel_w
	brush.y = y + look.pixel_y + look.pixel_z
	brush.alpha = (flags & RESET_ALPHA) ? look.alpha : round(alpha * look.alpha / 255)
	brush.tint = blend_tint((flags & RESET_COLOR) ? null : tint, look.color)
	var/matrix/own = look.transform
	if(own && own.a == 1 && own.e == 1 && !own.b && !own.c && !own.d && !own.f)
		own = null
	if(turn && !(flags & RESET_TRANSFORM))
		own = own ? own * turn : turn
	brush.turn = own
	return brush

/datum/enterprise_brush/proc/blend_tint(under, over)
	if(!istext(over) || !length(over))
		return under
	if(!under || under == over || copytext(under, 1, 2) != "#" || copytext(over, 1, 2) != "#")
		return over
	var/list/first = rgb2num(under)
	var/list/second = rgb2num(over)
	return rgb(first[1] * second[1] / 255, first[2] * second[2] / 255, first[3] * second[3] / 255)

/datum/enterprise_sketch
	var/list/icons = list()
	var/list/sprites = list()
	var/list/looks = list()
	var/list/cells = list()
	var/list/icon_numbers = list()
	var/list/sprite_numbers = list()
	var/list/look_numbers = list()

/datum/enterprise_sketch/proc/is_shown(obj/thing)
	return !thing.invisibility && (!istype(thing, /obj/effect) || istype(thing, /obj/effect/decal))

/datum/enterprise_sketch/proc/add_cell(turf/place)
	var/list/drawn = list()
	settle(place)
	add_look(drawn, place)
	for(var/obj/thing in place)
		if(is_shown(thing))
			settle(thing)
			add_look(drawn, thing)
	cells += list(drawn)

/datum/enterprise_sketch/proc/settle(atom/source)
	if(SSicon_smooth.initialized && (source.smoothing_flags & SMOOTH_QUEUED) && (source.flags_1 & INITIALIZED_1))
		source.smooth_icon()

/datum/enterprise_sketch/proc/add_look(list/drawn, atom/source)
	var/key = text_ref(source.appearance)
	var/number = look_numbers[key]
	if(isnull(number))
		var/list/look = list()
		paint(look, source, new /datum/enterprise_brush(source), 0)
		number = 0
		if(length(look))
			looks += list(look)
			number = length(looks)
		look_numbers[key] = number
	if(number)
		drawn += number

/datum/enterprise_sketch/proc/paint(list/look, image/source, datum/enterprise_brush/base, depth)
	var/datum/enterprise_brush/brush = base.dip(source)
	if(brush.alpha <= 0)
		return
	var/deeper = depth < ENTERPRISE_PLAN_DEPTH
	if(deeper)
		for(var/image/under as anything in source.underlays)
			if(under)
				paint(look, under, brush, depth + 1)
	var/number = add_sprite(source, brush)
	if(number)
		look += number
	if(deeper)
		for(var/image/over as anything in stack_overlays(source.overlays))
			paint(look, over, brush, depth + 1)

/datum/enterprise_sketch/proc/stack_overlays(list/overlays)
	var/list/image/stack = list()
	for(var/image/over as anything in overlays)
		if(!over)
			continue
		var/position = length(stack) + 1
		while(position > 1 && over.layer < 0)
			var/image/below = stack[position - 1]
			if(below.layer >= 0 || below.layer <= over.layer)
				break
			position--
		stack.Insert(position, over)
	return stack

/datum/enterprise_sketch/proc/add_sprite(image/source, datum/enterprise_brush/brush)
	if(brush.plane < TRANSPARENT_FLOOR_PLANE || brush.plane > SEETHROUGH_PLANE || brush.plane == REFLECTION_PLANE || source.blend_mode > BLEND_OVERLAY)
		return 0
	var/state = source.icon_state || ""
	if(!brush.icon || (!source.icon && !state))
		return 0
	if(!icon_exists(brush.icon, state))
		if(!icon_exists(brush.icon, ""))
			return 0
		state = ""
	var/path = "[brush.icon]"
	if(!is_valid_dmi_file(path))
		return 0
	var/icon_number = icon_numbers[path]
	if(!icon_number)
		icons += path
		icon_number = length(icons)
		icon_numbers[path] = icon_number
	var/facing = get_drawn_dir(brush.icon, path, state, brush.dir)
	var/list/turn
	if(brush.turn)
		turn = list(
			round(brush.turn.a, 0.001),
			round(brush.turn.b, 0.001),
			round(brush.turn.c, 0.001),
			round(brush.turn.d, 0.001),
			round(brush.turn.e, 0.001),
			round(brush.turn.f, 0.001),
		)
	var/key = "[icon_number]|[state]|[facing]|[brush.plane]|[brush.layer]|[brush.x]|[brush.y]|[brush.tint]|[brush.alpha]|[turn ? jointext(turn, ",") : ""]"
	var/number = sprite_numbers[key]
	if(number)
		return number
	var/list/sprite = list(icon_number, state, facing, brush.plane, brush.layer)
	if(brush.x || brush.y || brush.tint || brush.alpha < 255 || turn)
		sprite += list(brush.x, brush.y, brush.tint, brush.alpha, turn)
	sprites += list(sprite)
	number = length(sprites)
	sprite_numbers[key] = number
	return number

/datum/enterprise_sketch/proc/get_drawn_dir(icon, path, state, dir)
	if(dir == SOUTH)
		return SOUTH
	var/static/list/facings = list()
	var/key = "[path]|[state]"
	if(!facings[key])
		facings[key] = length(icon_states(icon(icon, state, NORTHEAST))) ? 8 : (length(icon_states(icon(icon, state, NORTH))) ? 4 : 1)
	if(facings[key] == 1)
		return SOUTH
	return (facings[key] == 4 && ISDIAGONALDIR(dir)) ? (dir & (EAST|WEST)) : dir

/datum/enterprise_floor
	var/list/plan
	var/plan_stale = TRUE
	var/plan_drawn = 0

/datum/enterprise_floor/proc/mark_stale()
	plan_stale = TRUE

/datum/enterprise_floor/proc/get_plan()
	if(!plan || plan_stale || world.time >= plan_drawn + ENTERPRISE_PLAN_FRESH)
		draw_plan()
	return plan

/datum/enterprise_floor/proc/draw_plan()
	plan_stale = FALSE
	plan_drawn = world.time
	var/datum/enterprise_sketch/sketch = new
	var/list/owners = list()
	for(var/row in height to 1 step -1)
		for(var/column in 1 to width)
			var/index = (row - 1) * width + column
			if(!mask[index])
				sketch.cells += 0
				owners += 0
				continue
			sketch.add_cell(locate(min_x + column - 1, min_y + row - 1, z))
			var/datum/enterprise_room/room = room_cells ? room_cells[index] : null
			owners += room ? room.uid : 0
	plan = list(
		"floor" = z,
		"width" = width,
		"height" = height,
		"icons" = sketch.icons,
		"sprites" = sketch.sprites,
		"looks" = sketch.looks,
		"cells" = sketch.cells,
		"owners" = owners,
	)
	plan["version"] = md5(json_encode(plan))

/datum/enterprise_viewer
	var/datum/weakref/user_ref
	var/z
	var/sent
	var/picked_id

/datum/enterprise
	var/list/datum/enterprise_viewer/viewers = list()

/datum/enterprise/proc/get_viewer(mob/user)
	RETURN_TYPE(/datum/enterprise_viewer)
	return user?.ckey ? viewers[user.ckey] : null

/datum/enterprise/proc/get_first_floor()
	RETURN_TYPE(/datum/enterprise_floor)
	var/datum/enterprise_floor/first
	for(var/datum/enterprise_floor/floor as anything in floors)
		if(!floor)
			continue
		if(!floor.basement)
			return floor
		first ||= floor
	return first

/datum/enterprise/proc/open_floor(mob/user, z, seen)
	if(!user?.ckey || !is_owner(user))
		return FALSE
	var/datum/enterprise_floor/floor = (isnum(z) && z == round(z)) ? get_floor(z) : null
	floor ||= get_first_floor()
	if(!floor)
		return FALSE
	var/datum/enterprise_viewer/viewer = get_viewer(user)
	if(!viewer)
		viewer = new
		viewers[user.ckey] = viewer
	viewer.user_ref = WEAKREF(user)
	viewer.z = floor.z
	viewer.sent = seen
	if(press(user, "floor [floor.z]"))
		check_rooms(floor.rooms)
	send_plan(user.ckey)
	return TRUE

/datum/enterprise/proc/close_floor(mob/user)
	if(user?.ckey)
		viewers -= user.ckey

/datum/enterprise/proc/send_plan(viewer_key)
	var/datum/enterprise_viewer/viewer = viewers[viewer_key]
	var/mob/user = viewer?.user_ref?.resolve()
	var/datum/tgui/ui = user ? SStgui.get_open_ui(user, src) : null
	if(!ui)
		viewers -= viewer_key
		return FALSE
	var/datum/enterprise_floor/floor = get_floor(viewer.z) || get_first_floor()
	if(!floor)
		return FALSE
	viewer.z = floor.z
	var/list/plan = floor.get_plan()
	if(viewer.sent == plan["version"])
		return FALSE
	viewer.sent = plan["version"]
	ui.send_update(list("plan" = plan))
	return TRUE

/datum/enterprise/proc/refresh_viewers()
	for(var/viewer_key in viewers.Copy())
		send_plan(viewer_key)

/datum/enterprise/proc/pick_room(mob/user, datum/enterprise_room/room)
	var/datum/enterprise_viewer/viewer = get_viewer(user)
	if(!viewer || (room && !can_run_rooms(user)))
		return FALSE
	room = room?.get_leader()
	viewer.picked_id = room?.uid
	if(room && press(user, "pick [room.uid]"))
		check_rooms(room.get_members())
	return TRUE

/datum/enterprise/proc/get_picked_data(mob/user)
	var/datum/enterprise_room/room = get_room_by_id(get_viewer(user)?.picked_id)
	if(!room)
		return null
	return list(
		"id" = room.uid,
		"upgrade_cost" = can_upgrade_to(room.level + 1) ? get_upgrade_cost(room) : 0,
		"can_grade" = can_spend_grade(room.level + 1),
		"repair_cost" = room.get_repair_cost(),
	)

#undef ENTERPRISE_PLAN_FRESH
#undef ENTERPRISE_PLAN_DEPTH

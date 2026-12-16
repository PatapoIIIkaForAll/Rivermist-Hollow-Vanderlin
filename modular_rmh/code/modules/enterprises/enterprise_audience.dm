/datum/enterprise
	var/datum/enterprise_audience/audience = new

/datum/enterprise_audience

/datum/enterprise_audience/proc/is_here(mob/who)
	return !!who?.client

/datum/enterprise_audience/proc/agrees(mob/user, question, title, yes, no)
	return tgui_alert(user, question, title, list(yes, no)) == yes

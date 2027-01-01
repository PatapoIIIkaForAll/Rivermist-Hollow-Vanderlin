/// Shared with the new client's server, which works out the same codes from it. 64 hexadecimal digits; empty gives no codes.
/datum/config_entry/string/new_client_code_secret
	protection = CONFIG_ENTRY_LOCKED | CONFIG_ENTRY_HIDDEN
	dupes_allowed = TRUE // The loader's warning about a repeated entry writes its value to the log

/datum/config_entry/string/new_client_code_secret/ValidateAndSet(str_val)
	if(!VASProcCallGuard(str_val))
		return FALSE
	var/static/regex/secret_format = regex("^\[0-9a-f]{64}$")
	var/secret = LOWER_TEXT(trim(str_val))
	// The loader writes a refused value to the log, so a malformed one is dropped here and never refused.
	if(secret && !secret_format.Find(secret))
		log_config("NEW_CLIENT_CODE_SECRET must be 64 hexadecimal digits. No codes will be given.")
		secret = ""
	config_entry_value = secret
	return TRUE

/// The code that proves to the new client's server who owns a BYOND key. The server works it out the same way, so the result must not change.
/// Day is the number of whole days since 1 January 2000, UTC.
/proc/new_client_code(secret, ckey, day)
	var/static/letters = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
	var/hash = rustg_hash_string(RUSTG_HASH_SHA256, "hollow-byond-code-1|[secret]|[ckey]|[day]|[secret]")
	. = ""
	for(var/group in 0 to 4)
		// Twenty bits at a time, which a number of DM holds exactly.
		var/number = text2num(copytext(hash, group * 5 + 1, group * 5 + 6), 16)
		var/part = ""
		for(var/i in 1 to 4)
			var/digit = number % 32
			part = copytext(letters, digit + 1, digit + 2) + part
			number = (number - digit) / 32
		. += part
	return "[copytext(., 1, 6)]-[copytext(., 6, 11)]-[copytext(., 11, 16)]-[copytext(., 16)]"

/// Why this key gets no code, or null if it may have one.
/proc/new_client_code_refusal(key)
	if(IsGuestKey(key))
		return "You are logged in as a guest, and a guest has no key to prove. Log in with your BYOND key and ask again."
	if(findtext(key, "@") || length(ckey(key)) < 2)
		return "Your BYOND key cannot be used as a name in the new client, so there is no code for it. Please turn to the staff."

/// The page with the code for this key, or with the reason there is none.
/proc/new_client_code_page(secret, key, day)
	if(!secret)
		return "<p>Codes for the new client are not given out here.</p>"
	var/refusal = new_client_code_refusal(key)
	if(refusal)
		return "<p>[refusal]</p>"
	return {"
		<p>This code proves that the BYOND key <b>[html_encode(key)]</b> is yours. Do not show it to anyone.</p>
		<p style='text-align: center; font-size: 150%'><b><tt>[new_client_code(secret, ckey(key), day)]</tt></b></p>
		<p>In the new client, give your key as the name, then type in this code. Capitals, spaces and punctuation in the name do not matter.</p>
		<p>The code works once and is good until the end of tomorrow by the server's clock (UTC). If it is refused, ask for a new one here the next day, or turn to the staff.</p>
	"}

/client/verb/show_new_client_code()
	set name = "New Client Code"
	set category = "OOC.Links"
	set desc = "Get a one-time code that proves your BYOND key is yours in the new client."

	var/secret = CONFIG_GET(string/new_client_code_secret)
	// A window and not the chat: chat lines stay in a history the staff can open.
	var/datum/browser/window = new(src, "new_client_code", "Code for the new client", 460, 340)
	window.set_content(new_client_code_page(secret, key, round(world.realtime / (24 HOURS))))
	window.open(use_onclose = FALSE)
	if(secret && !new_client_code_refusal(key))
		log_game("[ckey] was shown a code for the new client.")

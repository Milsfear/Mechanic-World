extends RefCounted

# Shared vector originals, rasterized once for all menu sizes.
const ART = {
	&"fuse": '<rect x="11" y="12" width="26" height="24" rx="4" fill="#709cac"/><path d="M7 25L17 25L21 18L27 32L31 24L41 24" fill="none" stroke="#fff4b1" stroke-width="3"/><path stroke="#e8effb" stroke-width="10" d="M8 11V37M40 11V37"/>',
	&"starter": '<rect x="7" y="5" width="34" height="39" rx="5" fill="#7f9bb0"/><rect x="13" y="10" width="22" height="29" rx="3" fill="#263e4d"/><path fill="#45dea4" d="M16 13H32V23H16Z"/><path fill="#fa664f" d="M16 26H32V36H16Z"/>',
	&"thermo": '<path d="M14 6V35" stroke="#c3e3ed" stroke-width="14" stroke-linecap="round"/><circle cx="14" cy="35" r="11" fill="#c3e3ed"/><circle cx="14" cy="35" r="8" fill="#ff613b"/><path d="M14 14V35" stroke="#ff613b" stroke-width="6"/><path d="M26 7H42M26 15H36M26 23H42M26 31H36" stroke="#ffc366" stroke-width="3"/>',
	&"coupler": '<path stroke="#d7eff2" stroke-width="9" d="M2 25H46"/><rect x="8" y="10" width="32" height="30" rx="5" fill="#567f91"/><path d="M12 12H36M12 33H36" stroke="#92bbcc" stroke-width="5"/><path d="M22 10V40M27 10V40" stroke="#ffb24e" stroke-width="4"/>',
	&"crucible": '<path fill="#7b90a0" d="M3 9H45L35 42H13Z"/><path fill="#344c5e" d="M24 13H45L35 42H24Z"/><ellipse cx="24" cy="10" rx="22" ry="8" fill="#bdc7d2"/><ellipse cx="24" cy="10" rx="18" ry="5" fill="#ff6d28"/><ellipse cx="20" cy="10" rx="11" ry="3" fill="#ffda59"/><path stroke="#ffbe5a" stroke-width="4" d="M14 34H34"/>',
	&"reducer": '<path stroke="#d5e6ee" stroke-width="8" d="M1 27H47"/><rect fill="#d78a37" x="6" y="7" width="36" height="34" rx="7"/><circle cx="19" cy="27" r="12" fill="#243c50"/><circle cx="19" cy="27" r="7" fill="#b3d2db"/><circle cx="32" cy="15" r="7" fill="#284254"/><circle cx="32" cy="15" r="3" fill="#fff49e"/>',
	&"radiator": '<rect x="3" y="7" width="42" height="34" rx="5" fill="#334b62"/><path stroke="#9cdcea" stroke-width="4" d="M8 9V39M16 9V39M24 9V39M32 9V39M40 9V39"/><path stroke="#edf9ff" stroke-width="5" d="M2 7H46M2 41H46"/><path stroke="#ff9d44" stroke-width="3" d="M6 17H42M6 31H42"/>',
	&"servo": '<rect x="6" y="10" width="34" height="30" rx="5" fill="#3377a3"/><rect x="1" y="17" width="46" height="7" fill="#85b8d5"/><circle cx="23" cy="21" r="10" fill="#112d3e"/><path stroke="#ffbd56" stroke-width="6" d="M23 21L36 5"/><circle cx="23" cy="21" r="5" fill="#deeffc"/>',
	&"winch": '<path fill="#39637a" d="M3 39H45V45H3ZM7 9H41V31H7Z"/><path stroke="#b8d4e5" stroke-width="4" d="M15 10V31M21 10V31M27 10V31M33 10V31"/><path stroke="#ffb641" stroke-width="6" d="M6 5V39M42 5V39"/><path fill="none" stroke="#f6db8b" stroke-width="3" d="M31 21L27 34Q28 42 21 41Q16 40 17 35"/>',
	&"robot": '<path stroke="#f5a62c" fill="none" stroke-width="9" d="M13 38L9 16L26 7L39 18"/><path fill="none" stroke="#d4e7ed" stroke-width="4" d="M31 31L31 23L40 18L45 28L42 34"/><circle cx="10" cy="16" r="7" fill="#628496"/><circle cx="26" cy="8" r="6" fill="#acc6d4"/><path d="M2 37H27V45H2Z" fill="#70afbb"/>',
	&"spool": '<g fill="none" stroke="#1b3646" stroke-width="7"><circle cx="21" cy="21" r="16"/><circle cx="21" cy="21" r="9"/><path d="M5 21Q4 44 27 42L40 36"/></g><g stroke="#45bed0" fill="none" stroke-width="3"><circle cx="21" cy="21" r="16"/><circle cx="21" cy="21" r="9"/><path d="M5 21Q4 44 27 42L40 36"/></g><path stroke="#ffac46" stroke-width="5" d="M37 37L46 33"/><path stroke="#ffcf54" stroke-width="6" d="M18 5V13M18 29V38"/>',
	&"mount": '<path fill="#688897" fill-rule="evenodd" d="M3 16L25 5H43L21 16ZM11 15H20L34 8H25Z M3 16H21V39H3ZM8 21V34H16V21Z M21 16L43 5V29L21 39ZM25 20V32L39 26V13Z"/><path d="M3 16H21L43 5M21 16V39" fill="none" stroke="#dcf2ff" stroke-width="3"/><path d="M4 35L17 22" stroke="#ffb135" stroke-width="4"/>',
	&"fasteners": '<g transform="rotate(35 24 24)"><rect x="11" y="12" width="10" height="31" rx="3" fill="#93b3bd"/><path d="M10 22L22 19M10 28L22 25M10 34L22 31M10 40L22 37" stroke="#394b60" stroke-width="3"/><path d="M5 6H27V17H5Z" fill="#d2e8e8"/><path d="M5 14H27V18H5Z" fill="#718f9e"/></g><path fill="#f3b44b" fill-rule="evenodd" d="M23 33L29 24H39L45 33L39 42H29ZM29 33A5 5 0 1 0 39 33A5 5 0 1 0 29 33"/>',
	&"axle": '<g transform="rotate(-35 24 24)"><rect x="1" y="20" width="46" height="9" rx="3" fill="#9abac9"/><rect x="10" y="15" width="28" height="19" rx="4" fill="#6a8698"/><path d="M11 20H37" stroke="#d4f1ff" stroke-width="5"/><path d="M14 15V34M34 15V34" stroke="#ffbd4c" stroke-width="4"/></g>',
	&"actuator": '<path d="M4 38L34 25H45V41H4Z" fill="#60788a"/><rect x="13" y="11" width="32" height="25" rx="7" fill="#42acaa"/><path d="M19 18H41M19 25H41M19 32H41" stroke="#176069" stroke-width="3"/><circle cx="14" cy="24" r="13" fill="#94d3d5"/><circle cx="14" cy="24" r="9" fill="#263e4d"/><circle cx="14" cy="24" r="5" fill="#ffb832"/><rect x="22" y="6" width="15" height="8" fill="#ffc450"/>',
	&"circuit": '<rect x="4" y="4" width="40" height="40" rx="6" fill="#239475"/><path d="M5 12H12L19 19M43 32H36L28 24M23 4V43M5 30H43M34 5V19H44M13 44V36H19" stroke="#fdd361" fill="none" stroke-width="3"/><rect x="13" y="13" width="21" height="21" rx="3" fill="#122936" stroke="#a6e2ca" stroke-width="2"/><path d="M23 17V29M17 23H29" stroke="#6de5dd" stroke-width="3"/>',
	&"cell": '<path d="M10 5H44L38 42H3Z" fill="#2352a7" stroke="#bbdfea" stroke-width="3"/><path d="M21 6L14 41M33 6L26 41M9 17H42M6 29H40" stroke="#94dcff" stroke-width="2"/><path d="M11 6H32L7 25Z" fill="#75cfff" opacity=".6"/>',
	&"inverter": '<rect x="8" y="4" width="32" height="39" rx="5" fill="#b9d1db"/><rect x="8" y="27" width="32" height="16" rx="4" fill="#f39737"/><rect x="12" y="10" width="24" height="13" rx="2" fill="#132f3f"/><path d="M14 17Q19 6 24 17T34 17" stroke="#7cf6cb" stroke-width="2.5" fill="none"/><path d="M14 34H27" stroke="#583f32" stroke-width="3"/><circle cx="33" cy="34" r="3" fill="#fffbad"/>',
	&"blade": '<path d="M5 33Q24 15 46 3L30 26L12 43Z" fill="#e1f4ff"/><path d="M12 43L46 3L30 26Z" fill="#78accb"/><path d="M9 29L18 37L12 43L3 35ZM34 10L45 3L40 11Z" fill="#ff784c"/><circle cx="8" cy="38" r="5" fill="#647b8a"/>',
	&"winding": '<g transform="rotate(-25 24 24)"><rect x="10" y="8" width="28" height="31" fill="#bd582a"/><path d="M10 13H38M10 19H38M10 25H38M10 31H38" stroke="#ffa443" stroke-width="4"/><path d="M16 11V36" stroke="#ffda79" stroke-width="4"/><path d="M6 8H42M6 39H42" stroke="#9bbac6" stroke-width="7"/></g>',
	&"turbine": '<circle cx="24" cy="24" r="21" fill="#365263" stroke="#9bbcca" stroke-width="3"/><g fill="#7bd3d9"><path transform="rotate(0 24 24)" d="M21 20L14 9L24 6L25 20Z"/><path transform="rotate(45 24 24)" d="M21 20L14 9L24 6L25 20Z"/><path transform="rotate(90 24 24)" d="M21 20L14 9L24 6L25 20Z"/><path transform="rotate(135 24 24)" d="M21 20L14 9L24 6L25 20Z"/><path transform="rotate(180 24 24)" d="M21 20L14 9L24 6L25 20Z"/><path transform="rotate(225 24 24)" d="M21 20L14 9L24 6L25 20Z"/><path transform="rotate(270 24 24)" d="M21 20L14 9L24 6L25 20Z"/><path transform="rotate(315 24 24)" d="M21 20L14 9L24 6L25 20Z"/></g><circle cx="24" cy="24" r="7" fill="#ffc25c"/><circle cx="24" cy="24" r="3" fill="#594124"/>',
	&"lining": '<path d="M3 16L18 7H45L31 16Z" fill="#ffd278"/><path d="M3 16H31V40H3Z" fill="#d67444"/><path d="M31 16L45 7V31L31 40Z" fill="#9c4934"/><path d="M3 28H31L45 19M17 28V40M11 16V28M24 16V28" stroke="#612d24" stroke-width="2.5" fill="none"/>',
	&"bit": '<path d="M17 3H31V13L42 30L36 42H12L6 30L17 13Z" fill="#7797ac"/><path d="M14 4H34M14 10H34M9 24H39" stroke="#d2eaf5" stroke-width="4"/><path d="M7 29L13 42L19 29L24 44L30 29L36 42L41 29Z" fill="#ffb632" stroke="#764530" stroke-width="2"/>',
	&"roller": '<path d="M4 23L28 6Q42 2 45 18L21 39Z" fill="#8da8b9"/><path d="M8 24L33 7" stroke="#dcf6ff" stroke-width="5"/><path d="M19 36L44 17" stroke="#506e82" stroke-width="6"/><ellipse cx="14" cy="30" rx="11" ry="12" fill="#253e50" stroke="#ffc65c" stroke-width="4"/><circle cx="14" cy="30" r="5" fill="#bcdbe6"/>',
	&"strip": '<path d="M4 9H29Q43 10 43 23V39H7V24Z" fill="#667d88"/><path d="M4 9H29Q43 10 43 23V39H7" fill="none" stroke="#b7cfd5" stroke-width="3"/><path d="M26 27H43M26 34H43" stroke="#ffc45c" stroke-width="3"/><circle cx="15" cy="25" r="13" fill="#142934" stroke="#90b0bc" stroke-width="3"/><circle cx="15" cy="25" r="7" fill="#dc8738"/><circle cx="15" cy="25" r="3" fill="#15242a"/>',
	&"hydraulic": '<g transform="rotate(-45 24 24)"><path d="M4 24H44" stroke="#cce9ef" stroke-width="7"/><rect x="6" y="15" width="25" height="18" rx="3" fill="#fba238"/><path d="M10 19H26" stroke="#ffde88" stroke-width="4"/><path d="M10 14V34M29 14V34" stroke="#536f81" stroke-width="4"/><circle cx="43" cy="24" r="5" fill="#68899d"/><circle cx="43" cy="24" r="2" fill="#142936"/></g>'
}
static var cache := {}


static func texture(key):
	if not ART.has(key):
		return null
	if not cache.has(key):
		var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">'+ART[key]+'</svg>'
		var bitmap := Image.new()
		if bitmap.load_svg_from_string(svg,2.0)!=OK:
			push_error("Ошибка иконки "+str(key))
			return null
		bitmap.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(bitmap)
	return cache[key]


static func icon(key):
	var node := TextureRect.new()
	node.texture = texture(key)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = Vector2(36,36)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

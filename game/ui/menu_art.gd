extends RefCounted

const Factory = preload("res://game/building/factory.gd")
const Parts = preload("res://game/ui/component_icons.gd")
const DRAWINGS = {
	"sand": '<path fill="#e1a451" d="M1 37L15 14L27 8L47 36L25 44Z"/><path fill="#ffe49a" d="M1 37L15 14L27 8L20 30Z"/><path fill="#a66431" d="M23 27h4v4h-4zM32 32h4v4h-4zM12 30h3v3h-3z"/>',
	"glass": '<path fill="#65cde8" stroke="#15415b" stroke-width="4" d="M3 38L10 11Q24 6 38 11L45 38Q24 32 3 38Z"/><path fill="#dffaff" d="M9 29L23 12H29L12 32ZM19 30L34 13L35 17L23 30Z"/>',
	"wheel": '<circle cx="24" cy="24" r="22" fill="#192937"/><circle cx="24" cy="24" r="18" stroke="#566979" stroke-width="4" stroke-dasharray="3 4"/><circle cx="24" cy="24" r="12" fill="#cbdee5"/><path stroke="#334d5a" stroke-width="5" d="M24 15V33M15 24H33"/><circle cx="24" cy="24" r="4" fill="#ffb448"/>',
	"all_stock": '<path fill="#f3b35a" d="M2 14L13 9L24 14L13 20ZM2 17L12 23V34L2 28ZM15 23L24 17V29L15 34Z"/><path fill="#83d8ca" d="M23 27L34 21L46 27L34 33ZM23 30L33 36V46L23 40ZM36 36L46 30V40L36 46Z"/><path fill="#bce777" d="M21 5L32 0L43 5L32 11ZM21 8L31 14V21L21 16ZM34 14L43 8V17L34 21Z"/>',
	"moneybag": '<path fill="#f8c56d" d="M14 4L24 7L35 4L30 14Q50 34 39 42Q22 49 8 41Q0 30 18 14Z"/><path stroke="#885529" fill="none" stroke-width="3" d="M15 14H33M30 22H21Q15 25 21 29H27Q33 33 27 36H17M24 18V40"/>',
	"bolt_ring": '<circle cx="24" cy="24" r="21" fill="#173844" stroke="#ffce64" stroke-width="3"/><path fill="#ffce64" d="M24 7H34L26 21H36L16 42L21 27H13Z"/>',
	"level_home": '<path fill="#ffc568" d="M3 25L19 9L35 25V44H4Z"/><path fill="#204755" d="M12 44V29H22V44Z"/><path fill="#65ef79" d="M28 15L38 3L48 15H42V34H34V15Z"/>',
	"hammer": '<path fill="#c38442" d="M6 38L29 14L35 20L12 45Z"/><path fill="#a2c6d6" d="M14 8L24 1L46 23L38 31Z"/>',
	"dynamo": '<path fill="#ba7739" d="M5 33H45V42H5Z"/><rect x="10" y="12" width="36" height="23" rx="8" fill="#192c40"/><path stroke="#25955e" stroke-width="5" d="M13 16H39M13 23H39M13 30H39"/><path d="M8 12H14V35H8Z" fill="#216545"/><path stroke="#829fb6" stroke-width="3" d="M10 22H4V32"/><path stroke="#d53931" stroke-width="4" d="M1 32H8"/><path stroke="#142535" stroke-width="5" d="M29 16V9"/><circle cx="29" cy="7" r="6" fill="#f3fbff"/>',
	"take_all": '<path fill="#f3bd64" d="M4 23L23 14L44 23L24 33ZM4 26L22 35V46L4 37ZM26 35L44 26V37L26 46Z"/><path stroke="#e5f5fb" stroke-width="4" fill="none" d="M10 3L24 10L38 3M10 11L24 18L38 11"/>',
	"take_hands": '<path fill="#ffc15d" d="M15 5H33V22H15Z"/><path fill="#945a2d" d="M22 5H26V14H22Z"/><path fill="#daf1f6" d="M3 16Q6 13 9 18L12 28L18 31L14 25Q15 21 19 24L23 31V44H12L4 32ZM45 16Q42 13 39 18L36 28L30 31L34 25Q33 21 29 24L25 31V44H36L44 32Z"/>',
	"axe": '<g transform="rotate(36 24 24)"><rect x="20" y="4" width="7" height="43" rx="3" fill="#c47a3c"/><path d="M22 18V43" stroke="#f9be71" stroke-width="2"/><path fill="#6790a4" d="M7 6H29L38 2V24L28 17H7Z"/><path fill="#e1f3fc" d="M34 4L40 1Q45 13 40 26L34 21Z"/><rect x="19" y="6" width="9" height="12" rx="2" fill="#ffb745"/></g>',
	"pick": '<g transform="rotate(38 24 24)"><rect x="21" y="6" width="7" height="42" rx="3" fill="#d08a42"/><path fill="#8db0bd" d="M0 22Q20 -9 48 22L30 15H18Z"/><path fill="#def7ff" d="M0 22Q20 -9 48 22Q21 0 0 22"/><rect x="18" y="6" width="12" height="10" rx="2" fill="#ffc352"/></g>',
	"ore": '<path fill="#435166" d="M1 34L8 16L26 5L46 23L42 39L22 44Z"/><path fill="#90a2af" d="M8 16L26 5L46 23L30 26Z"/><path fill="#6c7f87" d="M8 16L30 26L22 44L1 34Z"/><path fill="#be7356" d="M11 18L18 14L25 20L19 24ZM25 29L36 24L39 33L29 37ZM7 32L12 25L19 30L15 37Z"/>',
	"copper_ore": '<path fill="#435166" d="M1 34L8 16L26 5L46 23L42 39L22 44Z"/><path fill="#98c5bb" d="M8 16L26 5L46 23L30 26Z"/><path fill="#40817d" d="M8 16L30 26L22 44L1 34Z"/><path fill="#ff9c45" d="M11 18L18 14L25 20L19 24ZM25 29L36 24L39 33L29 37ZM7 32L12 25L19 30L15 37Z"/>',
	"part": '<path fill="#d2e1e9" d="M5 8H41V18H17V42H5Z"/><path fill="#698ca1" d="M17 18H41V24H24V42H17Z"/><circle cx="11" cy="14" r="3" fill="#192d3e"/><circle cx="34" cy="13" r="3" fill="#192d3e"/><circle cx="11" cy="35" r="3" fill="#192d3e"/>',
	"gear": '<circle cx="24" cy="24" r="17" stroke="#90b4c6" stroke-width="10" fill="#192d3e"/><circle cx="24" cy="24" r="19" stroke="#d1e6e9" stroke-width="8" stroke-dasharray="8 7" fill="none"/><circle cx="24" cy="24" r="8" fill="none" stroke="#ffbf52" stroke-width="4"/>',
	"wire": '<path d="M4 35L17 23L24 36L40 14" stroke="#b65d36" stroke-width="7" stroke-linecap="round" fill="none"/><path d="M4 33L17 21L24 34L40 12" stroke="#ffc384" stroke-width="3" stroke-linecap="round" fill="none"/>',
	"magnet": '<path d="M9 10V25A15 15 0 0 0 39 25V10" fill="none" stroke="#ef5647" stroke-width="11"/><path d="M9 4V15M39 4V15" stroke="#d3e6ee" stroke-width="11"/>',
	"rubber": '<circle cx="24" cy="24" r="21" fill="#69808d"/><circle cx="24" cy="24" r="15" stroke="#142332" stroke-width="10" fill="#1b363c"/><circle cx="24" cy="24" r="15" stroke="#445a63" stroke-width="6" stroke-dasharray="3 5" fill="none"/>',
	"bearing": '<circle cx="24" cy="24" r="20" stroke="#acd4de" stroke-width="4" fill="#253b4b"/><circle cx="24" cy="24" r="14" fill="none" stroke="#fdd084" stroke-dasharray="7 4" stroke-width="6"/><circle cx="24" cy="24" r="8" fill="#0c1f24" stroke="#bddbe9" stroke-width="3"/>',
	"fuel": '<path fill="#e2593b" d="M3 16L16 4H36V10H45V45H3Z"/><path fill="#17303a" d="M16 12L21 7H32V12Z"/><path stroke="#ffad70" stroke-width="3" d="M10 19L37 39M10 39L37 19"/><path fill="#ffc451" d="M2 9L11 1L15 5L6 13Z"/>',
	"coal": '<path fill="#283640" stroke="#8ca7b2" stroke-width="2" d="M3 31L10 15L23 7L42 15L46 32L30 41L12 39Z"/><path fill="#667a8b" d="M10 16L23 8L40 15L27 23Z"/><path fill="#415363" d="M10 16L27 23L13 38L4 31Z"/>',
	"timber": '<path d="M4 25L30 6L44 20L19 40Z" fill="#a66431"/><circle cx="13" cy="31" r="11" fill="#f3bd75"/><circle cx="13" cy="31" r="6" fill="none" stroke="#a76433" stroke-width="2"/>',

	"energy": '<path fill="#d68c26" d="M22 4H39L27 21H37L12 46L18 28H8Z"/><path fill="#ffdb58" d="M21 2H38L25 19H35L13 42L19 25H8Z"/><path fill="#fff3ba" d="M22 4H28L15 22H11Z"/>',
	"process": '<path fill="#9ab4c2" d="M5 5H43L33 22H15Z"/><path fill="#506776" d="M15 22H33V30H15Z"/><path fill="#ff8b38" d="M18 25H30L26 33H21Z"/><path fill="#e1ae5c" d="M6 38L17 32H41L31 38Z"/><path fill="#b67237" d="M6 38H31V45H6Z"/><path fill="#89492b" d="M31 38L41 32V39L31 45Z"/><path stroke="#e0f6ff" stroke-width="3" d="M5 6H43"/>',
	"laptop": '<rect x="5" y="6" width="38" height="30" rx="4" fill="#728d99"/><rect x="8" y="9" width="32" height="23" fill="#143748"/><path d="M5 35H43L48 42H0Z" fill="#d8e6e9"/><path d="M13 25L20 18L25 23L35 13" fill="none" stroke="#92e888" stroke-width="3"/>',
	"bench": '<path d="M8 45V24H40V45M10 35H38" stroke="#ae6736" stroke-width="5" fill="none"/><path d="M2 23H46" stroke="#ffc574" stroke-width="7"/><path stroke="#ca8952" stroke-width="5" d="M13 20L27 5"/><path stroke="#dae8f7" stroke-width="8" d="M19 3L35 16"/>',
	"bag": '<rect x="17" y="3" width="14" height="10" rx="3" fill="none" stroke="#ddc27a" stroke-width="4"/><rect x="6" y="8" width="36" height="37" rx="10" fill="#547656"/><rect x="9" y="10" width="30" height="13" rx="5" fill="#a5ce77"/><rect x="12" y="27" width="24" height="14" rx="3" fill="#87af69"/><path d="M16 17V26M32 17V26" stroke="#ffc760" stroke-width="4"/>',
	"cart": '<path stroke="#a9bec8" stroke-width="4" d="M9 35L34 23L46 13M31 28V40"/><path fill="#ac6539" d="M3 9H35L30 26H10Z"/><path stroke="#efbc7b" stroke-width="4" d="M2 9H36M6 16H33"/><circle cx="11" cy="35" r="10" fill="#416176"/><circle cx="11" cy="35" r="5" fill="#ffc261"/>',
	"kiln": '<path fill="#933d36" d="M7 43V26L17 12H31L41 26V43Z"/><path fill="#d57043" d="M7 26L17 12H31L41 26Z"/><path stroke="#7392a3" stroke-width="5" d="M6 26H42M13 12H35M5 43H43"/><path fill="#182f39" d="M17 41V31H31V41Z"/><path fill="#ffb332" d="M19 41L22 33L25 37L28 34L29 41Z"/><circle cx="22" cy="5" r="4" fill="#b4ccd2"/>',
	"furnace": '<path fill="#728b9b" d="M4 43V22L13 12H29V3H38V20H44V43Z"/><path fill="#b1c8cc" d="M4 23L13 12H29L38 23Z"/><path stroke="#385268" stroke-width="4" d="M4 26H44M3 43H45M26 5H41"/><path fill="#152634" d="M13 42V31H33V42Z"/><path fill="#ff9d27" d="M16 41L20 32L23 38L28 31L31 41Z"/>',
	"ingot": '<path fill="#ddeff4" d="M4 23L25 11H40L20 23Z"/><path fill="#88a8bb" d="M4 23H20L17 36H1Z"/><path fill="#527789" d="M20 23L40 11L46 22L17 36Z"/>',
}
static var cache := {}


static func art(key):
	if not key is int and key==&"home":
		if not cache.has(key):
			cache[key] = render('<path fill="#f3d9a8" d="M7 21H41V44H7Z"/><path fill="#ee8147" d="M1 22L24 3L47 22H39L24 11L9 22Z"/><path fill="#245161" d="M13 44V27H23V44Z"/><path fill="#54cce0" d="M27 27H37V37H27Z"/>')
		return cache[key]
	if key is int:
		var kind = Factory.Kind
		match key:
			kind.SAND: return art(&"sand")
			kind.GLASS: return art(&"glass")
			kind.RUBBER: return art(&"rubber")
			kind.WHEEL: return art(&"wheel")
		if key==kind.COAL_POWER or key==kind.CHARCOAL:
			if not cache.has(key):
				var station = key==kind.COAL_POWER
				var body = '<path fill="#425863" d="M1 34L22 24L47 33V37L26 47L1 38Z"/><path fill="#85a4af" d="M1 34L22 24L47 33L26 43Z"/>'
				if station:
					body += '<path fill="#945f4a" d="M29 27L30 3H36L38 30Z"/><path fill="#efb15b" d="M30 7H36V11H30ZM30 15H37V19H30Z"/><path fill="#294957" d="M7 18L25 12L33 17V34L24 38L7 32Z"/><path fill="#ef9851" d="M7 18L16 11L33 17L24 24Z"/><path fill="#ffe080" d="M26 23L31 21L29 26L32 25L26 34L27 29L24 30Z"/>'
				else:
					body += '<path fill="#ac503a" d="M9 33V21L16 10H26L34 21V34L22 39Z"/><path fill="#eb8e46" d="M9 21L16 10H26L34 21Z"/><path fill="#2c4047" d="M8 20H35V23H8ZM14 9H28V12H14ZM17 36V28H27V37Z"/><path fill="#ffb535" d="M18 35L22 29L25 35Z"/>'
				body += '<path fill="#1b262f" stroke="#667b88" d="M29 37L33 29L40 28L45 35L39 40Z"/><path fill="#516371" d="M33 30L40 29L38 34L31 35Z"/>'
				cache[key] = render(body)
			return cache[key]
		if key==kind.ORE_KILN or key==kind.CU_ORE_KILN:
			return art(&"furnace" if key==kind.ORE_KILN else &"kiln")
		if not cache.has(key):
			var source = load("res://assets/building_icons/"+kind.keys()[key].to_lower()+".png")
			var bitmap = source.get_image()
			var bounds = bitmap.get_used_rect()
			if bounds.has_area():
				var clipped := AtlasTexture.new()
				clipped.atlas = source
				clipped.region = bounds
				cache[key] = clipped
			else:
				cache[key] = source
		return cache[key]
	if key==&"coil":
		return Parts.texture(&"winding")
	if key==&"electronics":
		return Parts.texture(&"circuit")
	if key==&"copper":
		if not cache.has(key):
			var copper = DRAWINGS.ingot.replace("ddeff4","ffd499").replace("88a8bb","ee8751").replace("527789","ad4b2d")
			cache[key] = render(copper)
		return cache[key]
	if not DRAWINGS.has(key):
		return Parts.texture(key) if Parts.ART.has(key) else null
	if not cache.has(key):
		cache[key] = render(DRAWINGS[key])
	return cache[key]


static func render(paths):
	var bitmap := Image.new()
	var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">'+paths+'</svg>'
	if bitmap.load_svg_from_string(svg,2.0)!=OK:
		return null
	return ImageTexture.create_from_image(bitmap)


static func attach(b,key,side=40):
	var thumb := TextureRect.new()
	thumb.texture = art(key)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(thumb)
	thumb.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	thumb.offset_left = 10
	thumb.offset_right = 10+side
	thumb.offset_top = -side*0.5
	thumb.offset_bottom = side*0.5
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y,side+8)
	return b

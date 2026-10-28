class_name CountryFlags
extends RefCounted
## Country flags for the World Flags and Philippine Flag toppers: 254 flags (every ISO country and
## territory, plus England, Scotland, Wales, Northern Ireland and Kosovo) as 4:3 pictures in
## assets/flags/countries/<code>.webp. They come from the flag-icons set (MIT licence, see
## assets/flags/countries/CREDITS.md and the Credits screen), rasterised once with resvg.
##
##     var tex := CountryFlags.texture("ph")

const DIR := "res://assets/flags/countries/"
const DEFAULT := "ph"
## The country pickers list these first.
const FEATURED := ["ph"]
## Flags that carry religious writing: no longer sold as country flag items or offered in the World
## Flags picker. Players who already own one keep it (ToppersLibrary marks them "retired").
const NOT_SOLD := ["af", "iq", "ir", "sa"]

## [code, name, region, search aliases, three main colours], sorted by name.
const LIST := [
	["af", "Afghanistan", "Asia", "", ["000000", "009900", "bb0000"]],
	["ax", "Aland Islands", "Europe", "Aland", ["0055aa", "ffcc00", "cc1133"]],
	["al", "Albania", "Europe", "", ["ff0000", "000000", "990000"]],
	["dz", "Algeria", "Africa", "", ["ffffff", "006633", "cc1133"]],
	["as", "American Samoa", "Oceania", "", ["000066", "ffffff", "bb1122"]],
	["ad", "Andorra", "Europe", "", ["0011aa", "cc1133", "ffdd00"]],
	["ao", "Angola", "Africa", "", ["ff0000", "000000", "ffee00"]],
	["ai", "Anguilla", "Americas", "", ["002266", "ffffff", "cc1133"]],
	["aq", "Antarctica", "Antarctica", "", ["3377cc", "ffffff", "bbccee"]],
	["ag", "Antigua and Barbuda", "Americas", "", ["cc1122", "000000", "0077cc"]],
	["ar", "Argentina", "Americas", "", ["77aadd", "ffffff", "eebb11"]],
	["am", "Armenia", "Asia", "", ["dd0011", "003399", "eeaa00"]],
	["aw", "Aruba", "Americas", "", ["3399cc", "ffff00", "cc0000"]],
	["au", "Australia", "Oceania", "", ["000088", "ffffff", "ff0000"]],
	["at", "Austria", "Europe", "", ["cc1133", "ffffff"]],
	["az", "Azerbaijan", "Asia", "", ["449933", "00bbdd", "ee2233"]],
	["bs", "Bahamas", "Americas", "", ["00ccdd", "000000", "ffee00"]],
	["bh", "Bahrain", "Asia", "", ["cc1122", "ffffff", "dd4455"]],
	["bd", "Bangladesh", "Asia", "", ["006655", "ee2244", "aa4444"]],
	["bb", "Barbados", "Americas", "", ["002277", "ffcc22", "000000"]],
	["by", "Belarus", "Europe", "", ["cc1122", "007733", "ffffff"]],
	["be", "Belgium", "Europe", "", ["000000", "ee1133", "ffdd11"]],
	["bz", "Belize", "Americas", "", ["004488", "ffffff", "cc1122"]],
	["bj", "Benin", "Africa", "", ["339900", "ffdd00", "dd2211"]],
	["bm", "Bermuda", "Americas", "", ["cc1133", "ffffff", "000066"]],
	["bt", "Bhutan", "Asia", "", ["ffdd22", "ff5511", "eeeeee"]],
	["bo", "Bolivia", "Americas", "Bolivia", ["007733", "dd3322", "ffdd00"]],
	["ba", "Bosnia and Herzegovina", "Europe", "", ["000099", "ffcc00", "ffffff"]],
	["bw", "Botswana", "Africa", "", ["00ccff", "000000", "ffffff"]],
	["bv", "Bouvet Island", "Antarctica", "", ["dd2222", "003399", "ffffff"]],
	["br", "Brazil", "Americas", "", ["229944", "ffdd11", "3344aa"]],
	["io", "British Indian Ocean Territory", "Asia", "", ["ffffff", "000066", "cc1133"]],
	["vg", "British Virgin Islands", "Americas", "", ["000066", "cc1133", "ffffff"]],
	["bn", "Brunei", "Asia", "", ["ffdd11", "ffffff", "000000"]],
	["bg", "Bulgaria", "Europe", "", ["ffffff", "009966", "dd2211"]],
	["bf", "Burkina Faso", "Africa", "", ["dd0000", "339900", "ffee00"]],
	["bi", "Burundi", "Africa", "", ["ffffff", "cc1122", "11bb33"]],
	["cv", "Cabo Verde", "Africa", "Cape Verde", ["001177", "ffffff", "dd3322"]],
	["kh", "Cambodia", "Asia", "", ["003399", "dd0022", "ffffff"]],
	["cm", "Cameroon", "Africa", "", ["ffcc11", "007766", "cc1122"]],
	["ca", "Canada", "Americas", "", ["dd3322", "ffffff", "eeaaaa"]],
	["bq", "Caribbean Netherlands", "Americas", "", ["aa2222", "ffffff", "224488"]],
	["ky", "Cayman Islands", "Americas", "", ["000066", "cc1133", "ffffff"]],
	["cf", "Central African Republic", "Africa", "", ["ffff00", "ffffff", "009900"]],
	["td", "Chad", "Africa", "", ["002266", "cc1133", "ffcc00"]],
	["cl", "Chile", "Americas", "", ["dd3322", "ffffff", "0033aa"]],
	["cn", "China", "Asia", "", ["ee2222", "ffff00", "ffaa11"]],
	["cx", "Christmas Island", "Asia", "", ["0022aa", "228844", "ffcc33"]],
	["cc", "Cocos Islands", "Asia", "", ["008800", "ffdd00", "bbcc00"]],
	["co", "Colombia", "Americas", "", ["ffee00", "001188", "dd0011"]],
	["km", "Comoros", "Africa", "", ["229944", "ffff00", "3355aa"]],
	["ck", "Cook Islands", "Oceania", "", ["000066", "cc1133", "ffffff"]],
	["cr", "Costa Rica", "Americas", "", ["ffffff", "0000bb", "dd0000"]],
	["hr", "Croatia", "Europe", "", ["ff0000", "111199", "ffffff"]],
	["cu", "Cuba", "Americas", "", ["002288", "cc1111", "ffffff"]],
	["cw", "Curaçao", "Americas", "Curacao", ["003377", "ffee11", "ffffff"]],
	["cy", "Cyprus", "Europe", "", ["ffffff", "cc7700", "445522"]],
	["cz", "Czechia", "Europe", "Czech Republic", ["ffffff", "dd1122", "114477"]],
	["ci", "Côte d'Ivoire", "Africa", "Ivory Coast Cote", ["ff9900", "00cc00", "ffffff"]],
	["cd", "Democratic Republic of the Congo", "Africa", "DRC Congo Kinshasa", ["0077ff", "cc1122", "ffdd11"]],
	["dk", "Denmark", "Europe", "", ["cc1133", "ffffff", "dd6677"]],
	["dj", "Djibouti", "Africa", "", ["6699ff", "00cc00", "ffffff"]],
	["dm", "Dominica", "Americas", "", ["118800", "ee2211", "ffffff"]],
	["do", "Dominican Republic", "Americas", "", ["003366", "cc1122", "ffffff"]],
	["ec", "Ecuador", "Americas", "", ["ffee00", "dd0011", "001188"]],
	["eg", "Egypt", "Africa", "", ["000000", "cc1122", "ffffff"]],
	["sv", "El Salvador", "Americas", "", ["1144aa", "ffffff", "ffeeaa"]],
	["gb-eng", "England", "Europe", "UK", ["ffffff", "cc1122"]],
	["gq", "Equatorial Guinea", "Africa", "", ["449900", "dd2211", "ffffff"]],
	["er", "Eritrea", "Africa", "", ["bb0022", "bbddee", "229944"]],
	["ee", "Estonia", "Europe", "", ["1199ff", "000000", "ffffff"]],
	["sz", "Eswatini", "Africa", "Swaziland", ["4466bb", "aa1111", "ffdd00"]],
	["et", "Ethiopia", "Africa", "", ["228800", "ee2211", "ffcc22"]],
	["fk", "Falkland Islands", "Americas", "", ["002266", "cc1133", "ffffff"]],
	["fo", "Faroe Islands", "Europe", "", ["ffffff", "dd2222", "003399"]],
	["fj", "Fiji", "Oceania", "", ["66bbdd", "cc1133", "ffffff"]],
	["fi", "Finland", "Europe", "", ["ffffff", "003366", "6677aa"]],
	["fr", "France", "Europe", "", ["000099", "dd0011", "ffffff"]],
	["gf", "French Guiana", "Americas", "", ["000099", "dd0011", "ffffff"]],
	["pf", "French Polynesia", "Oceania", "", ["dd2211", "ffffff", "ee7700"]],
	["tf", "French Southern Territories", "Africa", "", ["002299", "ffffff", "ee2233"]],
	["ga", "Gabon", "Africa", "", ["339900", "ffee00", "0066bb"]],
	["gm", "Gambia", "Africa", "", ["000099", "ff0000", "009900"]],
	["ge", "Georgia", "Asia", "", ["ffffff", "ff0000", "ff6666"]],
	["de", "Germany", "Europe", "Deutschland", ["000000", "ff0000", "ffcc00"]],
	["gh", "Ghana", "Africa", "", ["cc1122", "006644", "ffcc11"]],
	["gi", "Gibraltar", "Europe", "", ["ffffff", "dd0011", "000000"]],
	["gr", "Greece", "Europe", "", ["1166aa", "ffffff"]],
	["gl", "Greenland", "Americas", "", ["cc1133", "ffffff", "eebbcc"]],
	["gd", "Grenada", "Americas", "", ["cc1122", "ffcc11", "007766"]],
	["gp", "Guadeloupe", "Americas", "", ["000099", "dd0011", "ffffff"]],
	["gu", "Guam", "Oceania", "", ["3355aa", "bb0022", "ccdddd"]],
	["gt", "Guatemala", "Americas", "", ["4499cc", "ffffff", "668844"]],
	["gg", "Guernsey", "Europe", "", ["ffffff", "ee1133", "ffdd11"]],
	["gn", "Guinea", "Africa", "", ["ff0000", "009900", "ffff00"]],
	["gw", "Guinea-Bissau", "Africa", "", ["ffcc11", "009944", "cc1122"]],
	["gy", "Guyana", "Americas", "", ["339900", "dd2211", "ffdd00"]],
	["ht", "Haiti", "Americas", "", ["002299", "cc1133", "ffffff"]],
	["hm", "Heard Island and McDonald Islands", "Antarctica", "", ["000088", "ffffff", "ff0000"]],
	["hn", "Honduras", "Americas", "", ["11bbdd", "ffffff", "bbeeee"]],
	["hk", "Hong Kong", "Asia", "HK", ["ee2233", "ffffff", "ee5566"]],
	["hu", "Hungary", "Europe", "", ["cc3311", "ffffff", "338800"]],
	["is", "Iceland", "Europe", "", ["003399", "dd2222", "ffffff"]],
	["in", "India", "Asia", "", ["ff9933", "118800", "ffffff"]],
	["id", "Indonesia", "Asia", "", ["ee0011", "ffffff"]],
	["ir", "Iran", "Asia", "", ["dd0000", "ffffff", "229944"]],
	["iq", "Iraq", "Asia", "", ["000000", "cc1122", "ffffff"]],
	["ie", "Ireland", "Europe", "Eire", ["009944", "ff7700", "ffffff"]],
	["im", "Isle of Man", "Europe", "", ["bb0000", "ffffff", "aaaaaa"]],
	["il", "Israel", "Asia", "", ["ffffff", "0033bb", "6688cc"]],
	["it", "Italy", "Europe", "", ["009944", "cc3333", "ffffff"]],
	["jm", "Jamaica", "Americas", "", ["ffcc00", "009900", "000000"]],
	["jp", "Japan", "Asia", "Nippon", ["ffffff", "bb0033", "dd7799"]],
	["je", "Jersey", "Europe", "", ["ffffff", "cc1133", "ffdd00"]],
	["jo", "Jordan", "Asia", "", ["ff0000", "009900", "000000"]],
	["kz", "Kazakhstan", "Asia", "", ["00aabb", "ffee33", "bbdd55"]],
	["ke", "Kenya", "Africa", "", ["000000", "006600", "bb0000"]],
	["ki", "Kiribati", "Oceania", "", ["ee4433", "005588", "ffffff"]],
	["xk", "Kosovo", "Europe", "", ["2244aa", "ccaa55", "ffffff"]],
	["kw", "Kuwait", "Asia", "", ["00dd44", "ee1133", "000000"]],
	["kg", "Kyrgyzstan", "Asia", "", ["ff0000", "ffff00", "ffbb00"]],
	["la", "Laos", "Asia", "Lao", ["cc1122", "002266", "ffffff"]],
	["lv", "Latvia", "Europe", "", ["992233", "ffffff"]],
	["lb", "Lebanon", "Asia", "", ["ee1122", "ffffff", "00aa55"]],
	["ls", "Lesotho", "Africa", "", ["ffffff", "009944", "002299"]],
	["lr", "Liberia", "Africa", "", ["cc0000", "ffffff", "000066"]],
	["ly", "Libya", "Africa", "", ["000000", "ee0011", "229944"]],
	["li", "Liechtenstein", "Europe", "", ["cc1122", "003377", "ffdd44"]],
	["lt", "Lithuania", "Europe", "", ["ffbb11", "006644", "bb2233"]],
	["lu", "Luxembourg", "Europe", "", ["ee2233", "ffffff", "0099dd"]],
	["mo", "Macau", "Asia", "Macao", ["007766", "ffffff", "bbdddd"]],
	["mg", "Madagascar", "Africa", "", ["ffffff", "ff4433", "007733"]],
	["mw", "Malawi", "Africa", "", ["ee1100", "228833", "000000"]],
	["my", "Malaysia", "Asia", "", ["cc0000", "ffffff", "000066"]],
	["mv", "Maldives", "Asia", "", ["cc1133", "007733", "ffffff"]],
	["ml", "Mali", "Africa", "", ["009900", "ff0000", "ffff00"]],
	["mt", "Malta", "Europe", "", ["cc1133", "ffffff", "bbbbbb"]],
	["mh", "Marshall Islands", "Oceania", "", ["3355aa", "ffffff", "ddaa55"]],
	["mq", "Martinique", "Americas", "", ["00aa55", "222222", "ee1122"]],
	["mr", "Mauritania", "Africa", "", ["006633", "cc2244", "ffcc00"]],
	["mu", "Mauritius", "Africa", "", ["ee2233", "112266", "ffcc00"]],
	["yt", "Mayotte", "Africa", "", ["000099", "dd0011", "ffffff"]],
	["mx", "Mexico", "Americas", "", ["006644", "cc1122", "ffffff"]],
	["fm", "Micronesia", "Oceania", "", ["6699dd", "ffffff", "bbccee"]],
	["md", "Moldova", "Europe", "", ["003399", "dd2211", "ffdd00"]],
	["mc", "Monaco", "Europe", "", ["ee1133", "ffffff"]],
	["mn", "Mongolia", "Asia", "", ["dd2233", "0066bb", "ffdd00"]],
	["me", "Montenegro", "Europe", "", ["cc0000", "ccaa33", "cc6622"]],
	["ms", "Montserrat", "Americas", "", ["002266", "cc1133", "00aabb"]],
	["ma", "Morocco", "Africa", "", ["bb2233", "006633", "774433"]],
	["mz", "Mozambique", "Africa", "", ["ffcc00", "009900", "ff0000"]],
	["mm", "Myanmar", "Asia", "Burma", ["ffcc00", "ee2233", "33aa33"]],
	["na", "Namibia", "Africa", "", ["cc0000", "339900", "3366aa"]],
	["nr", "Nauru", "Oceania", "", ["002277", "ffaa11", "ffffff"]],
	["np", "Nepal", "Asia", "", ["cc0000", "000066", "ffffff"]],
	["nl", "Netherlands", "Europe", "Holland", ["aa2222", "ffffff", "224488"]],
	["nc", "New Caledonia", "Oceania", "", ["0033aa", "009944", "ffee00"]],
	["nz", "New Zealand", "Oceania", "", ["002277", "cc1133", "ffffff"]],
	["ni", "Nicaragua", "Americas", "", ["0066cc", "ffffff", "eeeebb"]],
	["ne", "Niger", "Africa", "", ["dd5500", "11aa33", "ffffff"]],
	["ng", "Nigeria", "Africa", "", ["008855", "ffffff"]],
	["nu", "Niue", "Oceania", "", ["ffdd00", "ffffff", "cc1133"]],
	["nf", "Norfolk Island", "Oceania", "", ["118800", "ffffff", "88bb77"]],
	["kp", "North Korea", "Asia", "Korea DPRK", ["cc0000", "445599", "ffffff"]],
	["mk", "North Macedonia", "Europe", "Macedonia", ["cc0000", "ffee00", "dd4400"]],
	["gb-nir", "Northern Ireland", "Europe", "UK Ulster", ["ffffff", "cc0000", "bbbbbb"]],
	["mp", "Northern Mariana Islands", "Oceania", "", ["0077bb", "ffffff", "888888"]],
	["no", "Norway", "Europe", "", ["ee2233", "002266", "ffffff"]],
	["om", "Oman", "Asia", "", ["ee3322", "008822", "ffffff"]],
	["pk", "Pakistan", "Asia", "", ["115511", "ffffff", "ccddcc"]],
	["pw", "Palau", "Oceania", "", ["44aadd", "ffdd00", "bbcc55"]],
	["ps", "Palestine", "Asia", "", ["000000", "009900", "ff0000"]],
	["pa", "Panama", "Americas", "", ["ffffff", "0000aa", "dd0000"]],
	["pg", "Papua New Guinea", "Oceania", "", ["000000", "ff0000", "ffcc00"]],
	["py", "Paraguay", "Americas", "", ["0033aa", "dd3322", "ffffff"]],
	["pe", "Peru", "Americas", "", ["dd1122", "ffffff"]],
	["ph", "Philippines", "Asia", "Pilipinas Pinas", ["0033aa", "cc1122", "ffffff"]],
	["pn", "Pitcairn", "Oceania", "", ["002277", "cc1133", "ffffff"]],
	["pl", "Poland", "Europe", "", ["ffffff", "dd1144"]],
	["pt", "Portugal", "Europe", "", ["ff0000", "006600", "ffffff"]],
	["pr", "Puerto Rico", "Americas", "", ["ee0000", "0055ee", "ffffff"]],
	["qa", "Qatar", "Asia", "", ["882244", "ffffff", "ccaaaa"]],
	["cg", "Republic of the Congo", "Africa", "Congo Brazzaville", ["ffff00", "00cc00", "ff0000"]],
	["ro", "Romania", "Europe", "", ["003399", "dd2211", "ffdd00"]],
	["ru", "Russia", "Europe", "Russian Federation", ["ffffff", "0033aa", "dd3322"]],
	["rw", "Rwanda", "Africa", "", ["0099dd", "226644", "ffcc00"]],
	["re", "Réunion", "Africa", "Reunion", ["000099", "dd0011", "ffffff"]],
	["bl", "Saint Barthélemy", "Americas", "Saint Barthelemy St Barts", ["000099", "dd0011", "ffffff"]],
	["sh", "Saint Helena", "Africa", "", ["cc1133", "ffffff", "002266"]],
	["kn", "Saint Kitts and Nevis", "Americas", "", ["000000", "cc0000", "339900"]],
	["lc", "Saint Lucia", "Americas", "", ["66ccff", "ffcc00", "000000"]],
	["mf", "Saint Martin", "Americas", "", ["000099", "dd0011", "ffffff"]],
	["pm", "Saint Pierre and Miquelon", "Americas", "", ["000099", "dd0011", "ffffff"]],
	["vc", "Saint Vincent and the Grenadines", "Americas", "", ["eeee00", "119900", "0055aa"]],
	["ws", "Samoa", "Oceania", "", ["cc1122", "003377", "ffffff"]],
	["sm", "San Marino", "Europe", "", ["ffffff", "11bbee", "66ccff"]],
	["st", "Sao Tome and Principe", "Africa", "", ["11aa33", "ffcc00", "cc1133"]],
	["sa", "Saudi Arabia", "Asia", "KSA", ["115533", "ffffff", "669977"]],
	["gb-sct", "Scotland", "Europe", "UK", ["0066bb", "ffffff", "77aadd"]],
	["sn", "Senegal", "Africa", "", ["117722", "bb0000", "ffff00"]],
	["rs", "Serbia", "Europe", "", ["ffffff", "cc3344", "114477"]],
	["sc", "Seychelles", "Africa", "", ["dd2222", "004488", "007733"]],
	["sl", "Sierra Leone", "Africa", "", ["00cc00", "ffffff", "0000cc"]],
	["sg", "Singapore", "Asia", "", ["ffffff", "dd0000", "ee4444"]],
	["sx", "Sint Maarten", "Americas", "", ["002299", "ee2233", "ffffff"]],
	["sk", "Slovakia", "Europe", "", ["ee2222", "ffffff", "1155aa"]],
	["si", "Slovenia", "Europe", "", ["dd0000", "0000bb", "ffffff"]],
	["sb", "Solomon Islands", "Oceania", "", ["0000dd", "006600", "ffcc00"]],
	["so", "Somalia", "Africa", "", ["44aaff", "ffffff", "bbddff"]],
	["za", "South Africa", "Africa", "", ["007744", "001188", "dd3333"]],
	["gs", "South Georgia", "Antarctica", "", ["000066", "cc1133", "ffffff"]],
	["kr", "South Korea", "Asia", "Korea", ["ffffff", "004499", "cc3333"]],
	["ss", "South Sudan", "Africa", "", ["1144aa", "008833", "000000"]],
	["es", "Spain", "Europe", "Espana", ["aa1122", "eebb00", "cccccc"]],
	["lk", "Sri Lanka", "Asia", "", ["882222", "ffbb00", "005544"]],
	["sd", "Sudan", "Africa", "", ["ff0000", "000000", "009900"]],
	["sr", "Suriname", "Americas", "", ["337744", "bb1133", "ffffff"]],
	["sj", "Svalbard and Jan Mayen", "Europe", "", ["ee3333", "002266", "ffffff"]],
	["se", "Sweden", "Europe", "", ["005599", "ffcc00", "447766"]],
	["ch", "Switzerland", "Europe", "", ["ff0000", "ffffff", "ff7777"]],
	["sy", "Syria", "Asia", "", ["cc1122", "000000", "ffffff"]],
	["tw", "Taiwan", "Asia", "Chinese Taipei", ["ff0000", "000099", "ffffff"]],
	["tj", "Tajikistan", "Asia", "", ["ffffff", "006600", "cc0000"]],
	["tz", "Tanzania", "Africa", "", ["000000", "009900", "0099ff"]],
	["th", "Thailand", "Asia", "", ["aa1133", "eeeeff", "332244"]],
	["tl", "Timor-Leste", "Asia", "East Timor", ["cc0011", "000000", "ffbb11"]],
	["tg", "Togo", "Africa", "", ["118800", "ffdd00", "dd0000"]],
	["tk", "Tokelau", "Oceania", "", ["002277", "ffcc00", "777744"]],
	["to", "Tonga", "Oceania", "", ["bb0000", "ffffff"]],
	["tt", "Trinidad and Tobago", "Americas", "", ["dd0000", "000000", "ffffff"]],
	["tn", "Tunisia", "Africa", "", ["ee0011", "ffffff", "ffcccc"]],
	["tm", "Turkmenistan", "Asia", "", ["008844", "cc2233", "cc7733"]],
	["tc", "Turks and Caicos Islands", "Americas", "", ["002266", "cc1133", "ffffff"]],
	["tv", "Tuvalu", "Oceania", "", ["0099cc", "cc1133", "ffffff"]],
	["tr", "Türkiye", "Asia", "Turkey Turkiye", ["dd1111", "ffffff", "eeaaaa"]],
	["um", "U.S. Minor Outlying Islands", "Americas", "", ["ffffff", "bb4444", "113355"]],
	["vi", "U.S. Virgin Islands", "Americas", "", ["ffffff", "eecc44", "112266"]],
	["ug", "Uganda", "Africa", "", ["ffee00", "000000", "dd3300"]],
	["ua", "Ukraine", "Europe", "", ["0055bb", "ffdd00"]],
	["ae", "United Arab Emirates", "Asia", "UAE Emirates", ["ff0000", "007733", "ffffff"]],
	["gb", "United Kingdom", "Europe", "UK Britain Great Britain", ["cc1133", "ffffff", "002266"]],
	["us", "United States", "Americas", "USA America", ["ffffff", "bb4444", "113355"]],
	["uy", "Uruguay", "Americas", "", ["ffffff", "0033aa", "bb9911"]],
	["uz", "Uzbekistan", "Asia", "", ["22bb33", "ffffff", "0099bb"]],
	["vu", "Vanuatu", "Oceania", "", ["cc1133", "009944", "000000"]],
	["va", "Vatican City", "Europe", "Holy See", ["ffdd00", "ffffff", "bbbbbb"]],
	["ve", "Venezuela", "Americas", "", ["cc1133", "ffcc00", "002277"]],
	["vn", "Vietnam", "Asia", "", ["dd2222", "ffff00", "ee9911"]],
	["gb-wls", "Wales", "Europe", "UK Cymru", ["00aa33", "ffffff", "cc1133"]],
	["wf", "Wallis and Futuna", "Oceania", "", ["000099", "dd0011", "ffffff"]],
	["eh", "Western Sahara", "Africa", "", ["cc1122", "000000", "007744"]],
	["ye", "Yemen", "Asia", "", ["ee0000", "ffffff", "000000"]],
	["zm", "Zambia", "Africa", "", ["118800", "ee7700", "000000"]],
	["zw", "Zimbabwe", "Africa", "", ["006600", "ffcc00", "ffffff"]],
]

static var _index: Dictionary = {}  # code -> row
static var _images: Dictionary = {}  # code -> Image


static func has(code: String) -> bool:
	return _rows().has(code)


static func name_of(code: String) -> String:
	return str(_rows().get(code, ["", code])[1])


static func region_of(code: String) -> String:
	return str(_rows().get(code, ["", "", ""])[2])


static func aliases_of(code: String) -> String:
	return str(_rows().get(code, ["", "", "", ""])[3])


## The flag's three main colours (for swatches while its picture loads).
static func colors_of(code: String) -> Array:
	var row: Array = _rows().get(code, [])
	var colors: Array = []
	if row.size() > 4:
		for hex: String in row[4]:
			colors.append(Color(hex))
	return colors


## Whether a country's flag is still offered (see NOT_SOLD).
static func is_sold(code: String) -> bool:
	return not NOT_SOLD.has(code)


## Codes in picker order: the featured ones, then everyone by name.
static func codes() -> Array:
	var list: Array = FEATURED.duplicate()
	for row: Array in LIST:
		if not row[0] in list:
			list.append(row[0])
	return list


## Codes whose name, alias, region or code contain `query` (case-insensitive), in picker order.
static func search(query: String) -> Array:
	var q := query.strip_edges().to_lower()
	if q == "":
		return codes()
	return codes().filter(func(code: String) -> bool:
		var row: Array = _rows()[code]
		return code == q or str(row[1]).to_lower().contains(q) or str(row[3]).to_lower().contains(q) \
			or str(row[2]).to_lower().begins_with(q))


## The flag as an Image (RGBA, 256 px wide, mostly 4:3), or null for an unknown code.
static func image(code: String) -> Image:
	if not has(code):
		return null
	if not _images.has(code):
		var tex: Variant = load(DIR + code + ".webp")
		var img: Image = (tex as Texture2D).get_image() if tex is Texture2D else null
		if img != null:
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
		_images[code] = img
	return _images[code]


static func texture(code: String) -> Texture2D:
	return load(DIR + code + ".webp") if has(code) else null


static func _rows() -> Dictionary:
	if _index.is_empty():
		for row: Array in LIST:
			_index[row[0]] = row
	return _index

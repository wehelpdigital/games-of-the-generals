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

## [code, name, region, search aliases], sorted by name.
const LIST := [
	["af", "Afghanistan", "Asia", ""],
	["ax", "Aland Islands", "Europe", "Aland"],
	["al", "Albania", "Europe", ""],
	["dz", "Algeria", "Africa", ""],
	["as", "American Samoa", "Oceania", ""],
	["ad", "Andorra", "Europe", ""],
	["ao", "Angola", "Africa", ""],
	["ai", "Anguilla", "Americas", ""],
	["aq", "Antarctica", "Antarctica", ""],
	["ag", "Antigua and Barbuda", "Americas", ""],
	["ar", "Argentina", "Americas", ""],
	["am", "Armenia", "Asia", ""],
	["aw", "Aruba", "Americas", ""],
	["au", "Australia", "Oceania", ""],
	["at", "Austria", "Europe", ""],
	["az", "Azerbaijan", "Asia", ""],
	["bs", "Bahamas", "Americas", ""],
	["bh", "Bahrain", "Asia", ""],
	["bd", "Bangladesh", "Asia", ""],
	["bb", "Barbados", "Americas", ""],
	["by", "Belarus", "Europe", ""],
	["be", "Belgium", "Europe", ""],
	["bz", "Belize", "Americas", ""],
	["bj", "Benin", "Africa", ""],
	["bm", "Bermuda", "Americas", ""],
	["bt", "Bhutan", "Asia", ""],
	["bo", "Bolivia", "Americas", "Bolivia"],
	["ba", "Bosnia and Herzegovina", "Europe", ""],
	["bw", "Botswana", "Africa", ""],
	["bv", "Bouvet Island", "Antarctica", ""],
	["br", "Brazil", "Americas", ""],
	["io", "British Indian Ocean Territory", "Asia", ""],
	["vg", "British Virgin Islands", "Americas", ""],
	["bn", "Brunei", "Asia", ""],
	["bg", "Bulgaria", "Europe", ""],
	["bf", "Burkina Faso", "Africa", ""],
	["bi", "Burundi", "Africa", ""],
	["cv", "Cabo Verde", "Africa", "Cape Verde"],
	["kh", "Cambodia", "Asia", ""],
	["cm", "Cameroon", "Africa", ""],
	["ca", "Canada", "Americas", ""],
	["bq", "Caribbean Netherlands", "Americas", ""],
	["ky", "Cayman Islands", "Americas", ""],
	["cf", "Central African Republic", "Africa", ""],
	["td", "Chad", "Africa", ""],
	["cl", "Chile", "Americas", ""],
	["cn", "China", "Asia", ""],
	["cx", "Christmas Island", "Asia", ""],
	["cc", "Cocos Islands", "Asia", ""],
	["co", "Colombia", "Americas", ""],
	["km", "Comoros", "Africa", ""],
	["ck", "Cook Islands", "Oceania", ""],
	["cr", "Costa Rica", "Americas", ""],
	["hr", "Croatia", "Europe", ""],
	["cu", "Cuba", "Americas", ""],
	["cw", "Curaçao", "Americas", "Curacao"],
	["cy", "Cyprus", "Europe", ""],
	["cz", "Czechia", "Europe", "Czech Republic"],
	["ci", "Côte d'Ivoire", "Africa", "Ivory Coast Cote"],
	["cd", "Democratic Republic of the Congo", "Africa", "DRC Congo Kinshasa"],
	["dk", "Denmark", "Europe", ""],
	["dj", "Djibouti", "Africa", ""],
	["dm", "Dominica", "Americas", ""],
	["do", "Dominican Republic", "Americas", ""],
	["ec", "Ecuador", "Americas", ""],
	["eg", "Egypt", "Africa", ""],
	["sv", "El Salvador", "Americas", ""],
	["gb-eng", "England", "Europe", "UK"],
	["gq", "Equatorial Guinea", "Africa", ""],
	["er", "Eritrea", "Africa", ""],
	["ee", "Estonia", "Europe", ""],
	["sz", "Eswatini", "Africa", "Swaziland"],
	["et", "Ethiopia", "Africa", ""],
	["fk", "Falkland Islands", "Americas", ""],
	["fo", "Faroe Islands", "Europe", ""],
	["fj", "Fiji", "Oceania", ""],
	["fi", "Finland", "Europe", ""],
	["fr", "France", "Europe", ""],
	["gf", "French Guiana", "Americas", ""],
	["pf", "French Polynesia", "Oceania", ""],
	["tf", "French Southern Territories", "Africa", ""],
	["ga", "Gabon", "Africa", ""],
	["gm", "Gambia", "Africa", ""],
	["ge", "Georgia", "Asia", ""],
	["de", "Germany", "Europe", "Deutschland"],
	["gh", "Ghana", "Africa", ""],
	["gi", "Gibraltar", "Europe", ""],
	["gr", "Greece", "Europe", ""],
	["gl", "Greenland", "Americas", ""],
	["gd", "Grenada", "Americas", ""],
	["gp", "Guadeloupe", "Americas", ""],
	["gu", "Guam", "Oceania", ""],
	["gt", "Guatemala", "Americas", ""],
	["gg", "Guernsey", "Europe", ""],
	["gn", "Guinea", "Africa", ""],
	["gw", "Guinea-Bissau", "Africa", ""],
	["gy", "Guyana", "Americas", ""],
	["ht", "Haiti", "Americas", ""],
	["hm", "Heard Island and McDonald Islands", "Antarctica", ""],
	["hn", "Honduras", "Americas", ""],
	["hk", "Hong Kong", "Asia", "HK"],
	["hu", "Hungary", "Europe", ""],
	["is", "Iceland", "Europe", ""],
	["in", "India", "Asia", ""],
	["id", "Indonesia", "Asia", ""],
	["ir", "Iran", "Asia", ""],
	["iq", "Iraq", "Asia", ""],
	["ie", "Ireland", "Europe", "Eire"],
	["im", "Isle of Man", "Europe", ""],
	["il", "Israel", "Asia", ""],
	["it", "Italy", "Europe", ""],
	["jm", "Jamaica", "Americas", ""],
	["jp", "Japan", "Asia", "Nippon"],
	["je", "Jersey", "Europe", ""],
	["jo", "Jordan", "Asia", ""],
	["kz", "Kazakhstan", "Asia", ""],
	["ke", "Kenya", "Africa", ""],
	["ki", "Kiribati", "Oceania", ""],
	["xk", "Kosovo", "Europe", ""],
	["kw", "Kuwait", "Asia", ""],
	["kg", "Kyrgyzstan", "Asia", ""],
	["la", "Laos", "Asia", "Lao"],
	["lv", "Latvia", "Europe", ""],
	["lb", "Lebanon", "Asia", ""],
	["ls", "Lesotho", "Africa", ""],
	["lr", "Liberia", "Africa", ""],
	["ly", "Libya", "Africa", ""],
	["li", "Liechtenstein", "Europe", ""],
	["lt", "Lithuania", "Europe", ""],
	["lu", "Luxembourg", "Europe", ""],
	["mo", "Macau", "Asia", "Macao"],
	["mg", "Madagascar", "Africa", ""],
	["mw", "Malawi", "Africa", ""],
	["my", "Malaysia", "Asia", ""],
	["mv", "Maldives", "Asia", ""],
	["ml", "Mali", "Africa", ""],
	["mt", "Malta", "Europe", ""],
	["mh", "Marshall Islands", "Oceania", ""],
	["mq", "Martinique", "Americas", ""],
	["mr", "Mauritania", "Africa", ""],
	["mu", "Mauritius", "Africa", ""],
	["yt", "Mayotte", "Africa", ""],
	["mx", "Mexico", "Americas", ""],
	["fm", "Micronesia", "Oceania", ""],
	["md", "Moldova", "Europe", ""],
	["mc", "Monaco", "Europe", ""],
	["mn", "Mongolia", "Asia", ""],
	["me", "Montenegro", "Europe", ""],
	["ms", "Montserrat", "Americas", ""],
	["ma", "Morocco", "Africa", ""],
	["mz", "Mozambique", "Africa", ""],
	["mm", "Myanmar", "Asia", "Burma"],
	["na", "Namibia", "Africa", ""],
	["nr", "Nauru", "Oceania", ""],
	["np", "Nepal", "Asia", ""],
	["nl", "Netherlands", "Europe", "Holland"],
	["nc", "New Caledonia", "Oceania", ""],
	["nz", "New Zealand", "Oceania", ""],
	["ni", "Nicaragua", "Americas", ""],
	["ne", "Niger", "Africa", ""],
	["ng", "Nigeria", "Africa", ""],
	["nu", "Niue", "Oceania", ""],
	["nf", "Norfolk Island", "Oceania", ""],
	["kp", "North Korea", "Asia", "Korea DPRK"],
	["mk", "North Macedonia", "Europe", "Macedonia"],
	["gb-nir", "Northern Ireland", "Europe", "UK Ulster"],
	["mp", "Northern Mariana Islands", "Oceania", ""],
	["no", "Norway", "Europe", ""],
	["om", "Oman", "Asia", ""],
	["pk", "Pakistan", "Asia", ""],
	["pw", "Palau", "Oceania", ""],
	["ps", "Palestine", "Asia", ""],
	["pa", "Panama", "Americas", ""],
	["pg", "Papua New Guinea", "Oceania", ""],
	["py", "Paraguay", "Americas", ""],
	["pe", "Peru", "Americas", ""],
	["ph", "Philippines", "Asia", "Pilipinas Pinas"],
	["pn", "Pitcairn", "Oceania", ""],
	["pl", "Poland", "Europe", ""],
	["pt", "Portugal", "Europe", ""],
	["pr", "Puerto Rico", "Americas", ""],
	["qa", "Qatar", "Asia", ""],
	["cg", "Republic of the Congo", "Africa", "Congo Brazzaville"],
	["ro", "Romania", "Europe", ""],
	["ru", "Russia", "Europe", "Russian Federation"],
	["rw", "Rwanda", "Africa", ""],
	["re", "Réunion", "Africa", "Reunion"],
	["bl", "Saint Barthélemy", "Americas", "Saint Barthelemy St Barts"],
	["sh", "Saint Helena", "Africa", ""],
	["kn", "Saint Kitts and Nevis", "Americas", ""],
	["lc", "Saint Lucia", "Americas", ""],
	["mf", "Saint Martin", "Americas", ""],
	["pm", "Saint Pierre and Miquelon", "Americas", ""],
	["vc", "Saint Vincent and the Grenadines", "Americas", ""],
	["ws", "Samoa", "Oceania", ""],
	["sm", "San Marino", "Europe", ""],
	["st", "Sao Tome and Principe", "Africa", ""],
	["sa", "Saudi Arabia", "Asia", "KSA"],
	["gb-sct", "Scotland", "Europe", "UK"],
	["sn", "Senegal", "Africa", ""],
	["rs", "Serbia", "Europe", ""],
	["sc", "Seychelles", "Africa", ""],
	["sl", "Sierra Leone", "Africa", ""],
	["sg", "Singapore", "Asia", ""],
	["sx", "Sint Maarten", "Americas", ""],
	["sk", "Slovakia", "Europe", ""],
	["si", "Slovenia", "Europe", ""],
	["sb", "Solomon Islands", "Oceania", ""],
	["so", "Somalia", "Africa", ""],
	["za", "South Africa", "Africa", ""],
	["gs", "South Georgia", "Antarctica", ""],
	["kr", "South Korea", "Asia", "Korea"],
	["ss", "South Sudan", "Africa", ""],
	["es", "Spain", "Europe", "Espana"],
	["lk", "Sri Lanka", "Asia", ""],
	["sd", "Sudan", "Africa", ""],
	["sr", "Suriname", "Americas", ""],
	["sj", "Svalbard and Jan Mayen", "Europe", ""],
	["se", "Sweden", "Europe", ""],
	["ch", "Switzerland", "Europe", ""],
	["sy", "Syria", "Asia", ""],
	["tw", "Taiwan", "Asia", "Chinese Taipei"],
	["tj", "Tajikistan", "Asia", ""],
	["tz", "Tanzania", "Africa", ""],
	["th", "Thailand", "Asia", ""],
	["tl", "Timor-Leste", "Asia", "East Timor"],
	["tg", "Togo", "Africa", ""],
	["tk", "Tokelau", "Oceania", ""],
	["to", "Tonga", "Oceania", ""],
	["tt", "Trinidad and Tobago", "Americas", ""],
	["tn", "Tunisia", "Africa", ""],
	["tm", "Turkmenistan", "Asia", ""],
	["tc", "Turks and Caicos Islands", "Americas", ""],
	["tv", "Tuvalu", "Oceania", ""],
	["tr", "Türkiye", "Asia", "Turkey Turkiye"],
	["um", "U.S. Minor Outlying Islands", "Americas", ""],
	["vi", "U.S. Virgin Islands", "Americas", ""],
	["ug", "Uganda", "Africa", ""],
	["ua", "Ukraine", "Europe", ""],
	["ae", "United Arab Emirates", "Asia", "UAE Emirates"],
	["gb", "United Kingdom", "Europe", "UK Britain Great Britain"],
	["us", "United States", "Americas", "USA America"],
	["uy", "Uruguay", "Americas", ""],
	["uz", "Uzbekistan", "Asia", ""],
	["vu", "Vanuatu", "Oceania", ""],
	["va", "Vatican City", "Europe", "Holy See"],
	["ve", "Venezuela", "Americas", ""],
	["vn", "Vietnam", "Asia", ""],
	["gb-wls", "Wales", "Europe", "UK Cymru"],
	["wf", "Wallis and Futuna", "Oceania", ""],
	["eh", "Western Sahara", "Africa", ""],
	["ye", "Yemen", "Asia", ""],
	["zm", "Zambia", "Africa", ""],
	["zw", "Zimbabwe", "Africa", ""],
]

static var _index: Dictionary = {}  # code -> row
static var _images: Dictionary = {}  # code -> Image


static func has(code: String) -> bool:
	return _rows().has(code)


static func name_of(code: String) -> String:
	return str(_rows().get(code, ["", code])[1])


static func region_of(code: String) -> String:
	return str(_rows().get(code, ["", "", ""])[2])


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

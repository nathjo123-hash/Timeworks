class_name Wardrobe
extends RefCounted
## Who wears what: a face, build and hair picked from the name so they never change, clothes from the age,
## and something on top that shows the job. Townsfolk builds the body from it.

## What villagers wear in each age (index 0 = Stone Age).
const OUTFITS := ["furs", "tunic", "tunic", "medieval", "medieval", "workwear", "workwear", "modern", "future"]
const LEATHER := Color(0.4, 0.27, 0.17)
const LINEN := Color(0.86, 0.81, 0.7)


static func outfit_for(age: int) -> String:
	return OUTFITS[clampi(age, 1, OUTFITS.size()) - 1]


static func style(key: String, dye: Color, age := 2, job := "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var skins := [Color(0.9, 0.72, 0.57), Color(0.8, 0.58, 0.42), Color(0.66, 0.46, 0.32), Color(0.5, 0.34, 0.23), Color(0.38, 0.25, 0.17)]
	var hairs := [Color(0.1, 0.07, 0.05), Color(0.28, 0.17, 0.08), Color(0.5, 0.32, 0.14), Color(0.72, 0.56, 0.32), Color(0.55, 0.55, 0.55)]
	var skin: Color = skins[rng.randi_range(0, skins.size() - 1)]
	var styles := ["short", "short", "long", "long", "bald"]
	var grey := rng.randi_range(0, hairs.size() - 1)
	var st := {
		"skin": skin,
		"hair": hairs[grey],
		"hair_style": styles[rng.randi_range(0, styles.size() - 1)],
		"beard": rng.randf() < 0.35,
		"hands": skin,
		"folk": true,
		"old": grey == hairs.size() - 1,
	}
	var pick := rng.randf()   # drawn last, so faces stay the same as before outfits existed
	var woman: bool = st["hair_style"] == "long" and not st["beard"]
	st["woman"] = woman
	st["eyes"] = [Color(0.25, 0.15, 0.08), Color(0.2, 0.36, 0.5), Color(0.26, 0.4, 0.24)][rng.randi_range(0, 2)]
	st["build"] = rng.randf_range(0.9, 1.12)
	st["tall"] = rng.randf_range(0.93, 1.05) * (0.96 if woman else 1.0)
	if woman and rng.randf() < 0.4:
		st["hair_style"] = "ponytail" if rng.randf() < 0.5 else "bun"
	var outfit := outfit_for(age)
	st["outfit"] = outfit
	var more := rng.randf()
	var extra := rng.randf()
	var third := int(pick * 3.0) % 3
	if st["beard"]:
		st["beard_style"] = ["beard", "stubble", "long", "beard"][int(extra * 4.0) % 4]
	match outfit:
		"furs":
			var hide: Color = [Color(0.55, 0.4, 0.25), Color(0.42, 0.3, 0.2), Color(0.64, 0.52, 0.36)][third]
			st.merge({"top": hide, "skirt": hide.darkened(0.12), "hem": 0.22 if woman else 0.02, "legs": skin, "boots": hide.darkened(0.3), "belt": Color(0.36, 0.25, 0.15), "arms": "bare",
				"foot": "wraps", "shawl": more < 0.55, "paint": more > 0.6, "hat": "band" if extra < 0.3 else "", "hat_colour": Color(0.5, 0.2, 0.14), "accent": hide.lightened(0.25)})
		"tunic":
			st.merge({"top": dye, "skirt": dye.darkened(0.08), "hem": 0.62 if woman else 0.06, "legs": skin, "boots": Color(0.45, 0.32, 0.2), "belt": LEATHER, "arms": "short", "foot": "sandals",
				"sash": more < 0.4, "cloak": more > 0.7, "cloak_colour": [Color(0.55, 0.2, 0.15), Color(0.3, 0.34, 0.24), Color(0.5, 0.42, 0.3)][third], "accent": Color(0.9, 0.78, 0.5), "hat": "band" if extra < 0.25 else "", "hat_colour": Color(0.88, 0.7, 0.36)})
		"medieval":
			var hose: Color = [Color(0.33, 0.25, 0.18), Color(0.24, 0.29, 0.22), Color(0.38, 0.22, 0.18)][third]
			st.merge({"top": dye, "legs": hose, "boots": Color(0.33, 0.22, 0.14), "belt": LEATHER.darkened(0.2), "accent": LINEN, "foot": "boots"})
			if woman:
				st.merge({"skirt": dye.darkened(0.1), "hem": 1.0, "apron": more < 0.5, "arms": "puff", "sleeve": LINEN, "bodice": dye.darkened(0.35), "hat": "kerchief" if extra < 0.35 else "", "hat_colour": LINEN})
			else:
				st.merge({"skirt": dye, "hem": 0.14, "arms": "long", "sleeve": dye.darkened(0.14), "hood": more < 0.4, "vest": LEATHER if more > 0.72 else Color.TRANSPARENT, "hat": "felt" if extra < 0.3 else "", "hat_colour": hose.lightened(0.08), "beltbag": true})
		"workwear":
			st.merge({"top": LINEN, "vest": dye.darkened(0.42), "arms": "rolled" if more < 0.55 else "long", "sleeve": LINEN, "legs": [Color(0.27, 0.25, 0.24), Color(0.33, 0.28, 0.22), Color(0.22, 0.25, 0.31)][third], "boots": Color(0.17, 0.12, 0.09),
				"belt": Color(0.2, 0.14, 0.1), "hat": "cap", "hat_colour": [Color(0.3, 0.27, 0.24), Color(0.36, 0.31, 0.24), Color(0.22, 0.24, 0.29)][third], "accent": LINEN, "scarf": more < 0.4, "scarf_colour": Color(0.62, 0.16, 0.14), "foot": "work", "buttons": true})
			if woman:
				st.merge({"skirt": dye.darkened(0.48), "hem": 1.0, "apron": more > 0.6, "hat": "cap" if extra < 0.65 else "bonnet", "shoulders": dye.darkened(0.2) if more < 0.5 else Color.TRANSPARENT}, true)
		"modern":
			var trousers: Color = [Color(0.24, 0.34, 0.54), Color(0.18, 0.19, 0.23), Color(0.52, 0.44, 0.32)][third]
			st.merge({"top": dye.lightened(0.12), "legs": trousers, "boots": [Color(0.88, 0.88, 0.87), Color(0.2, 0.2, 0.23), Color(0.7, 0.2, 0.18)][int(extra * 3.0) % 3], "belt": Color(0.2, 0.15, 0.12), "accent": Color(0.93, 0.93, 0.92), "arms": "short", "foot": "trainers", "jeans": true})
			if more < 0.3:
				st.merge({"jacket": dye.darkened(0.42), "arms": "long", "sleeve": dye.darkened(0.42), "top": Color(0.88, 0.87, 0.84)}, true)
			elif more < 0.55:
				st.merge({"hoodie": true, "arms": "long", "sleeve": dye.lightened(0.12)}, true)
			elif more < 0.75:
				st["stripes"] = dye.darkened(0.4)
			elif woman:
				st.merge({"skirt": dye.lightened(0.12), "hem": 0.45, "legs": skin}, true)
			if extra < 0.2:
				st["glasses"] = true
			elif extra > 0.75:
				st.merge({"hat": "baseball" if extra > 0.87 else "beanie", "hat_colour": dye.darkened(0.3)}, true)
		"future":
			var shell := Color(0.84, 0.86, 0.9) if more < 0.6 else Color(0.22, 0.25, 0.32)
			st.merge({"top": shell, "sleeve": shell, "legs": shell.darkened(0.25), "boots": Color(0.3, 0.33, 0.4), "belt": Color(0.3, 0.33, 0.4), "arms": "long", "foot": "space", "accent": dye.darkened(0.1), "neon": Color.from_hsv(dye.h, 0.45, 1.0), "glasses": extra < 0.2})
	_job(st, job, clampi(age, 1, 9), woman, dye)
	if st["hair_style"] == "bun" and not st.get("hat", "") in ["", "band", "wreath", "goggles"]:
		st["hair_style"] = "short"     # pinned up out of the way
	return st


## Puts something on over the clothes that says what they do.
static func _job(st: Dictionary, job: String, age: int, woman: bool, dye: Color) -> void:
	st["job"] = job
	var set_ := func(d: Dictionary) -> void: st.merge(d, true)
	match job:
		"gatherer":
			set_.call({"cloak": false, "back": "basket" if age < 8 else "rucksack"})
		"woodcutter":
			set_.call({"gloves": LEATHER, "vest": Color(0.36, 0.24, 0.15) if age < 6 else Color(0.62, 0.18, 0.14), "jacket": Color.TRANSPARENT, "sash": false, "apron": false})
			if age >= 8:
				set_.call({"hat": "beanie", "hat_colour": Color(0.25, 0.3, 0.22)})
		"fisher":
			set_.call({"creel": true, "sash": false, "hat": "band" if age < 3 else "bucket", "hat_colour": Color(0.45, 0.48, 0.38)})
			if age >= 6:
				set_.call({"vest": Color(0.5, 0.52, 0.4), "buttons": false})
		"farmer":
			set_.call({"hat": "straw" if age > 1 else st.get("hat", ""), "scarf": age >= 4, "scarf_colour": dye.darkened(0.25), "hood": false})
			if age in [6, 7, 8]:
				set_.call({"overalls": Color(0.27, 0.36, 0.52), "legs": Color(0.27, 0.36, 0.52), "vest": Color.TRANSPARENT, "jacket": Color.TRANSPARENT, "hoodie": false, "stripes": dye.darkened(0.4)})
				if st.get("hem", 0.0) > 0.0:
					st.erase("skirt")
					st.erase("hem")
		"cook":
			set_.call({"apron": false, "bib": Color(0.93, 0.92, 0.88) if age >= 3 else Color(0.6, 0.46, 0.3), "hat": "kerchief" if age < 6 else "chef", "hat_colour": Color(0.95, 0.95, 0.93), "jacket": Color.TRANSPARENT, "cloak": false, "sash": false, "hood": false})
		"scholar":
			set_.call({"glasses": age >= 6, "satchel": true, "cloak": false, "apron": false})
			if age == 1:
				set_.call({"hat": "wreath", "hat_colour": Color(0.36, 0.5, 0.22), "paint": false})
			elif age < 6:
				set_.call({"hem": 1.0, "skirt": dye.darkened(0.3), "top": dye.darkened(0.3), "arms": "wide", "sleeve": dye.darkened(0.3), "sash": true, "vest": Color.TRANSPARENT, "bodice": Color.TRANSPARENT, "hood": false, "accent": Color(0.88, 0.74, 0.42), "hat": "felt" if age >= 4 else ""})
			else:
				set_.call({"coat": Color(0.93, 0.93, 0.92) if age >= 7 else Color(0.24, 0.22, 0.24), "jacket": Color.TRANSPARENT, "hoodie": false, "arms": "long", "sleeve": Color(0.93, 0.93, 0.92) if age >= 7 else Color(0.24, 0.22, 0.24), "hat": "" if age >= 7 else "bowler", "hat_colour": Color(0.12, 0.11, 0.12)})
		"smith":
			set_.call({"apron": false, "bib": Color(0.33, 0.21, 0.13), "gloves": Color(0.28, 0.19, 0.12), "arms": "rolled" if age >= 4 else st.get("arms", "bare"), "cloak": false, "sash": false, "hood": false, "vest": Color.TRANSPARENT, "jacket": Color.TRANSPARENT, "hoodie": false,
				"hat": "goggles" if age >= 6 else "band", "hat_colour": Color(0.35, 0.24, 0.15)})
			if st["arms"] == "rolled" and not st.has("sleeve"):
				st["sleeve"] = st["top"]
		"builder":
			set_.call({"tools": true, "sash": false, "apron": false, "cloak": false, "hood": false})
			if age >= 6:
				set_.call({"hat": "hardhat", "hat_colour": Color(0.95, 0.75, 0.15)})
			else:
				set_.call({"hat": "band", "hat_colour": Color(0.8, 0.72, 0.5)})
			if age >= 7:
				set_.call({"vest": Color(0.95, 0.45, 0.12), "hivis": true, "jacket": Color.TRANSPARENT, "buttons": false})
		"guard":
			var metal: Color = [Color(0.8, 0.74, 0.6), Color(0.78, 0.54, 0.25), Color(0.5, 0.52, 0.56), Color(0.66, 0.69, 0.74), Color(0.7, 0.73, 0.78), Color(0.25, 0.28, 0.4), Color(0.3, 0.33, 0.26), Color(0.2, 0.22, 0.26), Color(0.3, 0.34, 0.42)][age - 1]
			set_.call({"plate": metal, "armoured": age <= 5, "cloak": age in [2, 3, 4, 5], "cloak_colour": Color(0.55, 0.13, 0.12), "apron": false, "sash": false, "hood": false, "vest": Color.TRANSPARENT, "jacket": Color.TRANSPARENT, "hoodie": false, "gloves": LEATHER if age > 1 else st["skin"], "shoulders": Color.TRANSPARENT,
				"bodice": Color.TRANSPARENT, "hat": ["bone", "helm", "helm", "kettle", "kettle", "kepi", "kepi", "combat", "combat"][age - 1], "hat_colour": metal})
			if woman and st.get("hem", 0.0) > 0.4:   # nobody guards a wall in a long skirt
				st["hem"] = 0.14
			if age >= 6:
				set_.call({"arms": "long", "sleeve": metal.darkened(0.1), "top": metal.darkened(0.1), "legs": metal.darkened(0.35)})
				st.erase("skirt")
				st.erase("hem")

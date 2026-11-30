-- TEST DATA: own chat words (1.3.5): a Russian rogue and box word, the built-in word "rog" switched off, an own material, plus damaged entries
PickyDB = {
["stats"] = {
["picked"] = 2,
["tips"] = 0,
["invited"] = 0,
["thanked"] = 0,
},
["ad"] = {
["text"] = "Schurke in {city}! {pick}",
},
["words"] = {
["rogue"] = {
["add"] = {
"взломщик",
5,
"",
},
["off"] = {
"rog",
},
},
["lock"] = {
["add"] = {
"сундук",
},
},
["seek"] = "damaged",
["mats"] = {
{ ["w"] = "zinn", ["skill"] = 40 },
{ ["w"] = "kaputt" },
"damaged",
},
},
}

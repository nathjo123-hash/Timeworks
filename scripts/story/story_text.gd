class_name StoryText
extends RefCounted
## Every word of the story: what the power core says in each age, the pages Ada Rees left behind, the old
## ruins, what each great enemy guards, the clues, the family that helps you, and the two endings.
##
## The story in short: Ada Rees fell here in the first time machine, long before you, and stayed. Her family
## has kept a place for the next traveller ever since. The people before her drew on the ancient power until
## time itself cracked, then built the Time Warden to stop anyone crossing. It pulled Ada down, and you.

## Moments in each age: "start" as it begins, "learned" once its part is researched, "half" with the first step
## built, "done" when the part is whole.
const CHAPTERS := [
	{"title": "The Fall", "beats": {
		"start": "I've been going over the crash. We didn't break down. Something reached up and pulled us out of the sky.",
		"learned": "The Ember Core! I had one of those, once. Mine went cold the moment we hit the ground. Odd. Cores don't just go cold.",
		"half": "It's warm! Can you feel that? That's not just heat. The people here call it ancient power. I call it home.",
		"done": "I can think properly again. And I can hear something, a long way off. It's ticking."}},
	{"title": "Someone Was Here", "beats": {
		"start": "Bronze. Clever people, your tribe. But look at that hammer mark: somebody taught them that. Somebody who wasn't from here.",
		"learned": "This casing... I know the measurements. How do I know the measurements? They're in my memory, and I never put them there.",
		"half": "There are old pages blowing about out there, in proper ink. I'll mark the nearest on your map.",
		"done": "The casing fits perfectly. As if the wreck was expecting it. Doesn't that bother you? It bothers me."}},
	{"title": "Power in the Stones", "beats": {
		"start": "Iron! And with it, the runes. The villagers say it's magic. Give me time and I'll show you the sums behind it.",
		"learned": "Runes are switches, that's all. Somebody drew a circuit in stone and forgot to leave the instructions.",
		"half": "Careful. The frame hums at the same note as those old ruins. They were built to do the same job.",
		"done": "The ticking's louder now. And there's a man asking about us in the villages. He has very clean boots for the Iron Age."}},
	{"title": "The Lens", "beats": {
		"start": "Castles and kings. You'd think they'd be easier to impress. Somebody told them a traveller would come.",
		"learned": "A lens that bends time. If we look through it the right way, I might see what hit us.",
		"half": "I looked. I saw another machine, falling. It wasn't ours. It was older, and there was a woman in it.",
		"done": "Her name was Ada Rees. She built the first machine. She built ME. And I'd forgotten her. Something made me forget."}},
	{"title": "The Clock That Watches", "beats": {
		"start": "Everything's clockwork this century. I should feel at home. Instead I feel looked at.",
		"learned": "A regulator keeps time even. Without one, every crossing leaves a crack. Ada's machine never had one. Neither did ours.",
		"half": "So that's what the ticking is. It isn't a clock. It's something counting the cracks.",
		"done": "It has a name in the old stones: the Time Warden. It thinks we're the ones breaking things. Honestly? It has a point."}},
	{"title": "Steam and Smoke", "beats": {
		"start": "Steam! Loud, dirty and glorious. The Warden will hear us for miles, so let's be quick.",
		"learned": "The ancients burned their power as we burn coal: all at once, with no thought for the smoke. Only their smoke was time.",
		"half": "Pressure's good. Do you know, I think that Crane fellow was here before us. His initials are scratched on the oldest boiler.",
		"done": "One big push and we'd be in the air. But we'd be swatted down again. We need to be cleverer than Ada was."}},
	{"title": "The Same Lightning", "beats": {
		"start": "There. Look at that lamp. No runes, no chanting, and it's exactly the same power. Told you it was only science.",
		"learned": "The coil doesn't take power from the cracks. It makes its own. That's what nobody before us managed.",
		"half": "With this running, the air round the machine is calm. The cracks near us are closing. Did you see?",
		"done": "We aren't breaking time any more. We're mending it. Now somebody has to tell the Warden."}},
	{"title": "The Map of Everything", "beats": {
		"start": "Roads, radios, and people arguing about parking. Your tribe has nearly caught up with home.",
		"learned": "The computer can plot a way home that touches nothing. A path with no cracks in it at all.",
		"half": "I found Ada's last heading in my memory. She wasn't trying to go home. She was trying to come back here.",
		"done": "It's plotted. One part left. The ticking has stopped, by the way. I think it's listening."}},
	{"title": "The Last Part", "beats": {
		"start": "The Space Age. From a flint axe to this. I'm supposed to be a machine, so I'm not crying. It's condensation.",
		"learned": "The quantum drive is the last piece. After this there's only a choice, and it isn't mine to make.",
		"half": "The Warden's awake, out in the oldest ring of stones. It doesn't have to be a fight about who's right. But it will be a fight.",
		"done": "It's whole. All nine parts. Whenever you're ready, tap the machine. Take your time. We've got plenty, now."}},
]

## Pages from Ada's journal, to be found out in the world, in order.
const PAGES := [
	{"title": "Page 1: Day one", "text": "I am alive, which is more than I expected. The machine is in pieces. There are people watching me from the trees. I waved. One of them waved back. That will do for a start."},
	{"title": "Page 2: Winter", "text": "They fed me. I had nothing to trade, so I showed them how to bind a flint to a stick with wet fibre. They laughed, and then they went quiet, and then they made forty."},
	{"title": "Page 3: The ruins", "text": "The tribe won't go near the old stones. I did. They are not temples. They are power stations, and every one was switched off in a hurry."},
	{"title": "Page 4: Silas", "text": "Silas's machine came down over the hill last night. My own partner! I thought I'd be glad. He asked about the core before he asked about me."},
	{"title": "Page 5: The core", "text": "I have hidden the core where Silas won't find it, and wiped its memory so it can't be made to tell. I am sorry, old friend. You were good company."},
	{"title": "Page 6: What pulled me down", "text": "It has a crown and too many hands, and it stands in a ring of stones and counts. It does not hate me. I think it is only doing what it was told."},
	{"title": "Page 7: A name", "text": "We had a daughter. We called her Beca. I began with A, so she is B, and if she has children she says they'll take the next letter along, so that whoever comes after can count how long it has been."},
	{"title": "Page 8: The mistake", "text": "Every crossing leaves a crack. Mine did. I worked it out on a cave wall with charcoal, and then I sat down for a long time. There is a way to cross without one. It needs nine parts, and this world has made none of them yet."},
	{"title": "Page 9: Instructions", "text": "So I will leave the measurements with my family. Not the reasons, just the measurements. A song for each part. When a traveller falls, they will know what to sing."},
	{"title": "Page 10: To whoever you are", "text": "If you are reading this, you fell too. I could have gone home, near the end. I looked at the machine, and I looked at the lamps in the village, and I found I already was. You may choose differently. Neither of us is wrong."},
]

## The old places, and what is carved there. The first three explain the power itself.
const RUINS := [
	{"name": "The Humming Arch", "text": "The carving shows people holding hands round a stone, and light running through them like water through a pipe. Beneath it: WE DID NOT MAKE THE POWER. WE FOUND WHERE IT RUNS."},
	{"name": "The Lamp Hall", "text": "Row on row of niches, each with an ember shard worn smooth. This was street lighting. The runes under each one are the same: open, close, open, close. Magic, with an off switch."},
	{"name": "The Broken Wheel", "text": "A stone wheel as tall as a house, cracked through. The carving beside it shows the sky splitting over a city. The last line has been scratched out and written again: WE TOOK TOO MUCH. THE HOURS BEGAN TO LEAK."},
	{"name": "The Counting House", "text": "Every wall is covered in tally marks. At the end stands a figure with a crown, holding a key and a spear. WE BUILT ONE TO COUNT THE CRACKS, AND CLOSE THE DOOR, AND NEVER SLEEP."},
	{"name": "The Quiet Garden", "text": "No runes at all, only a stone bench and a wall of handprints, small ones at the bottom. WE SWITCHED IT OFF AND WENT TO FARM. TELL THE WARDEN IT CAN STOP WHEN THE CRACKS ARE MENDED. WE NEVER FOUND HOW."},
]

## What each great enemy guards and why: "before" as it wakes, "after" when you beat it the first time.
const BOSSES := {
	"mammoth": {"guards": "The first herd's trail", "before": "He guards the valley where the herd fell through a crack in time. He has waited for them ever since.",
		"after": "Behind Old Tusker's ring the snow has a track in it, hundreds of feet across, that simply stops. A whole herd walked out of time. He wasn't angry. He was waiting."},
	"minotaur": {"guards": "The Lamp Hall's gate", "before": "Bronze wrapped round a living bull, by smiths who wanted a gatekeeper that never got bored.",
		"after": "There's a plate under the bronze: GATE FOUR. LET NOBODY TAKE THE SHARDS. Nobody has lived behind Gate Four for a thousand years. Nobody told him."},
	"spider": {"guards": "The nest of threads", "before": "She spins across the cracks to stop them opening. Everything that comes near looks like something trying to tear her work.",
		"after": "Her web was holding a crack shut. The power core has sealed it properly now, so she can rest. Some monsters are only builders with too many legs."},
	"dragon": {"guards": "The last great ember", "before": "Emberwing sleeps on the biggest ember shard there ever was. Kings came for it. Kings didn't go home.",
		"after": "The great ember is a power station's heart, still warm. Emberwing hatched beside it. To a dragon, that's not treasure. That's mum."},
	"clock_knight": {"guards": "A door that no longer opens", "before": "A clockmaker built him to guard her workshop for one night. She meant to come back in the morning.",
		"after": "Inside his chest is a folded note: Back by breakfast. Don't let Silas in. - A.R. He has kept his promise for a very long time."},
	"steam_brute": {"guards": "Silas Crane's first engine", "before": "Somebody tried to burn ancient power in a coal boiler. This is what climbed out.",
		"after": "The boiler plate reads S. CRANE, PATENT APPLIED FOR. He built it to smash his way through time. It only learned the smashing."},
	"tesla_titan": {"guards": "The storm over the cracks", "before": "All the lightning that should have struck in lost years has to go somewhere. It went here.",
		"after": "When the Titan fell, the storm went out over the sea and rained itself away. The core says four hundred lost years of weather have just been handed back."},
	"rogue_machine": {"guards": "The order it refused", "before": "It was told to switch the Warden off, by force, whatever it cost the villages nearby. It said no. Nobody has got near it since.",
		"after": "Its last order is still in its memory, signed S. Crane: DESTROY THE WARDEN. IGNORE THE VILLAGES. Unit Zero ignored Crane instead."},
	"time_warden": {"guards": "Time itself", "before": "I COUNT ONE HUNDRED AND TWELVE CRACKS. YOU MADE THE LAST. YOU WILL NOT MAKE ANOTHER.",
		"after": "The Warden lowers its spear and counts, slowly, down to nothing. The cracks are mended. THEN I MAY STOP, it says, and it sounds glad. It gives you its crown."},
}

## The mystery, a clue at a time. Each is earned by one thing in "from".
const CLUES := [
	{"id": "pulled", "text": "We didn't break down. Something pulled us out of the sky."},
	{"id": "ada", "text": "Another traveller, Ada Rees, fell here long before you.", "from": "page:0"},
	{"id": "power", "text": "Magic is a power the ancients found and switched on. The ruins were power stations.", "from": "ruin:0"},
	{"id": "partner", "text": "Ada's partner Silas Crane fell too, and he wanted the power core.", "from": "page:3"},
	{"id": "cracks", "text": "Every crossing in time leaves a crack. So did yours.", "from": "page:7"},
	{"id": "leak", "text": "The ancients took too much power, and time began to leak.", "from": "ruin:2"},
	{"id": "warden", "text": "They built the Time Warden to count the cracks and close the door.", "from": "ruin:3"},
	{"id": "family", "text": "A helper in every age, each with the next letter of the alphabet. They are Ada's family.", "from": "family:5"},
	{"id": "mend", "text": "The nine parts make a machine that mends cracks as it goes.", "from": "beat:7:done"},
	{"id": "end", "text": "Show the Warden the cracks are mended, and it can stop at last.", "from": "boss:time_warden"},
]
const SOLVED := "Why you crashed: the Time Warden pulled you down to stop another crack. It never hated you. It was guarding the world the only way it had been taught, just as Ada's family guarded the way to put things right."

## The one who helps you in each age: the same family, a letter further on each time.
const FAMILY := [
	{"name": "Cadwen", "woman": true, "hello": "You fell from the sky. My grandmother's mother did that too. Sit. Eat. Then we'll see about your machine."},
	{"name": "Dyfed", "woman": false, "hello": "I've a song for you. It's all numbers. My mother made me learn it, and she never said why."},
	{"name": "Eleri", "woman": true, "hello": "So you're the one from the song. I thought you'd be taller."},
	{"name": "Folant", "woman": false, "hello": "The king thinks you're a wizard. I told him you're an engineer. He asked if that was worse."},
	{"name": "Glenys", "woman": true, "hello": "I take clocks apart. This one in the family is the only one I've never dared to open."},
	{"name": "Hopcyn", "woman": false, "hello": "Mind the soot. Great-grandmother's papers say you'll need pistons. She underlined it. Twice."},
	{"name": "Ithel", "woman": false, "hello": "I've wired the whole street. Every time I throw the switch I think somebody's humming along."},
	{"name": "Jodie", "woman": true, "hello": "I did one of those family history kits. It says I'm related to somebody who hasn't been born yet. That's you lot, isn't it?"},
	{"name": "Keris", "woman": true, "hello": "A, B, C, all the way to K. We've been counting for you. Ada would have liked you."},
]

## Stories in linked steps. Family tales belong to an age; village tales are told by whoever lives here.
## kind is as in Quests; reward is {item: count}.
const TALES := [
	{"id": "fam1", "age": 1, "family": true, "title": "Cadwen's fire", "steps": [
		{"say": "The old camp has gone cold. Bring wood, and I'll show you how we keep a fire for a hundred years.", "kind": "fetch", "target": "log", "amount": 10, "reward": {"flint": 8}},
		{"say": "Now food for those who are too old to hunt. Nobody eats alone here.", "kind": "fetch", "target": "cooked_meat", "amount": 3, "reward": {"hide": 6}},
		{"say": "One more thing. Wolves took my brother's trail. Make it safe, and I'll give you what Grandmother left for the one who fell.", "kind": "hunt", "target": "dire_wolf", "amount": 1, "reward": {"ember_shard": 4, "coin": 20}}],
		"end": "She kept these warm in her hands every winter. 'For the traveller,' she said. We didn't know what that word meant."},
	{"id": "fam2", "age": 2, "family": true, "title": "The number song", "steps": [
		{"say": "First verse: 'Red clay, fired true.' I think it wants bricks.", "kind": "fetch", "target": "brick", "amount": 10, "reward": {"copper_bar": 4}},
		{"say": "Second verse: 'Two metals, married.' Even I know that one. Bronze.", "kind": "fetch", "target": "bronze_bar", "amount": 4, "reward": {"charcoal": 12}},
		{"say": "Last verse: 'A place to ask questions.' She must have meant a library.", "kind": "build", "target": "library", "amount": 1, "reward": {"bronze_bar": 6, "coin": 40}}],
		"end": "It's the size of your machine's casing, isn't it? All my life I've been singing you a drawing."},
	{"id": "fam3", "age": 3, "family": true, "title": "Eleri and the stones", "steps": [
		{"say": "Folk are frightened of the runes. I'm not. Bring me some and I'll prove they're only writing.", "kind": "fetch", "target": "rune_shard", "amount": 3, "reward": {"iron_bar": 6}},
		{"say": "They light up in the order you'd open a gate. Something guards the way to more. Clear it for me?", "kind": "hunt", "target": "bandit", "amount": 3, "reward": {"coin": 60}},
		{"say": "Now you try. Study the power until your hands know it.", "kind": "skill", "target": "arcana", "amount": 5, "reward": {"rune_shard": 6, "ember_shard": 6}}],
		"end": "See? Not a spell. An instruction. I'm going to write that down for my children."},
	{"id": "fam4", "age": 4, "family": true, "title": "Folant at court", "steps": [
		{"say": "The king wants a wonder by Friday. A windmill ought to do it. He's never seen bread make itself.", "kind": "build", "target": "windmill", "amount": 1, "reward": {"flour": 10}},
		{"say": "Now bread enough for the whole hall, so he's too full to ask questions.", "kind": "fetch", "target": "bread", "amount": 8, "reward": {"steel_bar": 5}},
		{"say": "There's a troll on the north road, and he's promised me your head if it isn't gone. No pressure.", "kind": "hunt", "target": "troll", "amount": 1, "reward": {"coin": 120, "rune_shard": 6}}],
		"end": "He's made you a knight. I told him you'd rather have the shards."},
	{"id": "fam5", "age": 5, "family": true, "title": "The clock nobody opens", "steps": [
		{"say": "I need gears cut finer than I can cut them. Yours will do.", "kind": "fetch", "target": "clockwork_gear", "amount": 6, "reward": {"steel_bar": 6}},
		{"say": "I've opened it. There's a picture inside, of a woman and a machine like yours. I need a steadier hand. Practise your smithing.", "kind": "skill", "target": "smithing", "amount": 15, "reward": {"coin": 100}},
		{"say": "It's running, and it isn't telling the time. It's counting. Shards to keep it fed, please.", "kind": "fetch", "target": "ember_shard", "amount": 6, "reward": {"clockwork_gear": 8, "coin": 80}}],
		"end": "One hundred and twelve, and then it stops. It's been counting something out there. Ada wanted you to know there's an end to it."},
	{"id": "fam6", "age": 6, "family": true, "title": "Hopcyn's papers", "steps": [
		{"say": "Great-grandmother's list. Item one: coal. An awful lot of coal.", "kind": "fetch", "target": "coal", "amount": 25, "reward": {"steel_plate": 6}},
		{"say": "Item two: pistons, underlined twice.", "kind": "fetch", "target": "piston", "amount": 2, "reward": {"steel_bar": 10}},
		{"say": "Item three just says 'be kind to the engine'. Build it a good one, then.", "kind": "build", "target": "steam_engine", "amount": 1, "reward": {"coin": 160, "piston": 2}}],
		"end": "There's a name at the bottom. Ada Rees. And then all of us, in order. A, B, C... I'm the H. You already knew, didn't you?"},
	{"id": "fam7", "age": 7, "family": true, "title": "The humming street", "steps": [
		{"say": "Wire, please. I want a light outside every door.", "kind": "fetch", "target": "copper_wire", "amount": 20, "reward": {"magnet": 3}},
		{"say": "Now the lamps themselves. My gran is scared of the dark, and she'd never say so.", "kind": "build", "target": "street_lamp", "amount": 3, "reward": {"steel_plate": 8}},
		{"say": "Hear that? It's humming the family song. Magnets will steady it.", "kind": "fetch", "target": "magnet", "amount": 3, "reward": {"copper_wire": 40, "coin": 200}}],
		"end": "She stood outside for an hour last night, just looking. Then she sang it all the way through. I never knew she knew the words."},
	{"id": "fam8", "age": 8, "family": true, "title": "Jodie's family tree", "steps": [
		{"say": "I'm building a computer to find out who we are. Boards first.", "kind": "fetch", "target": "circuit_board", "amount": 6, "reward": {"glass": 10}},
		{"say": "It needs an aerial. A big one.", "kind": "build", "target": "radio_mast", "amount": 1, "reward": {"steel_plate": 10}},
		{"say": "It found a signal, out by the old ruins, and the stone golems won't let us near.", "kind": "hunt", "target": "stone_golem", "amount": 2, "reward": {"circuit_board": 8, "coin": 260}}],
		"end": "It's Ada's voice. She says: 'If the letters have got as far as J, you're nearly done. Well done, all of you.'"},
	{"id": "fam9", "age": 9, "family": true, "title": "The last letter", "steps": [
		{"say": "One launch, for the family. We've waited a long time to look down on this place.", "kind": "build", "target": "rocket", "amount": 1, "reward": {"light_alloy": 4}},
		{"say": "Processors for the drive. I'd make them myself, but you've got the knack.", "kind": "fetch", "target": "processor", "amount": 2, "reward": {"rocket_fuel": 6}},
		{"say": "And one last feast, so nobody goes to meet the Warden hungry.", "kind": "fetch", "target": "bread", "amount": 12, "reward": {"rune_shard": 20, "coin": 400}}],
		"end": "Go home or stay, you're family now. If you stay, I suppose that makes you L."},
	{"id": "lost_boat", "age": 1, "title": "The brother who went to sea", "steps": [
		{"say": "My brother went out on a raft and never came back. If you catch some fish, I'll put a plate out for him, as we always do.", "kind": "fetch", "target": "cooked_fish", "amount": 4, "reward": {"fiber": 14}},
		{"say": "Somebody saw smoke across the water! I'll need rope and logs to go and look.", "kind": "fetch", "target": "fiber", "amount": 20, "reward": {"log": 12}},
		{"say": "He's found, thin as a stick! Something warm for him, please, quickly.", "kind": "fetch", "target": "cooked_meat", "amount": 5, "reward": {"coin": 45, "ember_shard": 3}}],
		"end": "He says there are islands out there with chests buried on them. He also says he's never going to sea again."},
	{"id": "baker", "age": 2, "title": "The worst baker in the world", "steps": [
		{"say": "I want to be a baker. Everyone says my bread could stop an arrow. Wheat, please, and don't laugh.", "kind": "fetch", "target": "wheat", "amount": 10, "reward": {"clay": 10}},
		{"say": "It burned. Then it froze. I don't know how. Could you show me how flatbread ought to look?", "kind": "fetch", "target": "flatbread", "amount": 5, "reward": {"coin": 30}},
		{"say": "I'll need a teacher, not a shop. Get good at cooking and I'll copy everything you do.", "kind": "skill", "target": "cooking", "amount": 12, "reward": {"cake": 2, "coin": 60}}],
		"end": "Look at it! It's round! It's soft! I made two, and one of them's for you."},
	{"id": "watch", "age": 3, "title": "The guard who was afraid", "steps": [
		{"say": "Don't tell anyone, but I'm frightened of the dark. A torch-lit wall would help. Just a bit of one.", "kind": "build", "target": "stone_wall", "amount": 4, "reward": {"iron_bar": 5}},
		{"say": "Better. Now, the noises. I think it's bears.", "kind": "hunt", "target": "cave_bear", "amount": 1, "reward": {"hide": 10, "coin": 50}},
		{"say": "I went out by myself last night. Me! But a tower would mean the next frightened guard can see the village lights.", "kind": "build", "target": "watchtower", "amount": 1, "reward": {"coin": 110, "steel_bar": 3}}],
		"end": "There's a new lad starting tomorrow. He's scared stiff. I told him that's what makes a good one."},
	{"id": "inventor", "age": 5, "title": "The machine that did nothing", "steps": [
		{"say": "I've invented something! I don't know what it does. It needs more gears.", "kind": "fetch", "target": "clockwork_gear", "amount": 5, "reward": {"coin": 70}},
		{"say": "Still nothing. Perhaps it needs a bigger spring. Steel, please.", "kind": "fetch", "target": "steel_bar", "amount": 8, "reward": {"coin": 90}},
		{"say": "It moved! It moved, and then it fell over. Perhaps it only wants a proper home. Build me a clock for the wall?", "kind": "build", "target": "grand_clock", "amount": 1, "reward": {"clockwork_gear": 6, "coin": 140}}],
		"end": "It turns out it's a music box. All that brass, and it plays one song, all numbers. Everyone here seems to know it."},
	{"id": "race", "age": 7, "title": "The great race", "steps": [
		{"say": "My cousin says her car is faster. I haven't got a car. Do you see the problem? Plate, please.", "kind": "fetch", "target": "steel_plate", "amount": 10, "reward": {"coin": 120}},
		{"say": "It goes! It only goes left. A decent road might help.", "kind": "build", "target": "cobble_path", "amount": 8, "reward": {"coin": 120}},
		{"say": "One last thing: wire for the lights. We're racing at midnight.", "kind": "fetch", "target": "copper_wire", "amount": 15, "reward": {"coin": 240, "magnet": 4}}],
		"end": "We both lost. A sheep came first. We've agreed never to speak of it, so I'm telling everybody."},
]

## Silas Crane. He turns up in some ages wanting parts. want is what he asks for; trust is how he remembers you.
const RIVAL := [
	{"age": 3, "say": "Silas Crane. I'm a collector. That frame of yours needs rune shards, and so does a little project of mine. Spare me a few? I pay well.", "want": {"rune_shard": 3}, "pay": {"coin": 120},
		"yes": "A pleasure. You remind me of somebody. She was cleverer, though.", "no": "Pity. I'll have to collect them another way."},
	{"age": 5, "say": "We meet again. Gears this time. You might ask why. You might not want to know.", "want": {"clockwork_gear": 4}, "pay": {"coin": 220, "steel_bar": 6},
		"yes": "You're either very kind or very foolish. Ada was both.", "no": "She said that too, you know. In exactly that voice."},
	{"age": 7, "say": "I'll be honest, for once. I've been stuck here longer than you'd believe. I only want to go home. A few magnets would get me one step closer.", "want": {"magnet": 3}, "pay": {"coin": 360, "copper_wire": 30},
		"yes": "Thank you. I mean that. I'd forgotten what it feels like.", "no": "No. Well. I expect I've earned that."},
	{"age": 9, "say": "", "want": {}, "pay": {}, "yes": "", "no": ""},
]
const RIVAL_FRIEND := "I left her here, you know. Ada. Our machines fell, and I hid from the Warden and let her face it. You helped me when you had no reason to. So here: the last of my parts. Use them better than I did."
const RIVAL_FOE := "You've something I need, and I've run out of ways to ask. I'm sorry. I really am."
const RIVAL_BEATEN := "Enough. Enough. Take them, they were never mine. I left Ada here to face it alone, and I've been running from that ever since. You finish it."

## The two endings, a card at a time: [heading, words].
const ENDINGS := {
	"home": [
		["Home", "The machine hums one clear note, and the sky folds up like a letter. There is no crash this time, and no crack. Just a door."],
		["The kitchen light", "It's the evening you left. The kettle is still warm. Someone asks if you had a good day, and you laugh until you have to sit down."],
		["A letter", "In a museum in the city there's a flint axe behind glass. The card says: MAKER UNKNOWN. You know every notch in it."],
		["A song", "And some nights, when it's quiet, the core on your shelf glows and hums a song made of numbers. Far away, a whole tribe is singing it back."],
	],
	"stay": [
		["The door you didn't take", "The machine hums, ready. You put your hand on it for a while. Then you turn round, because someone has called you in for supper."],
		["Lamps", "They've lit every lamp in the village. Nobody asked them to. Nobody says why. There's a place laid at the long table, and it has been yours for years."],
		["The next letter", "In the family book, under Ada and all the letters after, somebody has written your name. The ink is still wet."],
		["The one who waits", "One day another traveller will fall out of the sky, frightened and alone. And there you'll be, waving from the trees."],
	],
}
const ENDING_NAME := {"home": "Going home", "stay": "Staying with your tribe"}
const AFTER := "The door stays open now. The world is still yours to build in, and the machine will take you home whenever you like."

## What is said over the crash at the very start.
const OPENING := [
	[0.6, "Somewhere above a world with no name..."],
	[3.4, "\"Hold on! Something's got hold of us!\""],
	[6.6, "\"It's not letting go...\""],
]

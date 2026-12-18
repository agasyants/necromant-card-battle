import argparse
import collections
import json
import os
import random
import sys
import urllib.parse
import urllib.request

from PIL import Image

sys.path.append(r"C:\Users\agasy\.gemini\antigravity\scratch\comfy_api")
from comfy_client import ComfyAPI

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CARDS_OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "cards")
UI_OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "ui")
ICONS_OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "icons")

STYLE_PREFIX = (
    "1990s retro dark fantasy anime OVA cel-shaded illustration, dramatic chiaroscuro lighting, "
    "hand-inked linework, Berserk 1997 and Vampire Hunter D aesthetic, rich deep shadows, "
    "clean composition, no text, no watermark, no card frame, no borders. "
)

ICON_PREFIX = (
    "Minimalist clean 1990s retro anime game UI icon emblem, simple bold iconic silhouette, "
    "centered inside canvas with wide generous white empty margin on all four sides, not cropped, "
    "thick clean black ink outline, flat two-tone cel shading, low detail, high readability at small sizes, "
    "flat solid pure white background #FFFFFF, no background texture, no frame, no text, no watermark. "
)

ASSETS = {
    "bone_vessel": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110101,
        "prompt": STYLE_PREFIX
        + "A fragile glowing skull and scattered ribcage bones bound with pale cyan necromantic runes on a dark stone altar, swirling faint emerald soul wisps rising into darkness.",
    },
    "grave_rat": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110102,
        "prompt": STYLE_PREFIX
        + "A fierce gaunt undead crypt rat with glowing amber eyes and exposed ribs, crouching on mossy tombstones under moonlight and eerie mist.",
    },
    "bone_servant": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910103,
        "prompt": STYLE_PREFIX
        + "A harmless timid scrawny little undead skeleton servant boy in oversized patched brown cloak holding a dusty wooden broom and a small warm glowing brass lantern, humble nervous expression, standing in a dim stone cellar, clean full-body framing, weak comedic minion.",
    },
    "heap_of_bones": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110104,
        "prompt": STYLE_PREFIX
        + "A towering jagged mound of ancient skulls and tangled bleached bones trembling with eerie teal necromantic sparks inside a dark dungeon archway.",
    },
    "mana_obelisk": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110105,
        "prompt": STYLE_PREFIX
        + "An ancient carved obsidian obelisk pillar levitating slightly above a rune circle, pulsating with brilliant sapphire blue mana crystals and arcane lightning arcs.",
    },
    "bone_alchemist": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110106,
        "prompt": STYLE_PREFIX
        + "A sinister gaunt necromancer alchemist in a plague-mask hood pouring glowing cyan liquid mana from a glass alembic into a skull chalice, dark arcane laboratory.",
    },
    "whisper_of_darkness": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 510107,
        "prompt": STYLE_PREFIX
        + "Ominous billowing dark pitch-black and deep violet smoke clouds swirling inside a freezing cursed corridor, a terrifying shapeless dark shadow phantom made purely of dense curling smoke tendrils and two faint sinister glowing pale slits in the darkness, oppressive dread nightmare atmosphere, Berserk eclipse darkness.",
    },
    "mana_wraith": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 410108,
        "prompt": STYLE_PREFIX
        + "An awe-inspiring celestial energy elemental phantom made purely of swirling sapphire light, plasma wisps, and translucent cobalt silk veils, wearing a sleek smooth featureless silver-blue mask with two bright glowing cyan eyes, floating serenely above crackling blue mana orbs.",
    },
    "crypt_ghoul": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110109,
        "prompt": STYLE_PREFIX
        + "A hunched ferocious plague ghoul with toxic green glowing veins and jagged claws lunging through poisonous emerald mist in a catacomb.",
    },
    "shadow_assassin": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110110,
        "prompt": STYLE_PREFIX
        + "A sleek ghostly assassin phantom shrouded in dark indigo cloak, wielding twin curved amethyst shadow daggers, vanishing into dark purple wisps.",
    },
    "wall_of_flesh": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 210111,
        "prompt": STYLE_PREFIX
        + "A grotesque massive organic wall of fused crimson human flesh, exposed pulsing muscles, tangled sinew, trapped grimacing faces, pale staring eyes, and protruding ribs filling an entire stone dungeon archway like an impenetrable biological barrier, no armor, no knight, Berserk eclipse horror style.",
    },
    "bone_golem": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110112,
        "prompt": STYLE_PREFIX
        + "A colossal towering bone golem assembled from giant beast skulls and massive rib-plates, glowing fiery core inside its chest cavity, heavy dramatic low-angle shot.",
    },
    "death_knight": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 110113,
        "prompt": STYLE_PREFIX
        + "A menacing undead death knight in spiked blackened plate armor and crimson cape, glowing red visor eyes, raising a colossal runed greatsword amidst falling embers.",
    },
    "bone_king": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 277101,
        "prompt": STYLE_PREFIX
        + "Medium wide shot with headroom above crown, an imposing undead Bone King lich sitting imperiously on a massive dark throne built of skulls and spines, full spiky golden crown visible with empty space above it, tattered crimson royal cloak, glowing icy cyan eyes, gripping a skeletal scepter inside a vast shadowy obsidian cathedral.",
    },
    "hand_archivist": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 610114,
        "prompt": STYLE_PREFIX
        + "A towering terrifying mighty spectral archivist phantom king entity made purely of swirling glowing violet-blue ectoplasm mist and ethereal smoke cloak, hollow luminous white eyes beneath a floating spectral crown, translucent ghostly arms conjuring an orbiting storm of glowing arcane scrolls and ancient grimoires in midnight void, powerful ghostly sovereign.",
    },
    "lesser_lich": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 610115,
        "prompt": STYLE_PREFIX
        + "Epic dramatic low-angle dark fantasy portrait of a dread resurrected undead lich lord emerging in a vortex of violent purple necromantic lightning and shattering iron chains, wearing a tall spiked tarnished iron skull-crown and jagged obsidian armor, gripping a cracked glowing violet phylactery heart emitting blinding arcane rays.",
    },
    "doom_herald": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 610116,
        "prompt": STYLE_PREFIX
        + "A grotesque decaying undead corpse courier zombie trudging through toxic green graveyard fog, stitched rotting gray flesh, tattered leather satchel overflowing with ancient wax-sealed parchment scrolls and cursed letters pierced directly onto his hunched ribcage with rusty nails, eerie sickly swamp lantern glow.",
    },
    "ash_martyr": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 610117,
        "prompt": STYLE_PREFIX
        + "Terrifying grim dark fantasy cultist executioner martyr wrapped in heavy ragged black burial shrouds and rusted barbed chains, face completely hidden behind a weathered cracked pale iron cage mask weeping dark ash, clutching a cursed smoking iron censer overflowing with white-hot embers inside pitch-black nightmare gloom, Berserk eclipse dread atmosphere.",
    },
    "mist_reaper": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 510118,
        "prompt": STYLE_PREFIX
        + "A towering spectral mist reaper phantom cloaked in swirling pale gray-blue fog, wielding a colossal curved scythe forged from solid condensed moonlight, flanked by faint shadowy wraith silhouettes rising from the mist.",
    },
    "bone_devourer": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 510119,
        "prompt": STYLE_PREFIX
        + "A grotesque massive fleshy horror beast of the crypt with gaping vertical maw lined with jagged teeth, swallowing whole skeletal shields and femurs inside a dark blood-stained cavern, gruesome Berserk monster style.",
    },
    "ghoul": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910120,
        "prompt": STYLE_PREFIX
        + "A ferocious starving gaunt undead ghoul with pale rotting skin, blood-stained long claws, and glowing feral yellow eyes crouching over tombstones under a cold full moon, jagged shadows, Berserk dark horror.",
    },
    "rotting_zombie": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910121,
        "prompt": STYLE_PREFIX
        + "A grotesque decaying pestilent zombie shambling forward in a dark crypt, tattered burial shroud, glowing toxic green plague mist and necrotic slime oozing from cracked ribs, eerie horror lighting.",
    },
    "ancient_zombie": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 920122,
        "prompt": STYLE_PREFIX
        + "A terrifying towering ancient undead zombie warlord emerging from dark crypt mist, gaunt desiccated skull-like rotting face with blazing toxic green eyes and jagged broken iron crown, massive rusted spiked plate armor, lunging forward with a huge cursed greatsword dripping emerald necrotic fire, menacing Berserk dark fantasy horror.",
    },
    "zombie_horde": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710123,
        "prompt": STYLE_PREFIX
        + "A dense terrifying wall of dozens of shambling undead zombies reaching out with grasping decayed hands through dark cemetery fog under a sickly green full moon.",
    },
    "zombie_dragon": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910124,
        "prompt": STYLE_PREFIX
        + "A colossal terrifying undead zombie dragon with tattered rotting wings and exposed ribcage filled with glowing toxic green fire, roaring and breathing emerald plague flames over ruined gothic castle towers under storm clouds.",
    },
    "mithril_skeleton": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910125,
        "prompt": STYLE_PREFIX
        + "A sleek gleaming silver-blue mithril skeleton warrior with mirror-polished metallic silver bones and bright cyan glowing eyes, raising a glowing runic mithril shield as heavy iron sword strikes bounce off in bright sparks.",
    },
    "ancient_bone_dragon": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710126,
        "prompt": STYLE_PREFIX
        + "An enormous prehistoric fossil bone dragon skeleton towering over a bone-strewn wasteland, colossal horned skull roaring with swirling violet soul fire inside its hollow ribcage.",
    },
    "soul_companion": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710127,
        "prompt": STYLE_PREFIX
        + "A haunting translucent pale-cyan ethereal phantom wraith drifting above a stone battlefield, weaving rising violet spirit wisps from fallen warriors into its luminous cloak of mist.",
    },
    "cultist_bodyguard": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710128,
        "prompt": STYLE_PREFIX
        + "A grim hooded fanatic dark cultist sentinel planting a heavy iron tower shield engraved with crimson runes across a dark crypt gate, ready to intercept deadly blows.",
    },
    "cursed_shield": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710129,
        "prompt": STYLE_PREFIX
        + "An ancient cursed black obsidian kite shield levitating in midair, weeping dark purple shadow chains and glowing blood-red demonic eyes engraved across its cracked iron face.",
    },
    "crystal_ward": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710130,
        "prompt": STYLE_PREFIX
        + "A radiant floating hexagonal sapphire and silver crystal ward talisman suspended in rune rings, a fierce giant spirit silhouette sleeping visibly inside its glowing translucent core.",
    },
    "bone_totem": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910131,
        "prompt": STYLE_PREFIX
        + "A dark ritualistic necromantic totem pillar carved from stacked bleached human skulls and spines, wrapped in glowing golden-amber resurrection chains and rising soul flames inside a pitch-black crypt.",
    },
    "soul_ripper": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710132,
        "prompt": STYLE_PREFIX
        + "A terrifying dark-robed lich soul-reaper floating above a pit of screaming magenta soul wisps, ripping luminous violet spirits out of darkness with long gaunt bony talons.",
    },
    "nameless_coward": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910133,
        "prompt": STYLE_PREFIX
        + "An eerie unsettling faceless lich-wraith wearing a blank cracked white porcelain mask and tattered dark violet silk robes, long skeletal fingers, dissolving sideways into swirling purple-black shadow mist, Vampire Hunter D aesthetic.",
    },
    "ghoul_vampire": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910134,
        "prompt": STYLE_PREFIX
        + "A pale corpse-like gothic vampire with sharp elongated bloody fangs, glowing crimson eyes, pointed ears, and torn black aristocratic high-collared coat crouching under a huge blood-red moon, Vampire Hunter D style.",
    },
    "neonate_vampire": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 920135,
        "prompt": STYLE_PREFIX
        + "Close-up of an unmistakable gothic anime vampire with razor-sharp white fangs dripping fresh blood, glowing blood-red eyes, pointed ears, pale corpse-white skin, slick dark hair, and black-crimson high-collared velvet cape, dark bat-wing shadows behind him in a moonlit cathedral, Vampire Hunter D 1990s OVA style.",
    },
    "elder_vampire": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 920136,
        "prompt": STYLE_PREFIX
        + "Dramatic medium close-up of a terrifying ancient apex vampire overlord with razor-sharp fangs, glowing burning crimson eyes, long silver-white hair, spiked black gothic plate armor, and massive billowing blood-red cloak, standing before a colossal blood-red eclipse moon with swirling crimson blood tendrils and bats around his clawed hand, ultra menacing Vampire Hunter D and Hellsing 90s OVA style.",
    },
    "animated_utensil": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910137,
        "prompt": STYLE_PREFIX
        + "A creepy living haunted antique iron candelabra and silver teapot with glowing purple eyes, wicked grinning faces formed in the metal, and articulated metal limbs waving and attacking in a dark haunted dining hall.",
    },
    "possessed": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710138,
        "prompt": STYLE_PREFIX
        + "A frenzied cursed lunatic thrashing inside heavy shattered iron chains, fiery orange demonic aura erupting from wild glowing eyes and cracked skin, frenetic dark anime energy.",
    },
    "possessed_archer": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 920139,
        "prompt": STYLE_PREFIX
        + "A pale human cursed marksman with wild glowing crimson eyes and dark pulsing curse veins on his face and hands, dark hooded ranger cloak, cleanly drawing one ornate dark yew longbow with two glowing cursed violet-orange arrows nocked side by side, clean human anatomy, dynamic 90s dark fantasy anime pose.",
    },
    "flesh_golem": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910140,
        "prompt": STYLE_PREFIX
        + "A giant towering cursed Frankenstein monster flesh golem, enormous stitched-together muscular corpse brute with heavy iron bolts in its neck, thick black surgical stitches, heavy rusted chains, and glowing green cursed energy cracking through its skin, Berserk horror.",
    },
    "cursed_elemental": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910141,
        "prompt": STYLE_PREFIX
        + "A towering humanoid elemental creature with a horned skull-like head of crackling blue-violet arcane lightning, broad muscular torso made of floating jagged obsidian rocks bound by roaring cursed mana fire and glowing cyan eyes.",
    },
    "flesh_fortify": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710142,
        "prompt": STYLE_PREFIX
        + "Crimson necromantic spell magic weaving thick living armored bone plates and sinew across an undead warrior chest, dramatic crimson glow, dark fantasy spell illustration.",
    },
    "return_to_hand": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910143,
        "prompt": STYLE_PREFIX
        + "A necromancer spellcasting scene: a giant glowing sapphire-and-violet arcane sigil circle in mid-air pulling a translucent spectral warrior soul upward in a bright vortex of swirling runes and magical light beams.",
    },
    "cursed_ground": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710144,
        "prompt": STYLE_PREFIX
        + "Cracked dark stone floor tiles erupting with jagged blood-red cursed thorns and glowing crimson hex runes burning from beneath the earth.",
    },
    "blessed_ground": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710145,
        "prompt": STYLE_PREFIX
        + "An ancient dark stone sanctuary circle illuminated by an ethereal beam of warm golden-amber moonlight, sacred glowing runes empowering the ground.",
    },
    "steal_weak": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710146,
        "prompt": STYLE_PREFIX
        + "Translucent glowing purple hypnotic phantom puppet threads descending from dark shadows to seize control of a frail kneeling undead warrior.",
    },
    "mana_storm": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910147,
        "prompt": STYLE_PREFIX
        + "An apocalyptic sky torn open by a colossal swirling sapphire arcane maelstrom, dozens of blinding giant blue lightning bolts obliterating a dark battlefield of undead silhouettes, massive shockwaves of pure mana shattering the earth.",
    },
    "phylactery_return": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710148,
        "prompt": STYLE_PREFIX
        + "An ornate cracked obsidian and violet crystal phylactery urn exploding with swirling absorbed souls and streams of pure cyan mana energy.",
    },
    "rise_of_the_dead": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710149,
        "prompt": STYLE_PREFIX
        + "Dozens of skeletal and decaying zombie arms bursting upward simultaneously through cracked graveyard soil beneath eerie green necromantic lightning.",
    },
    "death_god_curse": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710150,
        "prompt": STYLE_PREFIX
        + "A colossal shadowy Death God spectral silhouette looming behind a cursed warrior, empowering their blade with blinding blood-red cosmic wrath while chains bind them from the enemy throne.",
    },
    "zombie_token": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710151,
        "prompt": STYLE_PREFIX
        + "A freshly risen tattered zombie soldier crawling out of dark muddy earth with glowing pale green eyes and clenched rotting fists.",
    },
    "ancient_spirit": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710152,
        "prompt": STYLE_PREFIX
        + "A magnificent towering celestial-dark ancient warrior spirit forged from blinding cyan crystal light and flowing spectral mist armor, wielding an ethereal greatsword.",
    },
    "zombie_demon": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710153,
        "prompt": STYLE_PREFIX
        + "A terrifying horned demonic giant undead zombie fiend with glowing crimson eyes and jagged claws devouring a lesser shambling corpse inside hellish green mist, Berserk monster design.",
    },
    "soul_trap": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710154,
        "prompt": STYLE_PREFIX
        + "An intricate cursed iron and sapphire soul-cage orb trap levitating on stone floor, violently sucking swirling screaming ghostly phantoms into glowing blue runes before bursting with arcane lightning.",
    },
    "blood_artist": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910155,
        "prompt": STYLE_PREFIX
        + "A terrifying unhinged pale vampire painter with hollow glowing red eyes and blood-stained apron standing in a dark candlelit gallery, dipping a brush into a human skull full of fresh blood, painting a horrific screaming monster emerging alive from the canvas.",
    },
    "castling": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710156,
        "prompt": STYLE_PREFIX
        + "Two dark armored undead guardians swirling through twin arcs of silver-cyan spatial magic ribbons, instantly swapping positions across carved stone runes.",
    },
    "teleportation": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710157,
        "prompt": STYLE_PREFIX
        + "A spectral warrior stepping smoothly out of a fractured glowing cyan mirror rift portal onto an empty dungeon stone tile, trailing arcane sparks.",
    },
    "hand_sacrifice": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710158,
        "prompt": STYLE_PREFIX
        + "Dark gloved necromancer hands burning ancient tarot cards over a blood-red ritual altar, channeling a blinding crimson spear of blood magic upward.",
    },
    "grimoire_page": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710159,
        "prompt": STYLE_PREFIX
        + "A glowing torn parchment scroll page levitating in darkness covered in luminous sapphire summoning runes, five ghostly card silhouettes projecting softly into the air.",
    },
    "summon_grimoire": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710160,
        "prompt": STYLE_PREFIX
        + "A massive ancient black leather-bound necromancy grimoire chained with silver locks springing open in midair, blinding violet and cyan magic erupting from its pages.",
    },
    "resurrection_ritual": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710161,
        "prompt": STYLE_PREFIX
        + "A necromancer raising glowing violet spirit chains over an open stone tomb, dragging battered zombie corpses back into eerie pale-green unlife.",
    },
    "mass_board_sacrifice": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 910162,
        "prompt": STYLE_PREFIX
        + "A sinister hooded necromancer raising a glowing blood-red ritual dagger over a dark stone altar, as a fierce beam of crimson-and-emerald soul fire erupts from a circle of doomed undead minions, tearing their glowing green souls upward into his hands.",
    },
    "soul_split": {
        "dir": CARDS_OUT_DIR,
        "w": 896,
        "h": 576,
        "seed": 710163,
        "prompt": STYLE_PREFIX
        + "A dark phantom warrior cleaved cleanly down the center by a beam of violet crystal light, splitting symmetrically into two smaller twin shadowy mirror echoes.",
    },
    "card_back": {
        "dir": UI_OUT_DIR,
        "w": 640,
        "h": 896,
        "seed": 110201,
        "prompt": STYLE_PREFIX
        + "Ornate symmetrical dark gothic tarot card back design, twin crowned skulls facing each other inside intricate silver and obsidian filigree, glowing arcane violet and cyan runes, vertical emblem.",
    },
    "table_bg": {
        "dir": UI_OUT_DIR,
        "w": 1280,
        "h": 704,
        "seed": 410202,
        "prompt": "Seamless overhead flat dark charcoal stone slab surface texture, macro top-down tabletop material, fine dark slate stone grain and delicate subtle cracks, uniform muted dark obsidian grey-violet color across the whole image, no characters, no legs, no shoes, no pillars, no rubble, no glowing bright dots, no debris, no borders, no perspective, 1990s anime background texture.",
    },
    "icon_mana": {
        "dir": ICONS_OUT_DIR,
        "filename": "mana.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 110301,
        "prompt": ICON_PREFIX + "A faceted glowing sapphire blue arcane crystal mana gem shard with sharp cyan cel highlights.",
    },
    "icon_soul": {
        "dir": ICONS_OUT_DIR,
        "filename": "soul.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 210302,
        "prompt": ICON_PREFIX + "A single clean bold glowing violet-purple teardrop soul flame wisp, simple smooth iconic shape, no stone, no frame, wide white margin above and around.",
    },
    "icon_attack": {
        "dir": ICONS_OUT_DIR,
        "filename": "attack.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 210303,
        "prompt": ICON_PREFIX + "Two simple crossed sturdy silver broadswords with clean dark hilts forming an X, thick black outline, minimal details, no gems, wide margin around tips and hilts.",
    },
    "icon_heart": {
        "dir": ICONS_OUT_DIR,
        "filename": "heart.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 310304,
        "prompt": ICON_PREFIX + "One solid symmetrical crimson ruby heart icon enclosed completely inside an unbroken thick black ink outline, soft pink shine highlight safely inside the red surface, completely plain, no cracks, no wings, wide white margin.",
    },
    "icon_crypt": {
        "dir": ICONS_OUT_DIR,
        "filename": "crypt.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 110305,
        "prompt": ICON_PREFIX + "A dark gothic carved stone tomb coffin sarcophagus emblem with a glowing purple cross rune.",
    },
    "icon_deck": {
        "dir": ICONS_OUT_DIR,
        "filename": "deck.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 110306,
        "prompt": ICON_PREFIX + "A small angled stack of three dark purple arcane tarot cards bound in silver filigree with a glowing cyan rune.",
    },
    "icon_crown": {
        "dir": ICONS_OUT_DIR,
        "filename": "crown.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 110307,
        "prompt": ICON_PREFIX + "An ornate spiky golden bone king royal crown set with glowing violet amethyst jewels.",
    },
    "icon_skull": {
        "dir": ICONS_OUT_DIR,
        "filename": "skull.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 210308,
        "prompt": ICON_PREFIX + "Minimalist simple stylized ivory skull icon, smooth clean shapes, simple dark eye sockets and nasal hole, minimal jaw teeth, thick bold black ink outline, wide white margin.",
    },
    "icon_balance": {
        "dir": ICONS_OUT_DIR,
        "filename": "balance.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 110309,
        "prompt": ICON_PREFIX + "Antique ornate golden scales of balance with a blue orb on one pan and a crimson orb on the other.",
    },
    "icon_necromancer": {
        "dir": ICONS_OUT_DIR,
        "filename": "necromancer.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 210310,
        "prompt": ICON_PREFIX + "Full head with generous empty white space above top of pointed dark purple hood, minimalist bust icon of a hooded necromancer with two glowing cyan eyes inside shadow, thick bold outline, wide white margin on all sides.",
    },
    "icon_lich": {
        "dir": ICONS_OUT_DIR,
        "filename": "lich.png",
        "cutout": True,
        "w": 640,
        "h": 640,
        "seed": 210311,
        "prompt": ICON_PREFIX + "Full head and full golden crown with wide empty white space above the crown points, minimalist bust icon of a skeletal lich king with glowing red eyes and crimson cloak collar, thick bold outline, wide white margin on all sides.",
    },
}


def find_comfy_server() -> str:
    for addr in ("127.0.0.1:8000", "127.0.0.1:8188"):
        try:
            urllib.request.urlopen(f"http://{addr}/system_stats", timeout=2)
            return addr
        except Exception:
            continue
    raise RuntimeError("ComfyUI не отвечает ни на 127.0.0.1:8000, ни на 127.0.0.1:8188")


def download_image(server_addr: str, img_info: dict, dest_path: str, cutout: bool = False) -> None:
    params = urllib.parse.urlencode(
        {
            "filename": img_info["filename"],
            "subfolder": img_info.get("subfolder", ""),
            "type": img_info.get("type", "output"),
        }
    )
    url = f"http://{server_addr}/view?{params}"
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    raw_path = dest_path + ".raw.png" if cutout else dest_path
    urllib.request.urlretrieve(url, raw_path)
    if cutout:
        cutout_icon_png(raw_path, dest_path)


def cutout_icon_png(src_path: str, dest_path: str, target_size: int = 256) -> None:
    """Убирает сплошной светлый фон от краев методом заливки с сохранением контура и мягким сглаживанием."""
    img = Image.open(src_path).convert("RGBA")
    w, h = img.size
    px = img.load()

    # Усредняем цвет фоновых углов
    corners = [px[2, 2], px[w - 3, 2], px[2, h - 3], px[w - 3, h - 3]]
    bg_r = sum(c[0] for c in corners) / 4.0
    bg_g = sum(c[1] for c in corners) / 4.0
    bg_b = sum(c[2] for c in corners) / 4.0

    def color_dist(p) -> float:
        return ((p[0] - bg_r) ** 2 + (p[1] - bg_g) ** 2 + (p[2] - bg_b) ** 2) ** 0.5

    # BFS-заливка от всех 4 границ изображения
    bg_mask = bytearray(w * h)
    q = collections.deque()
    for x in range(w):
        for y in (0, h - 1):
            if color_dist(px[x, y]) < 52.0:
                idx = y * w + x
                bg_mask[idx] = 1
                q.append((x, y))
    for y in range(1, h - 1):
        for x in (0, w - 1):
            if color_dist(px[x, y]) < 52.0:
                idx = y * w + x
                bg_mask[idx] = 1
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                nidx = ny * w + nx
                if not bg_mask[nidx]:
                    p = px[nx, ny]
                    # Чуть шире порог по светлой бумаге/белому с низким насыщением
                    luma = 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]
                    sat = max(p[0], p[1], p[2]) - min(p[0], p[1], p[2])
                    if color_dist(p) < 55.0 or (luma > 222 and sat < 38):
                        bg_mask[nidx] = 1
                        q.append((nx, ny))

    for y in range(h):
        for x in range(w):
            if bg_mask[y * w + x]:
                r, g, b, _ = px[x, y]
                px[x, y] = (r, g, b, 0)
            else:
                adj_bg = any(
                    0 <= nx < w and 0 <= ny < h and bg_mask[ny * w + nx]
                    for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                )
                if adj_bg:
                    r, g, b, _ = px[x, y]
                    d = color_dist((r, g, b))
                    if d < 90.0:
                        alpha = int(max(40, min(255, (d / 90.0) * 255)))
                        px[x, y] = (r, g, b, alpha)

    # Убираем изолированные мелкие соринки на фоне (< 220 пикселей)
    visited = bytearray(w * h)
    for sy in range(h):
        for sx in range(w):
            idx = sy * w + sx
            if not visited[idx] and px[sx, sy][3] > 25:
                comp = []
                cq = collections.deque([(sx, sy)])
                visited[idx] = 1
                while cq:
                    cx, cy = cq.popleft()
                    comp.append((cx, cy))
                    for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                        if 0 <= nx < w and 0 <= ny < h:
                            nidx = ny * w + nx
                            if not visited[nidx] and px[nx, ny][3] > 25:
                                visited[nidx] = 1
                                cq.append((nx, ny))
                if len(comp) < 220:
                    for cx, cy in comp:
                        r, g, b, _ = px[cx, cy]
                        px[cx, cy] = (r, g, b, 0)

    bbox = img.getbbox()
    if bbox:
        cropped = img.crop(bbox)
        cw, ch = cropped.size
        side = int(max(cw, ch) * 1.12)
        square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        square.paste(cropped, ((side - cw) // 2, (side - ch) // 2), cropped)
        img = square

    out_img = img.resize((target_size, target_size), Image.Resampling.LANCZOS)
    out_img.save(dest_path)
    if os.path.exists(src_path) and src_path != dest_path:
        os.remove(src_path)


def generate_one(server_addr: str, key: str, cfg: dict, random_seed: bool = False) -> str:
    api = ComfyAPI(server_address=server_addr)

    ckpt = api.add_node("UnetLoaderGGUF", unet_name="flux1-dev-Q6_K.gguf")
    clip = api.add_node(
        "DualCLIPLoader",
        clip_name1="t5xxl_fp8_e4m3fn.safetensors",
        clip_name2="clip_l.safetensors",
        type="flux",
        device="default",
    )
    vae = api.add_node("VAELoader", vae_name="ae.safetensors")

    lora1 = api.add_node(
        "LoraLoader",
        model=ckpt.out(0),
        clip=clip.out(0),
        lora_name="Retro_Sci-fi_90s_anime_style_Flux-000031.safetensors",
        strength_model=0.55,
        strength_clip=0.55,
    )
    lora2 = api.add_node(
        "LoraLoader",
        model=lora1.out(0),
        clip=lora1.out(1),
        lora_name="RetroAnimeFluxV1.safetensors",
        strength_model=0.90,
        strength_clip=0.90,
    )

    pos = api.add_node("CLIPTextEncode", clip=lora2.out(1), text=cfg["prompt"])
    neg = api.add_node("CLIPTextEncode", clip=lora2.out(1), text="")
    guid = api.add_node("FluxGuidance", conditioning=pos.out(0), guidance=3.5)
    lat = api.add_node("EmptyLatentImage", width=cfg["w"], height=cfg["h"], batch_size=1)

    seed = random.randint(1, 2**31 - 1) if random_seed else cfg["seed"]
    samp = api.add_node(
        "KSampler",
        model=lora2.out(0),
        positive=guid.out(0),
        negative=neg.out(0),
        latent_image=lat.out(0),
        seed=seed,
        steps=22,
        cfg=1.0,
        sampler_name="euler",
        scheduler="simple",
        denoise=1.0,
    )
    dec = api.add_node("VAEDecode", samples=samp.out(0), vae=vae.out(0))
    save = api.add_node("SaveImage", images=dec.out(0), filename_prefix=f"necro_cards/{key}")

    print(f"[{key}] Запуск генерации ({cfg['w']}x{cfg['h']}, seed={seed})...")
    hist = api.execute(poll_interval=1.0)
    outputs = hist.get("outputs", {})
    for node_out in outputs.values():
        imgs = node_out.get("images", [])
        if imgs:
            fname = cfg.get("filename", f"{key}.png")
            dest = os.path.join(cfg["dir"], fname)
            download_image(server_addr, imgs[0], dest, cutout=cfg.get("cutout", False))
            print(f"[{key}] Сохранено -> {dest}")
            return dest
    raise RuntimeError(f"Не найдены выходные изображения для {key}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Генератор артов карт через RetroAnime FLUX (ComfyUI)")
    parser.add_argument("--list", action="store_true", help="Показать список всех ассетов")
    parser.add_argument("--only", nargs="+", help="Сгенерировать только указанные ID")
    parser.add_argument("--missing", action="store_true", help="Генерировать только отсутствующие файлы")
    parser.add_argument("--all", action="store_true", help="Перегенерировать все карты и рубашку")
    parser.add_argument("--random-seed", action="store_true", help="Использовать случайный сид вместо фиксированного")
    args = parser.parse_args()

    if args.list:
        for k, v in ASSETS.items():
            fname = v.get("filename", f"{k}.png")
            dest = os.path.join(v["dir"], fname)
            exists = "OK" if os.path.exists(dest) else "MISSING"
            print(f"{k:22s} [{exists:7s}] {v['w']}x{v['h']} -> {dest}")
        return

    keys = list(ASSETS.keys())
    if args.only:
        unknown = [k for k in args.only if k not in ASSETS]
        if unknown:
            print("Неизвестные ключи:", unknown)
            sys.exit(1)
        keys = args.only
    elif args.missing:
        keys = [k for k, v in ASSETS.items() if not os.path.exists(os.path.join(v["dir"], v.get("filename", f"{k}.png")))]
        if not keys:
            print("Все файлы уже существуют!")
            return
    elif not args.all:
        parser.print_help()
        return

    server_addr = find_comfy_server()
    print(f"Подключено к ComfyUI: http://{server_addr}")
    for i, key in enumerate(keys, 1):
        print(f"=== ({i}/{len(keys)}) ===")
        generate_one(server_addr, key, ASSETS[key], random_seed=args.random_seed)


if __name__ == "__main__":
    main()

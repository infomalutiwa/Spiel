#!/usr/bin/env python3
"""Builds the model list for the art upgrade: liste.py <outdir> -> MODELLE.json, MODELLE.csv, MODELLE.md. Sizes come from the models that are in the game now."""
import csv, glob, json, os, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); MOD = os.path.join(HERE, '..', 'game', 'assets', 'models')
STYLE = "high-end stylised anime fantasy game asset, finely sculpted real geometry, crisp silhouette, hand-painted PBR textures with rich small details, clean soft colours, original design"
SHEET = "single object, centred, fully visible, three-quarter front view, plain light grey background, even soft studio light, no ground, no cast shadow, no text"
B = {  # biome: German name, palette + motif in English
 'bluete': ('Blütenhain', 'fresh green, blossom pink and warm gold', 'cherry blossoms, moss and small leaves'),
 'frost': ('Frostgipfel', 'icy blue, white and silver', 'ice crystals, snow and frost patterns'),
 'glut': ('Glutschlund', 'charred black, ember orange and copper', 'obsidian shards and glowing lava cracks'),
 'pilz': ('Pilzmoor', 'teal, violet, mushroom red and old brass', 'glowing mushrooms, moss and spores'),
 'koralle': ('Korallenriff', 'turquoise, coral pink, mother-of-pearl and gold', 'corals, shells and pearls'),
 'duene': ('Dünenruinen', 'sand gold, terracotta and turquoise', 'sun ornaments and turquoise inlays'),
 'sturm': ('Sturmklippen', 'slate blue, silver and lightning yellow', 'feathers and glowing lightning lines'),
 'uhrwerk': ('Uhrwerkstadt', 'brass, copper, walnut brown and patina green', 'gears, rivets and clock hands'),
 'stern': ('Sternenfeld', 'deep violet, lilac and pale pink with starlight', 'star crystals and constellation lines'),
 'nebel': ('Nebelkern', 'midnight violet, black and glowing crimson', 'thorny roots and dark mist wisps')}
TREE = {'bluete': ['blooming cherry tree with a dense round pink crown and a few falling petals', 'broadleaf tree with a lush bright green crown and twisted trunk', 'tall slim cypress-like tree with dense green foliage'],
 'frost': ['tall fir tree with layered ice-blue branches under thick snow', 'slender young fir with snow caps', 'bare silver-barked tree with ice-coated branch tips'],
 'glut': ['charred twisted tree with three crowns of glowing ember leaves', 'cluster of tall obsidian spires with a lava vein', 'burnt palm with glowing orange fronds'],
 'pilz': ['giant red mushroom with white dots, visible gills and a small mushroom at its foot', 'giant violet mushroom with hanging glowing threads', 'very tall slim teal mushroom with glowing gills'],
 'koralle': ['tree-sized branching coral in pink and orange', 'leaning tropical palm with turquoise fronds', 'giant kelp plant with broad teal and rose leaves and air bubbles'],
 'duene': ['date palm with ringed trunk and fruit', 'tall saguaro cactus with ribs, spines and a pink flower', 'umbrella acacia with a curved trunk and flat golden-green crown'],
 'sturm': ['wind-bent pine with cloud-shaped dark green tufts', 'wind-bent tree with golden foliage in three tufts', 'lightning-struck dead tree with a glowing yellow crack'],
 'uhrwerk': ['brass clockwork tree whose crown is made of interlocking gears', 'autumn tree with copper metal leaves', 'group of three copper steam pipes with valves and a gauge'],
 'stern': ['violet tree with softly glowing lilac leaves', 'cluster of tall translucent star crystals', 'slim dark tree carrying a glowing orb with orbiting rings'],
 'nebel': ['dead black tree with clawing curled branches', 'dark tree with violet and crimson leaves', 'cage of four curved black roots around a glowing crimson core']}
BUSH = dict(bluete='round flowering bush with pink blossoms', frost='frozen bush of ice blades with red winter berries', glut='bush of ember-orange dry blades with glowing tips', pilz='cluster of small colourful mushrooms', koralle='fan of pink sea shells and tube corals', duene='agave succulent with thick pointed leaves', sturm='wind-ruffled teal bush with small yellow flowers', uhrwerk='copper-leaf bush with tiny gears between the leaves', stern='violet bush with starlight sparkles', nebel='dark violet thorn bush with crimson leaves')
NODE = dict(bluete='large open water-lily blossom with a glowing drop of golden resin', frost='cluster of clear eternal ice crystals', glut='obsidian thorn cluster around a burning ember core', pilz='mushroom group with glowing spore sacs', koralle='red coral branch holding a large mother-of-pearl orb', duene='golden sun-glass mirror set in ornate gold leaves', sturm='bundle of dark blue thunder feathers with a glowing lightning core', uhrwerk='two interlocking ornate gears growing from the ground', stern='star splinter flower with a glowing pink tip', nebel='black claw-like roots holding a crimson silk cocoon')
# German name, English subject
HERO = {'lenn': ('Lenn', 'young man', 'short tousled golden-blond hair with a small feather, blue eyes; royal blue knight captain coat with white fur collar, silver embroidery, white trousers, dark blue knee boots, half cape'),
 'liora': ('Liora', 'young woman', 'long pink hair with a small curl on top, green eyes; gardener dress with white puff sleeves, green corset, layered petal skirt over shorts, white stockings, green shoes'),
 'tamo': ('Tamo', 'young man', 'short brown hair with a leaf clip, green eyes; green ranger tailcoat with pink embroidered cuffs, white shirt with jabot, cream trousers, laced brown boots'),
 'eirwen': ('Eirwen', 'young woman', 'very long pale silver-blue hair with an ice tiara, blue eyes; elegant high-collared snow queen gown in blue and silver, fur shoulders, long bell sleeves, asymmetrical long skirt'),
 'kaya': ('Kaya', 'young woman', 'long bright red hair with two small dark horns, amber eyes; fire dancer outfit in black and red with gold trim, detached wide sleeves, shorts, long flame-coloured split overskirt, knee guards'),
 'arvid': ('Arvid', 'broad-shouldered man', 'wild dark red hair with a braided band, red eyes; blacksmith warrior in dark layered leather and plate, red sash panels, steel bracers, gold knee guards, long torn cloak'),
 'mirelle': ('Mirelle', 'young woman', 'violet hair with two side buns and a small tilted witch hat, green eyes; mushroom witch dress in violet and cream with lace layers, short cape, striped stockings, brown boots'),
 'fenno': ('Fenno', 'young man', 'moss-green shaggy hair with a red beret, violet eyes; wanderer jacket in teal with a big red scarf, belt pouches, brown knee shorts, striped stockings, laced boots'),
 'nerea': ('Nerea', 'young woman', 'long wavy aqua hair with a pearl crown, coral eyes; sea singer dress in turquoise fading to white foam, coral lining, flowing opaque sleeves, pearl straps'),
 'corvin': ('Corvin', 'young man', 'sandy blond hair under a small captain hat, teal eyes; navy sky-captain coat with gold epaulettes, coral lining and sash, white trousers, dark blue boots'),
 'sahira': ('Sahira', 'young woman with bronze skin', 'long dark curly hair with a gold circlet, amber eyes; sun priestess robe in white, turquoise and orange with gold embroidery, long side sleeves, front panel skirt, gold sandals'),
 'idris': ('Idris', 'young man with dark brown skin', 'black curly hair with a golden feather band, turquoise eyes; desert guard with a terracotta cape, turquoise scarf and sash, cream trousers, leather bracers and boots'),
 'tessa': ('Tessa', 'athletic adult woman', 'long golden twin tails with blue ribbons, blue eyes; thunder brawler outfit in white, navy and yellow with a bow, pleated skirt over shorts, arm guards, high boots'),
 'raik': ('Raik', 'young man', 'spiky dark blue hair with a yellow streak, golden eyes; storm swordsman haori in blue with yellow wave trim, white undershirt, dark wide trousers, white socks, sandals'),
 'ottilie': ('Ottilie', 'young woman', 'ginger hair with a tiny top hat and gear pin, teal eyes; inventor outfit with white puff blouse, brown leather corset, teal pleated skirt, tool belt, tights and boots'),
 'jaro': ('Jaro', 'young man', 'copper-red hair with brass goggles on top, green eyes; airship pilot in a long brown leather coat with teal lining, red tie, one mechanical steel gauntlet, tall buckled boots'),
 'selene': ('Selene', 'young woman', 'long lilac hair with a silver star halo pin, violet eyes; star reader gown in layered violet with golden constellations, white front panel, wide sleeves, long skirt'),
 'astor': ('Astor', 'young man', 'white curly hair with a small tilted violet hat, violet eyes; royal astronomer coat in violet with silver star buttons, white trousers, pink-lined cape, dark boots'),
 'vesper': ('Vesper', 'young woman', 'long dark violet side ponytail with a thin glowing crimson halo, crimson eyes; gothic lantern keeper gown in black and crimson with layered long skirt, gloves, small lantern on the belt'),
 'nox': ('Nox', 'young man', 'dark blue shaggy hair with two small curved horns, crimson eyes; mist rogue in a long black coat with crimson lining, chains, silver bracers, spiked shoulder, buckled boots')}
MON = {'b_bluetenloewe': ('Blütenlöwe', 'majestic lion whose mane is made of large pink and green petals, tail ending in a flower'), 'b_rankenfalle': ('Dreikopf-Ranke', 'carnivorous plant with three toothed flytrap heads on thick vines above a leaf rosette'),
 'b_hummelritter': ('Hummelritter', 'fluffy bumblebee knight with a golden helmet and a thorn lance, clear wings'), 'b_yeti': ('Yeti', 'huge friendly-fierce yeti with thick white-blue fur strands, blue face and big hands'),
 'b_schlitterer': ('Schlitterer', 'cheeky warrior penguin with red scarf, ice mohawk and frost goggles'), 'b_schneeeule': ('Schneeeule', 'large snow owl with spread layered wings and an ice crown'),
 'b_magmaschnecke': ('Magmaschnecke', 'giant red snail with a volcano shell and glowing lava cracks'), 'b_feuerteufel': ('Feuerteufelchen', 'mischievous little fire imp with bat wings, horns and a small trident'),
 'b_lavawalze': ('Lavawalze', 'rolled-up armadillo-like ball of black rock plates with spikes and glowing lava bands'), 'b_sumpfkroete': ('Sumpfkröte', 'fat green swamp toad with mushrooms growing on its back and glowing cyan eyes'),
 'b_sporenwanderer': ('Sporenwanderer', 'tall violet mushroom creature walking on three long root legs, glowing threads under the cap'), 'b_moorhexe': ('Moorhexe', 'old swamp witch in a dark green robe with a big pointed hat, holding a small bubbling cauldron'),
 'b_himmelshai': ('Himmelshai', 'flying blue shark with long wing-like fins and small corals on its back'), 'b_kugelfisch': ('Kugelfisch', 'inflated orange puffer fish with big eyes, spikes and frilly fins'),
 'b_oktopus': ('Tintenkönig', 'pink-red octopus king with a golden crown and eight curling arms with suckers'), 'b_skorpion': ('Skorpion', 'amber desert scorpion with carved armour plates and a glowing golden stinger'),
 'b_schakalwaechter': ('Schakalwächter', 'slender jackal-headed temple guard in gold and turquoise armour with a white kilt'), 'b_sandwurm': ('Sandwurm', 'giant upright sand worm with ringed segments and a four-part jaw full of teeth'),
 'b_donnervogel': ('Donnervogel', 'thunder eagle with huge spread dark blue wings, yellow lightning feathers and a white head'), 'b_sturmwidder': ('Sturmwidder', 'storm ram with cloud-like wool and heavy curled silver horns with yellow glow'),
 'b_wolkendschinn': ('Wolkendschinn', 'muscular blue cloud djinn whose lower body is a whirlwind, silver turban and golden cuffs'), 'b_uhrwerkspinne': ('Uhrwerkspinne', 'brass clockwork spider with a glass eye, gears and blade-tipped legs'),
 'b_kanonenwagen': ('Kanonenwagen', 'living brass cannon on a wooden two-wheeled cart with a small steam chimney and a grumpy face'), 'b_ballerina': ('Klingen-Ballerina', 'music-box ballerina made of porcelain with ball joints, red corset and a tutu edged with blades'),
 'b_sternenrochen': ('Sternenrochen', 'cosmic manta ray with a galaxy pattern and glowing violet wing edges'), 'b_astrolabium': ('Astrolabium', 'floating eyeball inside three rotating engraved silver rings with tiny planets'),
 'b_sternenzentaur': ('Sternenzentaur', 'centaur archer with a night-sky body full of constellations, pink glowing mane and light armour'), 'b_seelenschnitter': ('Seelenschnitter', 'hooded reaper in torn dark violet robes with an empty glowing face, floating, no legs'),
 'b_mimik': ('Mimik', 'treasure chest monster with rows of teeth, long tongue and four clawed feet'), 'b_schattenhand': ('Schattenhand', 'giant crawling shadow hand with a single red eye on its back and bony claws'),
 'e_nebling': ('Nebling', 'small round shaggy moss forest spirit with one pale mask face and wooden antlers'), 'e_wolf': ('Schattenwolf', 'wolf with a thick shaggy leaf-like mane, glowing eyes and small horns'),
 'e_kaefer': ('Panzerkäfer', 'large horned beetle with an engraved shiny shell and strong legs'), 'e_pilzling': ('Pilzling', 'small mushroom person with a big pink cap, leaf clothes and boots'),
 'e_golem': ('Steingolem', 'massive stone golem of mossy boulders with a glowing sun rune on the chest'), 'e_falter': ('Staubfalter', 'large moth with fluffy body and ornate patterned wings'),
 'e_wyrm': ('Wyrm', 'coiled serpent dragon with frilled head, belly plates and fin tail'), 'e_ritter': ('Gefallener Ritter', 'fallen knight in engraved silver armour with antlers on the helmet and a torn tabard'),
 'e_qualle': ('Schwebequalle', 'floating jellyfish with a glowing bell, frilled rim and long trailing arms'), 'e_krabbe': ('Klippenkrabbe', 'cliff crab with one oversized claw and flowers and moss on its shell')}
HANDS = {'b_hummelritter', 'b_schakalwaechter', 'b_sternenzentaur', 'b_seelenschnitter', 'b_feuerteufel', 'e_ritter', 'e_pilzling', 'b_ballerina'}
BOSS = [('kaefer', 'Rosenpanzer, die Blütenfestung', 'bluete', 'colossal beetle fortress whose shell is overgrown with roses, thorns and golden towers'), ('wolf', 'Eisfang, der Rudelkönig', 'frost', 'giant wolf king with a mane and crown of ice blades and glowing blue eyes'),
 ('golem', 'Magmur, das Bergherz', 'glut', 'towering obsidian golem with a burning heart in its chest and horned stone crown'), ('pilzling', 'Königin Morchella', 'pilz', 'mushroom queen with an enormous morel crown, regal moss gown and glowing spores'),
 ('krabbe', 'Kapitän Scherenbart', 'koralle', 'giant pirate crab captain with a coral beard, a captain hat and a treasure chest on its shell'), ('wyrm', 'Sethara, die Sandschlange', 'duene', 'giant cobra-like sand serpent goddess with golden collar, gem hood and turquoise fins'),
 ('falter', 'Tempesta, die Sturmschwinge', 'sturm', 'colossal storm moth with thundercloud wings and lightning veins'), ('ritter', 'General Unruh', 'uhrwerk', 'clockwork general in ornate brass armour with a balance wheel in the chest and gear epaulettes'),
 ('qualle', 'Nova, die Sternenmutter', 'stern', 'cosmic jellyfish mother with a galaxy inside her glowing bell and star jewellery')]
HOME = {'haus1': ('Kleines Haus', 'cosy small half-timbered cottage with red shingle roof, round-top door, lit windows with flower boxes and brick chimney'), 'haus2': ('Großes Haus', 'two-storey half-timbered house with blue shingle roof, balcony, ivy and lit windows'),
 'haus3': ('Traumhaus', 'fairytale mansion with blue roofs, a round side tower with pointed roof, porch and ivy'), 'schmiede': ('Schmiede', 'open blacksmith hut with glowing forge, anvil, hanging tools and dark shingle roof'),
 'alchemie': ('Alchemie', 'alchemist house built inside a giant red mushroom with round windows, small door and a kettle outside'), 'steg': ('Bootssteg', 'wooden pier with rope railings, posts and small lanterns, posts reaching far down'),
 'feld': ('Gemüsefeld', 'square raised vegetable bed with rows of carrots, cabbages and dark soil'), 'herzbaum': ('Herzbaum', 'two entwined trunks forming a heart shape, one crown ice blue, the other ember orange, a glowing heart light between them, white stone ring at the base'),
 'turm': ('Sternenturm', 'slim white observatory tower with violet pointed roof, open top floor and glowing crystal'), 'lager': ('Lager', 'wooden storage hut with green shingle roof, barrels and crates in front'),
 'muehle': ('Windmühle ohne Flügel', 'round white windmill tower with red cone roof, door and window, without the sails'), 'muehlrad': ('Windmühlenflügel', 'only the four windmill sails with wooden lattice and cream cloth on a hub'),
 'bank': ('Bank', 'carved wooden garden bench for two with small heart cut-outs'), 'laterne': ('Laterne', 'curved wrought-iron street lantern with warm glowing glass'), 'brunnen': ('Brunnen', 'round white stone fountain with carved basin and clear water'),
 'zaun': ('Zaun', 'white wooden garden fence segment with a few climbing flowers'), 'zelt': ('Zelt', 'open pink and white striped picnic tent with cushions and fairy lights'), 'feuer': ('Lagerfeuer', 'campfire with stacked logs in a ring of stones, small stylised flames'),
 'statue': ('Paarstatue', 'white marble statue of two abstract figures holding a golden light together on a pedestal'), 'korb': ('Begleiter-Körbchen', 'round soft pink pet basket with blanket and a small wooden name board'), 'teich': ('Teich', 'small garden pond with stone rim, lily pads and lotus flowers'),
 'fernrohr': ('Fernrohr', 'brass and blue telescope on a wooden tripod'), 'schaukel': ('Schaukel', 'wooden garden swing with rope and flower garland, pink cushion'), 'beet': ('Blumenbeet', 'wooden planter box with many colourful flowers')}
WEAP = {'schwert': ('Schwert', 'elegant one-handed sword with ornate guard, engraved blade and wrapped grip'), 'grossschwert': ('Großschwert', 'massive two-handed greatsword with a broad engraved blade and ornate guard'), 'doppelklingen': ('Doppelklinge', 'single short dagger with a finger ring at the grip'),
 'speer': ('Speer', 'long polearm with an ornate spearhead and small tassels'), 'hammer': ('Hammer', 'heavy two-handed war hammer with a sculpted head'), 'bogen': ('Bogen', 'elegant recurve bow with sculpted limbs and a thin string'), 'stab': ('Stab', 'magic staff with an ornate head holding a glowing orb'),
 'sense': ('Sense', 'war scythe with a large curved blade and slightly bent shaft'), 'faeuste': ('Klauenhandschuh', 'single armoured gauntlet with three claw blades, fingers pointing up'), 'chakram': ('Chakram', 'round throwing ring blade with a handle bar across the middle')}
COMMON = {'heart': ('Herz', 'shiny pink glass heart pickup'), 'coin': ('Lichtmünze', 'thick golden coin with an embossed star, lying flat'), 'arrow': ('Pfeil', 'elegant arrow with crystal head and white feathers, pointing forward along the z axis'), 'spirit': ('Begleiter', 'tiny cute round light spirit with leaf wings and a small antenna'), 'gift': ('Geschenk', 'pink gift box with golden ribbon and bow')}
ENV = [('rock0', 'Fels klein', 'low chunky boulder with sharp facets and surface detail'), ('rock1', 'Fels hoch', 'tall leaning rock formation with a smaller rock at its side'), ('ruin', 'Ruinensäule', 'broken ancient pillar with weathered carvings and a fallen block'),
 ('arch', 'Torbogen', 'large ancient stone gate arch with carved keystone and hanging ornaments, you can walk through it'), ('lantern', 'Große Laterne', 'tall ceremonial stone and metal lantern shrine on a stepped base, unlit, open lamp room at the top'),
 ('chest', 'Truhe zu', 'closed ornate treasure chest with metal fittings and a gem lock'), ('chestopen', 'Truhe offen', 'the same ornate treasure chest with the lid open and golden light inside'), ('ore', 'Erzbrocken', 'boulder with large embedded crystals'), ('pillar', 'Kristallsockel', 'short carved stone pedestal holding a glowing crystal flame'), ('bridge', 'Hängebrücke', 'short wooden plank bridge segment with rope railings and four posts')]
def sizes():
    o = {}
    for p in glob.glob(MOD + '/*.glb'):
        with open(p, 'rb') as f: f.read(12); n, _ = struct.unpack('<II', f.read(8)); j = json.loads(f.read(n))
        for m in j['meshes']:
            a = [j['accessors'][q['attributes']['POSITION']] for q in m['primitives']]; lo = [min(x['min'][i] for x in a) for i in range(3)]; hi = [max(x['max'][i] for x in a) for i in range(3)]
            o[os.path.basename(p)[:-4] + '/' + m['name']] = (lo, hi)
    return o
def main(out):
    Z = sizes(); R = []
    def add(ph, folder, key, de, en, tri, tex, kind, note='', pose='', size=None):
        lo, hi = Z[key] if key else ((0, 0, 0), (0, 0, 0)); s = size or [round(hi[i] - lo[i], 2) for i in range(3)]
        name = key.split('/')[1] if key else ''; f = {'env': key.split('/')[0][4:] + '_' + name, 'boot': 'boot_' + name}.get(kind, name.replace('_base', '').replace('_bluete', '') if kind == 'gegner' else name) if key else ''
        if kind == 'held': f = de.lower()
        R.append(dict(nr=0, phase=ph, art=kind, name=de, datei=f'{folder}/{f}.glb', vorlage='VORLAGEN/' + (f'held_{f}.webp' if kind == 'held' else key.replace('/', '__') + '.webp'), hoehe_m=s[1], breite_m=s[0], tiefe_m=s[2],
            unten_m=round(lo[1], 2) if kind != 'held' else 0, max_dreiecke=tri, textur_px=tex, hinweis=note, bild_prompt=f'{en}. {pose}{STYLE}. {SHEET}.'))
    HP = 'Adult character, full body from head to shoes, relaxed A-pose with arms clearly away from the body, legs slightly apart, open empty hands, hair not touching arms or chest, fully opaque tasteful clothing, friendly calm face, slim anime proportions about 7 heads tall. '
    CP = 'Neutral standing pose, limbs and wings clearly separated from the body, mouth slightly open, no weapon in hand. '; CQ = 'Neutral pose, limbs and wings clearly separated from the body. '
    def hero(ph, k): d, g, t = HERO[k]; add(ph, 'helden', None, d, f'{g}, {t}', 300000, 4096, 'held', 'Ohne Waffe, ohne Podest', HP, (.75, 1.72, .5))
    def mon(ph, k):
        d, t = MON[k]; n = k[2:]; key = f'{k}/{n}_' + ('bluete' if k[0] == 'e' else 'base'); add(ph, 'gegner', key, d, t, 150000, 2048, 'gegner', 'Waffe weglassen, sie kommt getrennt' if k in HANDS else '', CP if k in HANDS else CQ)
    def env(ph, b, m, de, en, tri): add(ph, 'landschaft/' + b, f'env_{b}/{m}', f'{de} ({B[b][0]})', f'{en}, colours {B[b][1]}' + ('' if m.startswith(('tree', 'bush', 'node', 'flower')) else f', decorated with {B[b][2]}'), tri, 2048, 'env')
    def biome(ph, b, skip=()):
        for i in range(3):
            if f'tree{i}' not in skip: env(ph, b, f'tree{i}', f'Baum {i + 1}', TREE[b][i], 40000)
        env(ph, b, 'bush', 'Busch', BUSH[b], 20000); env(ph, b, 'node', 'Sammelpflanze', NODE[b], 20000); env(ph, b, 'flower0', 'Blume', 'small group of three fantasy flowers with leaves', 8000)
        for m, d, e in ENV:
            if m not in skip: env(ph, b, m, d, e, 20000 if m not in ('arch', 'lantern') else 40000)
    def home(ph, k): d, e = HOME[k]; add(ph, 'heimat', 'home/' + k, d, e, 100000 if k in ('haus1', 'haus2', 'haus3', 'schmiede', 'alchemie', 'herzbaum', 'turm') else 30000, 4096 if k.startswith('haus') or k == 'herzbaum' else 2048, 'gebaeude', 'Nullpunkt in der Mitte der Nabe' if k == 'muehlrad' else '')
    def weapon(ph, w, b): d, e = WEAP[w]; add(ph, 'waffen/' + w, f'w_{w}/{w}_{b}', f'{d} ({B[b][0]})', f'{e}, colours {B[b][1]}, theme {B[b][2]}', 30000, 2048, 'waffe', 'Nullpunkt = Mitte des Griffs, Spitze nach oben (+Y), flache Seite nach vorn (+Z)')
    hero(0, 'lenn'); env(0, 'bluete', 'tree0', 'Baum 1', TREE['bluete'][0], 40000); env(0, 'bluete', 'rock1', *ENV[1][1:], 20000); home(0, 'haus1'); mon(0, 'e_wolf'); weapon(0, 'schwert', 'frost')
    biome(1, 'bluete', ('tree0', 'rock1')); [home(1, k) for k in HOME if k != 'haus1']
    [hero(2, k) for k in HERO if k != 'lenn']; [mon(3, k) for k in MON if k != 'e_wolf']
    for k, d, b, e in BOSS: add(4, 'bosse', f'e_{k}/{k}_boss', d, f'{e}, colours {B[b][1]}', 300000, 4096, 'boss', '', CQ)
    add(4, 'bosse', 'b_nebelhirsch/nebelhirsch_base', 'Der Nebelhirsch', 'gigantic midnight-violet stag god with a white skull mask, huge glowing cyan antlers and long mist-like fur', 300000, 4096, 'boss', '', CQ); add(4, 'bosse', 'b_drache/drache_base', 'Drache', 'mighty four-legged red and black dragon with spread orange wings, horned head and glowing chest', 300000, 4096, 'boss', '', CQ)
    [biome(5, b) for b in list(B)[1:]]
    [weapon(6, w, b) for b in B for w in WEAP if (w, b) != ('schwert', 'frost')]
    for b in B: add(7, 'boote', f'boats/{b}', f'Himmelsboot ({B[b][0]})', f'small flying sailing boat for two with ornate dark wooden hull, one tall sail with emblem, wing-like side fins and a glowing keel crystal, colours {B[b][1]}, decorated with {B[b][2]}', 60000, 2048, 'boot', 'Bug zeigt nach vorn (+Z)')
    for k, (d, e) in COMMON.items(): add(7, 'kleinkram', 'common/' + k, d, e, 10000, 1024, 'klein')
    c = {}
    for i, r in enumerate(R): r['nr'] = i + 1; k = c.get(r['phase'], 0); c[r['phase']] = k + 1; r['runde'] = f"{r['phase']}.{k // 6 + 1}"
    T = []
    for b, (d, c, m) in B.items():
        for k, dd, e in [('boden', 'Wiese/Boden', {'bluete': 'lush short grass with tiny flowers', 'frost': 'fresh snow with frost sparkle', 'glut': 'dark volcanic ash soil with fine cracks', 'pilz': 'mossy swamp soil', 'koralle': 'fine pale beach sand with shell bits', 'duene': 'golden wind-rippled sand', 'sturm': 'wind-swept dark grass', 'uhrwerk': 'dry golden grass with tiny brass bits', 'stern': 'violet glowing grass', 'nebel': 'dark violet mossy soil'}[b]), ('weg', 'Weg', 'trodden path with embedded flat stones'), ('fels', 'Felswand', 'cliff rock with layered cracks')]:
            T.append(dict(datei=f'texturen/{b}_{k}.png', name=f'{dd} ({d})', bild_prompt=f'seamless tileable game ground texture, top-down view, {e}, colours {c}, hand-painted stylised anime fantasy look, even light, no shadows, no objects, no text, square 2048 x 2048'))
    os.makedirs(out, exist_ok=True); json.dump(dict(modelle=R, texturen=T), open(out + '/MODELLE.json', 'w'), ensure_ascii=False, indent=1)
    with open(out + '/MODELLE.csv', 'w', newline='', encoding='utf-8-sig') as f: w = csv.DictWriter(f, R[0].keys(), delimiter=';'); w.writeheader(); w.writerows(R)
    PH = ['Probe (zuerst, 6 Stück)', 'Heimat und Blütenhain', 'Helden', 'Gegner', 'Bosse', 'Die anderen 9 Landschaften', 'Waffen', 'Boote und Kleinkram']; L = ['# Alle Modelle', '', f'{len(R)} Modelle und {len(T)} Bodentexturen. Die fertigen Bild-Prompts stehen in `MODELLE.json` und `MODELLE.csv`.', '']
    for p, t in enumerate(PH):
        Q = [r for r in R if r['phase'] == p]; L += [f'## Paket {p}: {t} ({len(Q)})', '', '| Runde | Nr | Name | Datei | Höhe × Breite × Tiefe in m |', '|---|---|---|---|---|'] + [f"| {r['runde']} | {r['nr']} | {r['name']} | `{r['datei']}` | {r['hoehe_m']} × {r['breite_m']} × {r['tiefe_m']} |" for r in Q] + ['']
    L += [f'## Paket 8: Bodentexturen ({len(T)})', '', '| Name | Datei |', '|---|---|'] + [f"| {t['name']} | `{t['datei']}` |" for t in T]; open(out + '/MODELLE.md', 'w').write('\n'.join(L) + '\n')
    assert len({r['datei'] for r in R}) == len(R); print(len(R), len(T), [sum(r['phase'] == p for r in R) for p in range(8)]); return R
if __name__ == '__main__': main(sys.argv[1])

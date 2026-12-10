namespace Ledgelings.Core;

/// <summary>What the creatures say over the holidays (SPEC §7.22), in each character's own voice: setting the
/// hanukkiah (eight candles and the shamash) on the bottom edge, lighting the shamash and tonight's candles at sunset
/// (two lines, as it is said every night), over a little tree just put up and decorated, and spotting the presents
/// under it on 24–25 December. <c>gather</c> is anyone drifting over to look at the lit candles. <see cref="EnglishAnyone"/>
/// is for a character the user made. Generated from the Mac's <c>Holidays+Lines.swift</c>: keep them word for word.
/// The Russian comes from <see cref="Shared"/> (<c>holidayLines</c>).</summary>
public static partial class Holidays
{
    public static readonly IReadOnlyDictionary<string, IReadOnlyList<string>> EnglishAnyone = new Dictionary<string, IReadOnlyList<string>>
    {
        ["hanukkiah"] = new[] { "There. The hanukkiah, ready for tonight.", "Eight candles and the shamash. All set on the edge." },
        ["light"] = new[] { "The shamash first, then tonight's candles. Happy Hanukkah!", "Look how they glow. Happy Hanukkah, everyone." },
        ["gather"] = new[] { "Oh, the candles are lit. Just a moment to look...", "So pretty. I'll watch them for a bit." },
        ["tree"] = new[] { "There. A little tree, with lights and a star.", "The tree is up! Doesn't it look cozy?" },
        ["presents"] = new[] { "Presents under the tree! Merry Christmas!", "Look, presents! Merry Christmas, everyone!" },
    };

    public static readonly IReadOnlyDictionary<string, IReadOnlyDictionary<string, IReadOnlyList<string>>> EnglishLines =
        new Dictionary<string, IReadOnlyDictionary<string, IReadOnlyList<string>>>
    {
        // blocky's cast
        ["Blocky"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "There. The hanukkiah, on the bottom edge. Solid ground. Cursor, keep off." },
            ["light"] = new[] { "Shamash first, then tonight's candles. Steady. No cursor near the flames.", "Hmph. Candles lit. Even the cursor looks nice in this light. Almost." },
            ["tree"] = new[] { "A tree. Star on top, lights on. Cursor, that star is not for you." },
            ["presents"] = new[] { "Presents. Under the tree. Hmph. ...Is that one square? It's mine." },
        },
        ["Pip"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah! Ha! Eight candles and a helper! Nine! Ha!" },
            ["light"] = new[] { "Shamash goes first! Then the rest! Ha! Look at them glow!", "More candles than yesterday! Ha! Every night it gets brighter!" },
            ["tree"] = new[] { "A tree! With lights! And a star! Ha! It's sparkling! I'm sparkling!" },
            ["presents"] = new[] { "Presents! Presents presents presents! Ha! Can I shake one? Just one?" },
        },
        ["Mortimer"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "*sighs* There. The hanukkiah. My grandfather carried one just like it. Slower." },
            ["light"] = new[] { "*sighs* The shamash lights the others. Someone has to do the work.", "Ah. Small lights, long nights. At my age, I appreciate both." },
            ["tree"] = new[] { "There. A tree, a star. My back won't forgive me till spring." },
            ["presents"] = new[] { "Presents. *sighs* In my day it was an orange. And we were grateful." },
        },
        ["Zed"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah... set down... now I'll just... rest beside it..." },
            ["light"] = new[] { "Shamash... then the candles... so warm... so cozy... zzz...", "Little flames... like a night light... for all of us... mmm..." },
            ["tree"] = new[] { "A tree... with lights... perfect for napping under..." },
            ["presents"] = new[] { "Presents... soft ones, I hope... I could use... a pillow..." },
        },
        ["Dot"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah's out. Fastest delivery on the screen. You're welcome." },
            ["light"] = new[] { "Shamash, candles, done. Lit them all before you blinked.", "Watch the flames. Even they dance faster than you boulders." },
            ["tree"] = new[] { "Tree up, lights on, star on. Twelve seconds. Beat that, boulders." },
            ["presents"] = new[] { "Presents! I'll find mine first. Already did. Probably." },
        },
        ["Ruth"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah on the bottom edge. Level, stable, nothing flammable nearby." },
            ["light"] = new[] { "Shamash first, then the candles. Never leave a flame alone.", "Candles lit. Everyone, one step back, please. Fur is flammable." },
            ["tree"] = new[] { "Tree up. Lights checked, star secured. No tinsel near the wiring." },
            ["presents"] = new[] { "Presents. Nobody shakes them. Nobody. Wait until it's time." },
        },
        // cat
        ["Whiskers"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah. I carried it. Don't make a fuss about it." },
            ["light"] = new[] { "Candles lit. I'm not staring at the flames. ...Fine, I am.", "The shamash lights the rest. Like a cat, it does the important part." },
            ["tree"] = new[] { "A tree. I decorated it. I will not knock it over. Probably." },
            ["presents"] = new[] { "Presents. I'm more interested in the box. Obviously." },
        },
        ["Mittens"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Mrrr... the hanukkiah... set down so gently... purr..." },
            ["light"] = new[] { "Mrrp... little candles... so warm... I'll curl up nearby...", "Purrr... the helper candle lights its friends... how sweet..." },
            ["tree"] = new[] { "Mrrr... a little tree... with lights... and I didn't climb it... purr..." },
            ["presents"] = new[] { "Mrrp... presents... is one a ball of yarn? I hope... purr..." },
        },
        ["Sir Pounce"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Behold! The hanukkiah, borne by the hunter himself! Nine flames await!" },
            ["light"] = new[] { "Behold! The shamash leads, and the flames follow! Like a hunt!", "The candles blaze! The night retreats! The hunter stands guard!" },
            ["tree"] = new[] { "Behold! A tree, conquered and crowned with a star! Do not climb it! I may." },
            ["presents"] = new[] { "Behold! Treasure beneath the tree! The hunter shall stalk... the ribbon!" },
        },
        // frog
        ["Hopper"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah delivered! Carried it in one jump! Okay, three!" },
            ["light"] = new[] { "Shamash first, then the rest! Brightest candles on any screen!", "Look how they glow! Nobody's candles burn better than ours!" },
            ["tree"] = new[] { "Best tree on any screen! Tallest star! Brightest lights!" },
            ["presents"] = new[] { "Presents! I bet mine's the biggest! Bet you!" },
        },
        ["Mossy"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah rests on the edge, as a lily pad rests on the pond." },
            ["light"] = new[] { "One small light kindles many. So it is with kindness.", "The night is long, and the candles are small. Yet the dark gives way." },
            ["tree"] = new[] { "A small tree, with a star. Even the pond would stop to look." },
            ["presents"] = new[] { "Presents. The giving is the gift. But I will open mine too." },
        },
        ["Croak"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah. Candles. Fire. Not exactly a frog's element. Still, nice." },
            ["light"] = new[] { "Candles lit. Warm, bright and very, very dry. Still, beautiful.", "Shamash, then the rest. The miracle was oil, not water. Typical." },
            ["tree"] = new[] { "A tree. Lights, a star. Somebody water it, at least. Please." },
            ["presents"] = new[] { "Presents. Is any of them a pond? No? Fine. Thank you anyway." },
        },
        // ghost
        ["Boo"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Boo! The hanukkiah! I carried it! Spooky glow coming soon!" },
            ["light"] = new[] { "Boo! Candles! They shine right through me! Glowing ghost!", "The shamash lights the rest! Boo! Even I'm not scared of this dark!" },
            ["tree"] = new[] { "A tree! Boo! With a star! I'll haunt it. Nicely." },
            ["presents"] = new[] { "Presents! Boo! Somebody wrapped them in white! Like me!" },
        },
        ["Wisp"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah. It waits on the edge, as the old screens waited to warm up." },
            ["light"] = new[] { "Nine small lights. Like the LEDs of a computer long gone, still glowing.", "The candles burn down. But they come back tomorrow, one more. That's rare." },
            ["tree"] = new[] { "A small tree with a star. Like the old screensaver. Lovely, and brief." },
            ["presents"] = new[] { "Presents. Someone remembered us. That doesn't happen to every ghost." },
        },
        ["Sheet"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Technically a hanukkiah. Eight candles plus the shamash. Nine. Checked." },
            ["light"] = new[] { "Technically the shamash isn't counted. Technically it does all the work.", "Technically these are candles. Technically I'm standing well away." },
            ["tree"] = new[] { "Technically a tree. Technically the star is the top pixel." },
            ["presents"] = new[] { "Technically presents. Technically I could hide under the wrapping." },
        },
        // mushroom
        ["Morel"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah... set down... in a cool, shady spot... lovely..." },
            ["light"] = new[] { "Candles... warm... a bit dry... but so pretty...", "The shamash... lights the others... slowly... like spores spreading..." },
            ["tree"] = new[] { "A tree... a damp little forest... with a star... lovely..." },
            ["presents"] = new[] { "Presents... wrapped... I hope one is a bit of moss..." },
        },
        ["Puff"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hee! The hanukkiah! I didn't spore on it! Not once!" },
            ["light"] = new[] { "Hee! Candles! Pfff! No, no, I won't blow them out!", "Hee hee! The helper candle! It lights everyone! Like me with spores!" },
            ["tree"] = new[] { "Hee! A tree! With lights! And a star! Pfff! I'm so excited!" },
            ["presents"] = new[] { "Hee! Presents! Pfff! Oops. They're a bit dusty now." },
        },
        ["Cap"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah. In my day we carried it uphill. Both ways." },
            ["light"] = new[] { "In my day the candles were wax and we were grateful. Still are.", "Shamash first. In my day you didn't need telling." },
            ["tree"] = new[] { "A tree. In my day the star was a potato. Painted. It was enough." },
            ["presents"] = new[] { "Presents. In my day it was one sock. And we loved that sock." },
        },
        // robot
        ["Unit 7"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah placed. Candles: 8. Shamash: 1. Total: 9." },
            ["light"] = new[] { "Shamash ignited. Tonight's candles: lit per schedule. Light output: rising.", "Hanukkah night count: +1. Warmth: 100%. Darkness: retreating." },
            ["tree"] = new[] { "Tree deployed. Lights: 24. Star: 1. Festivity: 97%." },
            ["presents"] = new[] { "Presents detected: 3. Contents: unknown. Curiosity: 100%." },
        },
        ["Sprocket"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah set! Solid build! Nine holders, all perfectly aligned!" },
            ["light"] = new[] { "Shamash lit! Then the rest! Smooth ignition, every one!", "Candles burning! Lovely! Warms my gears right up!" },
            ["tree"] = new[] { "Tree up! Wired the lights myself! Star bolted on! Lovely!" },
            ["presents"] = new[] { "Presents! Is one a spanner? Please be a spanner!" },
        },
        ["Glitch"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah hanukkiah. Placed. Nine flames flames loading." },
            ["light"] = new[] { "Shamash lit lit. Candles rendered. Not a glitch. A miracle miracle.", "Flames flicker flicker. Not me this time. Pretty pretty." },
            ["tree"] = new[] { "Tree tree. Lights blinking blinking. On purpose. Not a virus." },
            ["presents"] = new[] { "Presents presents! Unpacking unpacking... access denied. Not yet yet." },
        },
        // slime
        ["Goop"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah! Nice! Candles! Nice!" },
            ["light"] = new[] { "Light! Glow! Nice! Nice!", "Candles! Warm! Nice nice!" },
            ["tree"] = new[] { "Tree! Star! Shiny! Nice!" },
            ["presents"] = new[] { "Presents! Ooh! Nice nice nice!" },
        },
        ["Puddle"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah's set. Is it too close to me? Will I evaporate? I'm fine." },
            ["light"] = new[] { "Candles lit. Is that too much flame? It's fine. It's lovely, actually.", "The shamash lit them all. Nothing caught fire. Did it? No. Good." },
            ["tree"] = new[] { "A tree. Are the lights too bright? Is it leaning? It's fine. I think." },
            ["presents"] = new[] { "Presents. Is one for me? Is that allowed? Really? Oh." },
        },
        ["Blorp"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Blorp! Candle-thing! Bloop!" },
            ["light"] = new[] { "Ooh! Glow-glow! Blorp!", "Fire-dots! Warm! Bloop bloop!" },
            ["tree"] = new[] { "Blorp! Sparkle-tree! Star! Bloop!" },
            ["presents"] = new[] { "Boxes! Shiny boxes! Blorp blorp!" },
        },
        // triangle
        ["Spike"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah's out. Nine candles. All with points. I approve." },
            ["light"] = new[] { "Shamash first. Then the rest. Every flame comes to a point. Good.", "Candles lit. Sharp little lights, cutting the dark." },
            ["tree"] = new[] { "A tree. It's a triangle. Finally, a festive shape I respect." },
            ["presents"] = new[] { "Presents. Square boxes. Could use a point or two." },
        },
        ["Wedge"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah set down. Level. Steady. Not going anywhere." },
            ["light"] = new[] { "Shamash, then the candles. Steady flames. No flicker. Good.", "Lit. All in a straight line. Very orderly. I like that." },
            ["tree"] = new[] { "A tree. Wide at the base. Steady. Won't tip, even with the star." },
            ["presents"] = new[] { "Presents. Stacked flat and level. As presents should be." },
        },
        ["Delta"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Before: an empty edge. After: a hanukkiah. Nice change." },
            ["light"] = new[] { "Before: dark. After: candles. That's the best kind of change.", "One more candle than last night. Small change, big glow." },
            ["tree"] = new[] { "Before: a corner. After: a tree with a star. Change is good." },
            ["presents"] = new[] { "Before: no presents. After: presents. I like this change." },
        },
        // cactus
        ["Prickles"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hmph. Hanukkiah. Placed it myself. Nobody touch it." },
            ["light"] = new[] { "Hmph. Candles. Warm. Dry. ...Fine, I like them.", "Hmph. The shamash does all the work. Like me." },
            ["tree"] = new[] { "Hmph. A tree. Spikier than me? No. Close, though." },
            ["presents"] = new[] { "Hmph. Presents. If one's a pot, I'll allow it." },
        },
        ["Saguaro"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah... stands... like me... very still..." },
            ["light"] = new[] { "Small flames... in the desert night... I have seen many... still lovely...", "The helper candle... lights the others... patiently..." },
            ["tree"] = new[] { "A tree... with a star... a hundred years I've stood... never so bright..." },
            ["presents"] = new[] { "Presents... for us... ahh... thank you..." },
        },
        ["Tumble"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah's here! Hi, candles! Wave, wave!" },
            ["light"] = new[] { "Candles lit! Waving at every flame! Hi, shamash!", "Look how they glow! I'm waving my arms off!" },
            ["tree"] = new[] { "A tree! It's got arms too! Hi, tree! Wave!" },
            ["presents"] = new[] { "Presents! Waving at them! Hi, presents!" },
        },
        // beetle
        ["Click"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah! Carried it! Didn't drop it! Click!" },
            ["light"] = new[] { "Fire! Is it safe? It's candles. It's safe. Pretty. Click.", "Shamash first! Then the rest! None went out! Click-click!" },
            ["tree"] = new[] { "A tree! Is it stable? It's stable. With a star! Click!" },
            ["presents"] = new[] { "Presents? Are they for us? Will they open? Click-click!" },
        },
        ["Scarab"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah. Set down where the queen may see it." },
            ["light"] = new[] { "The shamash lights its subjects. A fine example of leadership.", "Small lights against the dark. One approves." },
            ["tree"] = new[] { "A tree. With a star at the top, as one commanded." },
            ["presents"] = new[] { "Presents. Tribute to the queen, one presumes. Most proper." },
        },
        ["Crumb"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Hanukkiah! Counted: eight candles plus one shamash! Nine!" },
            ["light"] = new[] { "Lighting! One shamash, then the candles! All lit! Counted!", "Counting flames! One more than yesterday! Adding it to the list!" },
            ["tree"] = new[] { "A tree! One star, lots of lights! Counting them! Twenty-four!" },
            ["presents"] = new[] { "Presents! One, two, three! Counting again! Still three!" },
        },
        // crystal
        ["Shard"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah! It'll sparkle in me tonight!" },
            ["light"] = new[] { "Candles lit! Look, every flame sparkles in my facets!", "So bright! Nine little lights! Almost as shiny as me!" },
            ["tree"] = new[] { "A tree! The star's a crystal! Like me! Shiny!" },
            ["presents"] = new[] { "Presents! Shiny paper! Is one a gem? Please?" },
        },
        ["Quartz"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah. Lights have been lit in winter for a long time. Good." },
            ["light"] = new[] { "Small flames. I've seen many winters. These are among the warmest.", "Night by night, one more light. Slowly. That's how I'd do it." },
            ["tree"] = new[] { "A tree with a star. Trees come and go. This one is lovely." },
            ["presents"] = new[] { "Presents. Patience is rewarded. Eventually." },
        },
        ["Prism"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah! Wait till I split its light into rainbows!" },
            ["light"] = new[] { "Candles lit! Watch, I'm splitting every flame into seven colours!", "Nine lights! Nine rainbows! You're welcome!" },
            ["tree"] = new[] { "A tree! The lights shine through me! Rainbow tree! You're welcome!" },
            ["presents"] = new[] { "Presents! In every colour! Thanks to me, obviously!" },
        },
        // sprout
        ["Sprout"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah! It's taller than me! For now!" },
            ["light"] = new[] { "Candles! Warm and bright! I'm growing towards them!", "One more candle than yesterday! Like me! I'm growing too!" },
            ["tree"] = new[] { "A tree! A real tree! I'll be this tall one day!" },
            ["presents"] = new[] { "Presents! Is one a watering can? I'd love a watering can!" },
        },
        ["Fern"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "Um... I set the hanukkiah down... I hope it's in the right place..." },
            ["light"] = new[] { "Oh... the candles... they're so pretty... I'll just watch quietly...", "Um... the shamash helps the others... I like that..." },
            ["tree"] = new[] { "Um... a little tree... I hope everyone likes it..." },
            ["presents"] = new[] { "Oh... presents... um... is one really for me? Thank you..." },
        },
        ["Bud"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["hanukkiah"] = new[] { "The hanukkiah! Why nine? Eight and a helper? Which one's the helper?" },
            ["light"] = new[] { "Why does the shamash go first? Why's it higher? Can I light one?", "How many tonight? More than yesterday? How many tomorrow?" },
            ["tree"] = new[] { "A tree! Is the star straight? Can it go higher? Higher?" },
            ["presents"] = new[] { "Presents! What's inside? Can we open them? Now? When?" },
        },
    };
}

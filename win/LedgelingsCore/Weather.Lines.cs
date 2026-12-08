namespace Ledgelings.Core;

/// <summary>What the creatures say about the snow (SPEC §7.20), in each character's own voice: as the snow starts,
/// shivering in it, over a tiny snowman just built, throwing a snowball at a friend (<c>{friend}</c>) and being hit by one. <see cref="EnglishAnyone"/> is for a character the user made.
/// Generated from the Mac's <c>Weather+Lines.swift</c>: keep them word for word. The Russian comes from <see cref="Shared"/> (<c>weather</c>).</summary>
public static partial class Weather
{
    public static readonly IReadOnlyDictionary<string, IReadOnlyList<string>> EnglishAnyone = new Dictionary<string, IReadOnlyList<string>>
    {
        ["snow"] = new[] { "Snow! Look, it's snowing on the screen!", "Oh! Little white flakes everywhere." },
        ["cold"] = new[] { "*shivers* Brrr. Cold, cold, cold." },
        ["snowman"] = new[] { "Look! A tiny snowman. I made it myself." },
        ["throw"] = new[] { "Snowball! Catch, {friend}!" },
        ["hit"] = new[] { "Hey! {friend}, that was cold!" },
    };

    public static readonly IReadOnlyDictionary<string, IReadOnlyDictionary<string, IReadOnlyList<string>>> EnglishLines =
        new Dictionary<string, IReadOnlyDictionary<string, IReadOnlyList<string>>>
    {
        // blocky's cast
        ["Blocky"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. Piling up on my bottom edge. Wonderful.", "Hmph. Now the cursor has a white trail to follow me by." },
            ["cold"] = new[] { "*shivers* Cold. Even the bottom edge is cold. Typical." },
            ["snowman"] = new[] { "There. A snowman. Square, like a proper one. Cursor, keep off." },
            ["throw"] = new[] { "Here, {friend}. Snowball. Don't say I never give you anything." },
            ["hit"] = new[] { "Hmph! {friend}! Snow down my back. Right on my bottom edge." },
        },
        ["Pip"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! Snow snow snow! Ha ha! Catch it on your tongue!", "It's snowing! On the screen! Best day ever!" },
            ["cold"] = new[] { "*shivers* Ha! Brrr! My teeth are going clackety-clack!" },
            ["snowman"] = new[] { "A snowman! I made a snowman! Ha! Hello, Mr Snowman!" },
            ["throw"] = new[] { "Snowball fight! Ha! Got you, {friend}!" },
            ["hit"] = new[] { "Ha ha! {friend} got me! Again! Do it again!" },
        },
        ["Mortimer"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "*sighs* Snow. My grandfather hated snow. It got into his bones. Mine too.", "Ah. Snow. It falls slowly. At my age, so do I." },
            ["cold"] = new[] { "*shivers* Goodness. The cold finds an old fellow first." },
            ["snowman"] = new[] { "There. A snowman. He'll melt, of course. We all do, in the end." },
            ["throw"] = new[] { "*sighs* A snowball, {friend}. Slowly. My arm isn't what it was." },
            ["hit"] = new[] { "*coughs* Goodness. {friend}, at my age that sort of thing lingers." },
        },
        ["Zed"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow... soft... like a pillow falling from the sky...", "Oh... snow... a white blanket... for everyone... zzz..." },
            ["cold"] = new[] { "*shivers* Cold... I need... a bigger blanket..." },
            ["snowman"] = new[] { "A snowman... he looks sleepy too... we'll nap together..." },
            ["throw"] = new[] { "Snowball... for you... {friend}... sorry it's slow..." },
            ["hit"] = new[] { "Huh? Oh... snow... from {friend}... cold pillow..." },
        },
        ["Dot"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! I'll dodge every flake. Watch, boulders.", "Snow falling. Slowly. Like you lot." },
            ["cold"] = new[] { "*shivers* Not cold. Just vibrating. Very fast." },
            ["snowman"] = new[] { "Built a snowman. In two seconds. Beat that, boulders." },
            ["throw"] = new[] { "Snowball! Too fast for you, {friend}!" },
            ["hit"] = new[] { "Hey! {friend}! Lucky shot. I was standing still. For once." },
        },
        ["Ruth"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. Watch your step, everyone. It's slippery.", "Snow falling. Scarves on, please. Two layers." },
            ["cold"] = new[] { "*shivers* Brrr. Everyone wrap up. I mean it." },
            ["snowman"] = new[] { "A snowman. Built on level ground, well away from the edge." },
            ["throw"] = new[] { "Gently, now. Soft snow only, no ice. Here you go, {friend}." },
            ["hit"] = new[] { "Excuse me! {friend}! Not at the face. Rules." },
        },
        // cat
        ["Whiskers"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. I'm not going to chase it. ...Fine, one flake.", "Snow. Cold on the paws. I'll stay up here, thank you." },
            ["cold"] = new[] { "*shivers* I'm not cold. My fur is puffed for style." },
            ["snowman"] = new[] { "A snowman. I made it. Don't look so surprised." },
            ["throw"] = new[] { "Snowball. {friend} had it coming. I'm a cat." },
            ["hit"] = new[] { "{friend}. You'll regret that. Tomorrow. When you least expect it." },
        },
        ["Mittens"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Mrrr... snow... like little white feathers... purr...", "Ooh... snow... can I catch it? Mrrp..." },
            ["cold"] = new[] { "*shivers* Mrrr... cold paws... someone cuddle me..." },
            ["snowman"] = new[] { "Mrrp... a little snowman... I'll purr on him... oh, he's melting..." },
            ["throw"] = new[] { "Mrrp... a soft one... for you, {friend}... purr..." },
            ["hit"] = new[] { "Mew! Oh... it's {friend}... that's okay... purrr..." },
        },
        ["Sir Pounce"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! The white wilderness! The hunter tracks his prey!", "Behold! The sky sheds its feathers! I shall pounce on every one!" },
            ["cold"] = new[] { "*shivers* The hunter does not feel cold! He merely... quivers with readiness!" },
            ["snowman"] = new[] { "Behold! A snow sentinel! He guards my hunting ground!" },
            ["throw"] = new[] { "Have at you, {friend}! The snowball strikes!" },
            ["hit"] = new[] { "Ambushed! By {friend}! A worthy foe! Retreat, regroup, revenge!" },
        },
        // frog
        ["Hopper"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! I can jump higher than any snowflake falls! Watch!", "Snowing! I'll catch more flakes than anyone!" },
            ["cold"] = new[] { "*shivers* Cold? Me? Never! Frogs are... basically... warm! Brrr!" },
            ["snowman"] = new[] { "Best snowman on any screen! Nobody's is taller!" },
            ["throw"] = new[] { "Long shot! Got you, {friend}! Best arm in the pond!" },
            ["hit"] = new[] { "Lucky shot, {friend}! I let you hit me! On purpose!" },
        },
        ["Mossy"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "The snow falls on the pond, and the pond goes quiet.", "Snow. The world is resting under a white leaf." },
            ["cold"] = new[] { "*shivers* The cold reminds the frog to be still." },
            ["snowman"] = new[] { "A snowman. He will return to the pond in spring, as we all do." },
            ["throw"] = new[] { "Snow returns to snow, {friend}. By way of your head." },
            ["hit"] = new[] { "Ah. Snow from {friend}. Even a gift can be cold." },
        },
        ["Croak"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. Frozen water. Close, but not wet. Typical.", "Snow. Of all the weather. Couldn't it just be rain?" },
            ["cold"] = new[] { "*shivers* Cold AND dry. The worst of both." },
            ["snowman"] = new[] { "A snowman. He'll melt into water. Lucky him." },
            ["throw"] = new[] { "Here, {friend}. It's nearly water. Enjoy." },
            ["hit"] = new[] { "{friend}. That was cold. And not even wet enough." },
        },
        // ghost
        ["Boo"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Boo! Snow! It's white, like me! Spooky twins!", "Snowflakes! Boo! They won't scare, they just keep falling." },
            ["cold"] = new[] { "*shivers* Boo-hoo-hoo, it's chilly! Even ghosts get goosebumps!" },
            ["snowman"] = new[] { "A snow ghost! Boo! He's even spookier than me!" },
            ["throw"] = new[] { "Boo! Snowball! Got you, {friend}! Spooky shot!" },
            ["hit"] = new[] { "Eek! {friend} booed me with snow! No fair!" },
        },
        ["Wisp"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. Like the static on the old monitor, when nothing was on.", "The snow falls quietly, as the old screens used to fade." },
            ["cold"] = new[] { "*shivers* Cold. Like a monitor left on all night in an empty room." },
            ["snowman"] = new[] { "A small snowman. He'll be gone soon, like the icons of the old desktop." },
            ["throw"] = new[] { "For you, {friend}. A snowball. It won't last. Nothing does." },
            ["hit"] = new[] { "Ah. {friend}'s snowball. Cold, like a screen long switched off." },
        },
        ["Sheet"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Technically snow is rain that froze on the way. Noted.", "Technically I'm white too. You can't see me now." },
            ["cold"] = new[] { "*shivers* Technically sheets don't shiver. Flapping, then." },
            ["snowman"] = new[] { "Technically a snowman. Technically tiny." },
            ["throw"] = new[] { "Technically this snowball was aimed at {friend}. Technically it hit." },
            ["hit"] = new[] { "Technically {friend} hit me. Technically I'm laundry now." },
        },
        // mushroom
        ["Morel"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow... cold and damp... not the good damp, but damp...", "Ah... snow... it will melt... and then... lovely damp..." },
            ["cold"] = new[] { "*shivers* Cold... spores don't like cold... I'll wait..." },
            ["snowman"] = new[] { "A snowman... damp... patient... like me..." },
            ["throw"] = new[] { "Snowball... slowly... for you, {friend}... a damp one..." },
            ["hit"] = new[] { "Oh... snow from {friend}... damp... thank you..." },
        },
        ["Puff"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Hee! Snow! It looks like spores! White spores!", "Snowing! Hee hee! I'll spore back at it!" },
            ["cold"] = new[] { "*shivers* Hee! Brrr! I'm all puffed up!" },
            ["snowman"] = new[] { "Hee! A snowman! He looks like a puffball! My cousin!" },
            ["throw"] = new[] { "Hee! Snowball! Pfff! Got you, {friend}!" },
            ["hit"] = new[] { "Eep! {friend} got me! Pfff! I spored everywhere! Hee!" },
        },
        ["Cap"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "In my day the snow came up to here. This is a dusting.", "Snow. In my day we walked to school in it. Uphill. Both ways." },
            ["cold"] = new[] { "*shivers* In my day this was called mild." },
            ["snowman"] = new[] { "A snowman. In my day they had three balls and a hat." },
            ["throw"] = new[] { "In my day we threw them harder. There you go, {friend}." },
            ["hit"] = new[] { "Hey! {friend}! In my day you asked first. Then threw." },
        },
        // robot
        ["Unit 7"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Precipitation detected: snow. Flakes per second: 41.", "Snow. Temperature: -2 degrees. Probability of snowman: 78%." },
            ["cold"] = new[] { "*vibrates* Chassis temperature: 3 degrees. Shiver protocol active." },
            ["snowman"] = new[] { "Snowman complete. Height: 12 pixels. Spheres: 3. Accuracy: 94%." },
            ["throw"] = new[] { "Target: {friend}. Distance: 60 points. Launching snowball." },
            ["hit"] = new[] { "Impact registered. Source: {friend}. Snow on sensor: 100%." },
        },
        ["Sprocket"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! Lovely! Hope it doesn't freeze my gears!", "Snowing! Quick, somebody check my antifreeze!" },
            ["cold"] = new[] { "*rattles* Brrr! My bolts are tightening! Or is that me shivering?" },
            ["snowman"] = new[] { "A snowman! Built him myself! Needs a carrot. And a spanner!" },
            ["throw"] = new[] { "Smooth throw! Arm joint working perfectly! Catch, {friend}!" },
            ["hit"] = new[] { "Whoa! {friend}! Snow in my joints! Somebody pass the oil!" },
        },
        ["Glitch"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow snow! Static static? No, snow. Not a virus.", "White pixels pixels falling. A glitch? Not me this time." },
            ["cold"] = new[] { "*flickers* Cold cold. Frame rate dropping dropping." },
            ["snowman"] = new[] { "Snowman snowman. Rendered. Saved saved. Before the cursor sees." },
            ["throw"] = new[] { "Snowball snowball! Sent to {friend}! Delivered delivered." },
            ["hit"] = new[] { "Error error! {friend}'s snowball! Not a virus? Not a virus. Cold cold." },
        },
        // slime
        ["Goop"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! Nice! White! Nice!", "Ooh! Snow! Cold! Nice!" },
            ["cold"] = new[] { "*wobbles* Brrr! Cold! Not nice!" },
            ["snowman"] = new[] { "Snowman! Nice! Nice nice!" },
            ["throw"] = new[] { "Snowball! For {friend}! Splat! Nice!" },
            ["hit"] = new[] { "Splat! {friend}! Cold! Nice!" },
        },
        ["Puddle"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow? What if it freezes me solid? It won't. It might.", "Snow... is that water? Frozen water? Am I next?" },
            ["cold"] = new[] { "*shivers* Am I freezing? Am I going to be ice? I'm fine. I think." },
            ["snowman"] = new[] { "A snowman. Is he a puddle that froze? Like me, one day? No. Fine." },
            ["throw"] = new[] { "Sorry, {friend}! Was that too hard? It was soft. Was it?" },
            ["hit"] = new[] { "Ah! {friend}! Did that freeze me? Am I still all here?" },
        },
        ["Blorp"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Blorp? Fluff! Cold fluff! Bloop!", "Ooh! Sky crumbs! Blorp blorp!" },
            ["cold"] = new[] { "*jiggles* Brrrlorp! Brrr!" },
            ["snowman"] = new[] { "Blorp! Snow-blorp! Lookit! Bloop!" },
            ["throw"] = new[] { "Fwoosh! Splat! {friend}! Blorp!" },
            ["hit"] = new[] { "Splorp?! {friend}! Brrr! Blorp!" },
        },
        // triangle
        ["Spike"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. It lands on my point and stays there. Like a hat.", "Snowflakes. Careful, they're sharp too. Not as sharp as me." },
            ["cold"] = new[] { "*shivers* Cold. Even my point has gone numb." },
            ["snowman"] = new[] { "A snowman. Gave him a pointy hat. Obviously." },
            ["throw"] = new[] { "Snowball. Pointed straight at {friend}. Bullseye." },
            ["hit"] = new[] { "Hey! {friend}! Snow on my point. That's a blunt move." },
        },
        ["Wedge"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. It settles evenly on me. Flat surfaces are good for that.", "Snow falling. I'm not moving. It can pile up." },
            ["cold"] = new[] { "*shivers* Cold. Shivering evenly. No wobbling." },
            ["snowman"] = new[] { "A snowman. Wide at the base. Steady. Won't tip." },
            ["throw"] = new[] { "Snowball. Steady aim. There you go, {friend}." },
            ["hit"] = new[] { "{friend}. Hit me. I didn't budge. A wedge does not budge." },
        },
        ["Delta"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Before: green. After: white. That's quite a change.", "Snow! A minute ago it was clear. Things change." },
            ["cold"] = new[] { "*shivers* It was warm. Now it's cold. Big change." },
            ["snowman"] = new[] { "Before: a pile of snow. After: a snowman. Change is good." },
            ["throw"] = new[] { "Snowball for {friend}. Before: dry. After: snowy." },
            ["hit"] = new[] { "Whoa! {friend}! Before: warm. After: frosty." },
        },
        // cactus
        ["Prickles"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. Cold and wet. Two things I hate. Hmph.", "Hmph. Snow on my spines. Somebody brush it off. Carefully." },
            ["cold"] = new[] { "*shivers* Hmph. Cactuses don't do cold." },
            ["snowman"] = new[] { "Hmph. A snowman. Gave him spines. Now he's useful." },
            ["throw"] = new[] { "Hmph. Snowball. For {friend}. Spines not included." },
            ["hit"] = new[] { "Hmph! {friend}! Snow on my spines! Don't come near." },
        },
        ["Saguaro"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow... I have seen it... once... a hundred years ago...", "Ahh... snow... the desert... gone white..." },
            ["cold"] = new[] { "*shivers* Cold... I will stand... and wait... for summer..." },
            ["snowman"] = new[] { "A snowman... he stands... like me... very still..." },
            ["throw"] = new[] { "A snowball... for you... {friend}... slowly..." },
            ["hit"] = new[] { "Ah... {friend}... a cold gift... I accept..." },
        },
        ["Tumble"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! Hi, snow! I'm waving at every flake!", "Look! Snow on my arms! Wave, wave!" },
            ["cold"] = new[] { "*shivers* Brrr! Waving to keep warm!" },
            ["snowman"] = new[] { "A snowman! I gave him two arms! He's waving too!" },
            ["throw"] = new[] { "Snowball! Wave, throw! Got you, {friend}!" },
            ["hit"] = new[] { "Whoa! {friend}! Hi! You got me! Waving anyway!" },
        },
        // beetle
        ["Click"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow? Is it dangerous? Will it bury me? Click-click!", "Snow! Okay. It's just snow. Okay. Click." },
            ["cold"] = new[] { "*shivers* Cold! Click-click-click! Too cold!" },
            ["snowman"] = new[] { "A snowman. He's bigger than me. Is he okay? He's okay. Click." },
            ["throw"] = new[] { "Snowball! Sorry, {friend}! Click! Sorry!" },
            ["hit"] = new[] { "Aaah! {friend}! Snow! Click-click-click!" },
        },
        ["Scarab"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. One has heard of it. It never fell on one's ancestors' desert.", "Snow. It falls before the queen like petals. As it should." },
            ["cold"] = new[] { "*shivers* One is not accustomed to cold. Fetch one's shawl." },
            ["snowman"] = new[] { "A snowman. In the royal style, as one commanded." },
            ["throw"] = new[] { "A royal snowball. Catch it, {friend}. It is an honour." },
            ["hit"] = new[] { "How dare it. {friend}, one does not throw snow at a queen." },
        },
        ["Crumb"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! Counting flakes! One, two, three... ten... forty...", "Snowing! My first snow today! Adding it to the list!" },
            ["cold"] = new[] { "*shivers* Counting shivers! One, two, three, four!" },
            ["snowman"] = new[] { "A snowman! Three balls, two eyes, one me! Counted!" },
            ["throw"] = new[] { "Snowball number one! For {friend}! Number two coming!" },
            ["hit"] = new[] { "Hit! That's one point to {friend}! Keeping score!" },
        },
        // crystal
        ["Shard"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! Every flake is a little crystal! Like me!", "Ooh, snow! It sparkles! Almost as much as me!" },
            ["cold"] = new[] { "*shivers* Brrr! The cold makes me even clearer! Shiny!" },
            ["snowman"] = new[] { "A snowman! I gave him crystal eyes! Shiny!" },
            ["throw"] = new[] { "A sparkly snowball! For you, {friend}!" },
            ["hit"] = new[] { "Eek! {friend}! Snow on my facets! Oh, it sparkles!" },
        },
        ["Quartz"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow. I lay under a glacier once. For an age.", "Snow. It comes every winter. I have seen a few million." },
            ["cold"] = new[] { "*shivers* Cold. Not as cold as the ice age. Calm." },
            ["snowman"] = new[] { "A snowman. He'll last a day. I'll remember him longer." },
            ["throw"] = new[] { "A snowball, {friend}. Gently. We have time." },
            ["hit"] = new[] { "Ah. Snow from {friend}. In a million years, we'll laugh." },
        },
        ["Prism"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! White light! I'll split it into seven colours!", "Snow! Watch me make every flake a rainbow!" },
            ["cold"] = new[] { "*shivers* Brrr! Even my colours are shivering! Blue, mostly!" },
            ["snowman"] = new[] { "A snowman! In seven colours! You're welcome!" },
            ["throw"] = new[] { "Rainbow snowball! Catch, {friend}!" },
            ["hit"] = new[] { "Whoa! {friend}! Snow on my colours! Now they're all white!" },
        },
        // sprout
        ["Sprout"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! Is it winter? Will I still grow? I'm still growing!", "Snow on my leaves! I'm like a little tree!" },
            ["cold"] = new[] { "*shivers* Brrr! Plants don't like cold! I'm brave anyway!" },
            ["snowman"] = new[] { "A snowman! He's taller than me! For now!" },
            ["throw"] = new[] { "Snowball! Thrown with both leaves! Got you, {friend}!" },
            ["hit"] = new[] { "Whoa! {friend}! Snow on my leaves! Still standing!" },
        },
        ["Fern"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Oh... snow... it's so quiet... hello, snow...", "Um... snow... I'll keep still... I don't want to disturb it..." },
            ["cold"] = new[] { "*shivers* Um... a bit cold... sorry... I'm okay..." },
            ["snowman"] = new[] { "Um... a little snowman... I hope he likes it here..." },
            ["throw"] = new[] { "Um... a snowball... sorry, {friend}... a soft one..." },
            ["hit"] = new[] { "Eep... oh... {friend}... it's okay... sorry I was in the way..." },
        },
        ["Bud"] = new Dictionary<string, IReadOnlyList<string>>
        {
            ["snow"] = new[] { "Snow! When did it start? How long will it last? Can I catch some?", "Snow! Is it deep yet? How deep? Deeper than me?" },
            ["cold"] = new[] { "*shivers* Cold! Is it colder than yesterday? Is it?" },
            ["snowman"] = new[] { "A snowman! Is he taller than me? Measure us! Quick!" },
            ["throw"] = new[] { "Snowball! Did it hit? Did it? Got you, {friend}! Again?" },
            ["hit"] = new[] { "Hey! {friend}! Was that a good throw? Is it my turn now? Is it?" },
        },
    };
}

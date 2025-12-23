//
//  WordList.swift
//  SwiftUI2048
//
//  Word lists for the Wordle game.
//  Contains common 5-letter target words and extended valid guesses.
//

import Foundation

struct WordList {

    // MARK: - Target Words (Common 5-letter words used as answers)
    // Curated list of ~500 common, guessable words

    static let targetWords: [String] = [
        "about", "above", "abuse", "actor", "acute", "admit", "adopt", "adult", "after", "again",
        "agent", "agree", "ahead", "alarm", "album", "alert", "alike", "alive", "allow", "alone",
        "along", "alter", "among", "anger", "angle", "angry", "apart", "apple", "apply", "arena",
        "argue", "arise", "array", "aside", "asset", "avoid", "award", "aware", "badly", "baker",
        "bases", "basic", "basis", "beach", "began", "begin", "begun", "being", "below", "bench",
        "bible", "biker", "birth", "black", "blade", "blame", "blank", "blast", "blaze", "bleed",
        "blend", "bless", "blind", "block", "blood", "bloom", "blown", "blues", "blunt", "board",
        "boast", "bonus", "boost", "booth", "bound", "brain", "brand", "brass", "brave", "bread",
        "break", "breed", "brick", "bride", "brief", "bring", "broad", "broke", "brown", "brush",
        "buddy", "build", "built", "bunch", "burst", "buyer", "cable", "camel", "candy", "cargo",
        "carry", "catch", "cause", "chain", "chair", "chalk", "champ", "chaos", "charm", "chart",
        "chase", "cheap", "check", "cheek", "cheer", "chess", "chest", "chief", "child", "chill",
        "china", "chord", "chose", "chunk", "civil", "claim", "class", "clean", "clear", "clerk",
        "click", "cliff", "climb", "cling", "clock", "close", "cloth", "cloud", "clown", "coach",
        "coast", "could", "count", "court", "cover", "crack", "craft", "crane", "crash", "crazy",
        "cream", "crime", "crisp", "cross", "crowd", "crown", "crude", "crush", "curve", "cycle",
        "daily", "dance", "datum", "dealt", "death", "debut", "decay", "decor", "delay", "delta",
        "dense", "depot", "depth", "derby", "desks", "devil", "diary", "digit", "diner", "dirty",
        "disco", "ditch", "diver", "dizzy", "donor", "doubt", "dough", "dozen", "draft", "drain",
        "drama", "drank", "drawn", "dread", "dream", "dress", "dried", "drift", "drill", "drink",
        "drive", "drown", "drunk", "dryer", "dwell", "eager", "early", "earth", "eater", "edges",
        "eight", "elbow", "elder", "elect", "elite", "email", "empty", "ended", "enemy", "enjoy",
        "enter", "entry", "equal", "equip", "error", "essay", "ethic", "evade", "event", "every",
        "exact", "exams", "excel", "exist", "extra", "faint", "fairy", "faith", "false", "fancy",
        "fatal", "fault", "favor", "feast", "fence", "ferry", "fetch", "fever", "fiber", "field",
        "fifth", "fifty", "fight", "final", "first", "fixed", "flame", "flash", "flask", "flesh",
        "flies", "float", "flood", "floor", "flour", "fluid", "flush", "focus", "foggy", "force",
        "forge", "forth", "forum", "found", "frame", "frank", "fraud", "fresh", "front", "frost",
        "fruit", "fully", "funds", "funny", "ghost", "giant", "given", "giver", "glade", "glare",
        "glass", "gleam", "glide", "globe", "glory", "gloss", "glove", "glyph", "going", "grace",
        "grade", "grain", "grand", "grant", "grape", "graph", "grasp", "grass", "grave", "great",
        "green", "greet", "grief", "grill", "grind", "groan", "groom", "gross", "group", "grove",
        "growl", "grown", "guard", "guess", "guest", "guide", "guild", "guilt", "habit", "hands",
        "handy", "happy", "harsh", "haste", "hasty", "hatch", "haunt", "heart", "heavy", "hedge",
        "hello", "hence", "herbs", "hinge", "hobby", "honey", "honor", "horse", "hotel", "hound",
        "house", "human", "humor", "hurry", "hyper", "ideal", "image", "imply", "index", "indie",
        "inner", "input", "irony", "issue", "ivory", "jelly", "jewel", "joint", "joker", "jolly",
        "judge", "juice", "juicy", "jumbo", "jumpy", "kayak", "keeps", "kicks", "kills", "kinds",
        "kings", "kiosk", "kitty", "knack", "knead", "kneel", "knife", "knock", "known", "kudos",
        "label", "labor", "lacks", "lance", "lands", "large", "laser", "latch", "later", "laugh",
        "layer", "leads", "learn", "lease", "least", "leave", "legal", "lemon", "level", "lever",
        "light", "limit", "lined", "linen", "liner", "links", "lions", "lists", "liter", "lived",
        "liver", "lives", "llama", "loads", "lobby", "local", "lodge", "lofty", "logic", "loner",
        "looks", "loops", "loose", "loses", "lotus", "loved", "lover", "lower", "loyal", "lucky",
        "lunar", "lunch", "lyric", "macho", "macro", "magic", "major", "maker", "manga", "manor",
        "maple", "march", "marks", "marry", "marsh", "match", "maybe", "mayor", "meals", "means",
        "meant", "medal", "media", "meets", "melon", "mercy", "merge", "merit", "merry", "messy",
        "metal", "meter", "midst", "might", "mimic", "miner", "minor", "minus", "mirth", "mixer",
        "model", "modem", "moist", "money", "month", "moose", "moral", "motor", "motto", "mound",
        "mount", "mouse", "mouth", "moved", "mover", "movie", "muddy", "multi", "mural", "music",
        "naive", "named", "nanny", "nasty", "naval", "needs", "nerve", "never", "newer", "newly",
        "night", "ninth", "noble", "noise", "noisy", "nomad", "north", "notch", "noted", "notes",
        "novel", "nudge", "nurse", "nylon", "oasis", "occur", "ocean", "octet", "often", "olive",
        "omega", "onion", "onset", "opera", "opted", "orbit", "order", "organ", "other", "ought",
        "ounce", "outer", "outgo", "owner", "oxide", "ozone", "paced", "pacer", "packs", "pages",
        "paint", "pairs", "panel", "panic", "pants", "paper", "parks", "parts", "party", "pasta",
        "paste", "patch", "paths", "patio", "pause", "peace", "peach", "pearl", "pedal", "penny",
        "perch", "peril", "perky", "petty", "phase", "phone", "photo", "piano", "picks", "piece",
        "pilot", "pinch", "pitch", "pixel", "pizza", "place", "plain", "plane", "plant", "plate",
        "plaza", "plead", "pleat", "plier", "plots", "pluck", "plumb", "plume", "plump", "plush",
        "poems", "point", "poise", "polar", "polls", "poppy", "porch", "posed", "poser", "posts",
        "potty", "pouch", "pound", "power", "prank", "prawn", "press", "price", "pride", "prime",
        "print", "prior", "prism", "prize", "probe", "prone", "proof", "prose", "proud", "prove",
        "proxy", "prude", "prune", "psalm", "pulse", "punch", "pupil", "puppy", "purge", "purse",
        "pushy", "qualm", "quart", "queen", "query", "quest", "quick", "quiet", "quilt", "quirk",
        "quite", "quota", "quote", "rabbi", "racer", "radar", "radio", "rainy", "raise", "rally",
        "ranch", "range", "rapid", "ratio", "reach", "react", "reads", "ready", "realm", "rebel",
        "recap", "refer", "reign", "relax", "relay", "relic", "remix", "renew", "repay", "reply",
        "reset", "resin", "retro", "rider", "ridge", "rifle", "right", "rigid", "rigor", "rinse",
        "risen", "risky", "rival", "river", "roach", "roads", "roast", "robot", "rocky", "rodeo",
        "rogue", "roman", "rooms", "roots", "roses", "rotor", "rouge", "rough", "round", "route",
        "rover", "royal", "rugby", "ruins", "ruler", "ruled", "rumor", "rural", "rusty", "sadly",
        "safer", "saint", "salad", "sales", "salon", "salsa", "salty", "sandy", "saner", "sauce",
        "sauna", "saved", "saves", "scale", "scald", "scalp", "scant", "scare", "scarf", "scene",
        "scent", "score", "scout", "scrap", "scrub", "seams", "seats", "seeds", "seeks", "seems",
        "seize", "sells", "sends", "sense", "serve", "setup", "seven", "shade", "shake", "shall",
        "shame", "shape", "share", "shark", "sharp", "sheep", "sheer", "sheet", "shelf", "shell",
        "shift", "shiny", "ships", "shirt", "shock", "shoes", "shook", "shoot", "shops", "shore",
        "short", "shots", "shout", "shown", "shows", "shrug", "sides", "siege", "sight", "sigma",
        "signs", "silly", "since", "sites", "sixth", "sixty", "sized", "sizes", "skate", "skill",
        "skimp", "skirt", "skull", "slack", "slang", "slash", "slate", "slave", "sleek", "sleep",
        "slept", "slice", "slide", "slime", "slimy", "sling", "slope", "slots", "slump", "small",
        "smart", "smash", "smell", "smile", "smoke", "snack", "snake", "snare", "snarl", "sneak",
        "sniff", "snore", "snort", "snowy", "soapy", "sober", "soggy", "soils", "solar", "solid",
        "solve", "songs", "sonic", "sorry", "sorts", "souls", "sound", "south", "space", "spade",
        "spare", "spark", "speak", "spear", "specs", "speed", "spell", "spend", "spent", "spice",
        "spicy", "spill", "spine", "spite", "split", "spoke", "spoon", "sport", "spots", "spray",
        "spree", "squad", "stack", "staff", "stage", "stain", "stake", "stale", "stamp", "stand",
        "stare", "stark", "stars", "start", "state", "stays", "steak", "steal", "steam", "steel",
        "steep", "steer", "stems", "steps", "stern", "stick", "stiff", "still", "sting", "stink",
        "stock", "stoic", "stole", "stone", "stood", "stool", "stoop", "store", "storm", "story",
        "stout", "stove", "strap", "straw", "stray", "strip", "stuck", "study", "stuff", "stump",
        "style", "suave", "sugar", "suite", "sunny", "super", "surge", "sushi", "swamp", "swarm",
        "swear", "sweat", "sweep", "sweet", "swept", "swift", "swing", "swipe", "swirl", "sword",
        "swore", "sworn", "swung", "table", "tacky", "taken", "takes", "tales", "talks", "tally",
        "tangy", "tanks", "tapes", "tasty", "taxes", "teach", "teams", "tears", "teens", "teeth",
        "tempo", "tends", "tense", "tenth", "terms", "tests", "thank", "theft", "their", "theme",
        "there", "these", "thick", "thief", "thigh", "thing", "think", "third", "thorn", "those",
        "three", "threw", "throw", "thumb", "tiger", "tight", "tiles", "timer", "times", "timid",
        "tints", "tired", "title", "toast", "today", "token", "tonal", "tones", "tooth", "topic",
        "torch", "total", "touch", "tough", "tours", "towel", "tower", "towns", "toxic", "trace",
        "track", "tract", "trade", "trail", "train", "trait", "tramp", "trash", "trawl", "treat",
        "trees", "trend", "trial", "tribe", "trick", "tried", "tries", "trims", "trips", "trite",
        "troll", "troop", "trout", "truce", "truck", "truly", "trump", "trunk", "trust", "truth",
        "tulip", "tumor", "tuned", "tuner", "tunes", "tunic", "tuple", "turbo", "turns", "tutor",
        "twang", "tweak", "tweed", "tweet", "twice", "twigs", "twine", "twins", "twirl", "twist",
        "tying", "typed", "types", "ultra", "uncle", "under", "undue", "unfed", "unfit", "union",
        "unite", "units", "unity", "until", "upper", "upset", "urban", "urged", "usage", "users",
        "usher", "using", "usual", "utter", "vague", "valid", "value", "valve", "vapor", "vault",
        "vegan", "vegas", "veins", "vexed", "venue", "verbs", "verge", "verse", "vibes", "video",
        "views", "vigor", "villa", "vinyl", "viola", "viper", "viral", "virus", "visit", "visor",
        "vista", "vital", "vivid", "vocal", "vodka", "vogue", "voice", "voter", "vouch", "vowel",
        "wacky", "waded", "wager", "wages", "wagon", "waist", "walks", "walls", "waltz", "wants",
        "wards", "warns", "warts", "waste", "watch", "water", "waved", "waves", "waxed", "wears",
        "weary", "weave", "wedge", "weeds", "weigh", "weird", "wells", "whale", "wheat", "wheel",
        "where", "which", "while", "whine", "whirl", "white", "whole", "whose", "widen", "wider",
        "widow", "width", "wield", "winds", "windy", "wines", "wings", "wiped", "wiper", "wires",
        "witch", "witty", "woken", "woman", "women", "woods", "woody", "words", "works", "world",
        "worms", "worry", "worse", "worst", "worth", "would", "wound", "woven", "wraps", "wrath",
        "wreck", "wrist", "write", "wrong", "wrote", "yacht", "yards", "yawns", "years", "yeast",
        "yield", "young", "yours", "youth", "zebra", "zesty", "zippy", "zonal", "zones"
    ]

    // MARK: - Valid Guesses (Extended list loaded from bundled file)
    // Contains 14,855 valid 5-letter words

    private static func loadWordsFromBundle() -> Set<String> {
        guard let url = Bundle.main.url(forResource: "wordle_words", withExtension: "txt"),
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            // Fallback to target words if file not found
            return Set(targetWords)
        }

        let words = content.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            .filter { $0.count == 5 }

        return Set(words)
    }

    static let validGuesses: Set<String> = {
        var words = loadWordsFromBundle()
        // Ensure target words are included
        words.formUnion(targetWords)
        return words
    }()

    // MARK: - Combined Set for Validation

    static let allValidWords: Set<String> = validGuesses
}

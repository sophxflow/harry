/// Everything Harry says without any internet. All original.
enum Lines {
    static let hello = ["Hello. I'll just have a look around.", "Good to see you. Nice desktop you've got.", "Is this all ours? Splendid."]
    static let pet = ["Oh, that's the spot.", "Mmf. Left a bit.", "You're a good human.", "I was only resting my eyes.", "Again, please."]
    static let held = ["Steady on!", "I can see everything from up here.", "Mind the ears."]
    static let landed = ["Four paws. Very good.", "I meant to do that.", "Hmph. Softer next time."]
    static let start = ["Right then. Glasses on.", "One page at a time.", "I'll read, you work. Good company."]
    static let study = ["Slow is still forward.", "Still here. So are you. Good.", "Just the next small bit.", "A tidy sentence is a fine thing.", "You don't have to finish it, only carry on.", "I believe there are biscuits at the end of this."]
    static let done = ["Woof! That's time. Well done.", "Woof! Good, honest work, that."]
    static let rest = ["Stretch your legs. I shall stretch mine.", "Look out of a window for a bit.", "Water first. Then biscuits."]
    static let back = ["Break's over, when you're ready."]
    static let wake = ["Hm? I'm up. I'm up.", "I was thinking with my eyes shut."]
    static let caught = ["...You saw nothing.", "I was testing the stool. It's sturdy.", "We shan't speak of this.", "Ahem. As I was saying.", "It started it."]
    static let nap = ["Just a short one."]
    static let climb = ["Better view from up here.", "This one's comfy.", "I'll sit on this for you."]
    static let bark = ["Woof! That's not the book we agreed on.", "Woof! Five more honest minutes, then you may.", "Woof! Your work is feeling left out.", "Woof! It will still be there at the break.", "Woof! Come back, I'd lost my place without you."]
    static let puppy = ["I'm not cross. I'm just looking at you.", "I saved your seat.", "We were doing so well, you and I."]
    static let flop = ["I shall simply lie here until we study.", "Woe. A dog, abandoned mid-chapter.", "Tell the biscuits I tried."]
    static let good = ["That's the way.", "Good. Glasses back on."]
    static let pass = ["Five minutes, then. I'll count."]
    static let excused = ["Ah, research. Carry on."]
    /// Small remarks when you switch to an app. He only knows the app's identity, never what's in it.
    static let apps: [String: [String]] = [
        "com.apple.finder": ["Looking for something? I'm good at finding things."],
        "com.apple.Safari": ["Off exploring? I'll keep watch."], "com.google.Chrome": ["Lots of doors in here. Mind which you open."],
        "com.apple.Notes": ["Notes! Write 'biscuits' for me."], "com.apple.mail": ["Post! May I bark at it?"],
        "com.apple.Music": ["Something gentle, please."], "com.spotify.client": ["Something gentle, please."],
        "com.apple.iCal": ["Is there a slot for a walk?"], "com.apple.Photos": ["Any of me in there?"],
        "com.microsoft.Word": ["A fresh page. Lovely smell."], "com.apple.iWork.Pages": ["A fresh page. Lovely smell."],
        "com.apple.Preview": ["Reading? Budge up."], "com.apple.calculator": ["Four paws. That's as far as I count."], "com.apple.Terminal": ["Very serious in here."],
    ]
}

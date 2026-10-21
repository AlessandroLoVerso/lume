import Foundation

func rulesTests() {
    func url(_ s: String) -> URL { URL(string: s)! }
    func decide(_ s: String, _ p: Platform) -> NavigationDecision { Rules.decide(url(s), on: p) }

    test("IG: il feed dei Reels va ai messaggi") {
        try expectEqual(decide("https://www.instagram.com/reels/", .instagram),
                        .redirect(url("https://www.instagram.com/direct/inbox/")))
        try expectEqual(decide("https://www.instagram.com/reels/audio/123/", .instagram),
                        .redirect(url("https://www.instagram.com/direct/inbox/")))
    }
    test("IG: un reel singolo si apre come post normale") {
        try expectEqual(decide("https://www.instagram.com/reel/ABC_1-x/", .instagram),
                        .redirect(url("https://www.instagram.com/p/ABC_1-x/")))
        try expectEqual(decide("https://www.instagram.com/reels/XYZ/", .instagram),
                        .redirect(url("https://www.instagram.com/p/XYZ/")))
        try expectEqual(Rules.label(forRedirectOf: url("https://www.instagram.com/reel/ABC/"), on: .instagram), "ReelPost")
        try expectEqual(decide("https://www.instagram.com/someuser/reel/QQQ/", .instagram),
                        .redirect(url("https://www.instagram.com/p/QQQ/")))
        try expectEqual(Rules.instagramReelID("/reel/ABC/comments"), nil)
        try expectEqual(Rules.instagramReelID("/reels/audio/123"), nil)
    }
    test("IG: Esplora diventa ricerca") {
        try expectEqual(decide("https://www.instagram.com/explore/", .instagram),
                        .redirect(url("https://www.instagram.com/explore/search/")))
    }
    test("YT: /shorts/ID diventa /watch?v=ID") {
        try expectEqual(decide("https://m.youtube.com/shorts/xyz", .youtube),
                        .redirect(url("https://m.youtube.com/watch?v=xyz")))
    }
    test("Le app originali non si aprono") {
        try expectEqual(decide("instagram://user?username=x", .instagram), .cancel)
        try expectEqual(decide("vnd.youtube://abc", .youtube), .cancel)
    }
    test("Un dominio esterno va in Safari") {
        try expectEqual(decide("https://example.com/", .reddit), .openExternally)
    }
    test("X: le schede di Esplora tornano alla ricerca") {
        try expectEqual(decide("https://x.com/explore/tabs/for-you", .x), .redirect(url("https://x.com/explore")))
        try expectEqual(decide("https://x.com/explore", .x), .allow)
    }
    test("Reddit: r/popular e r/all vanno alla home, r/allergies no") {
        try expectEqual(decide("https://www.reddit.com/r/popular/", .reddit), .redirect(url("https://www.reddit.com/")))
        try expectEqual(decide("https://www.reddit.com/r/all", .reddit), .redirect(url("https://www.reddit.com/")))
        try expectEqual(decide("https://www.reddit.com/r/allergies/", .reddit), .allow)
    }
    test("Facebook: Watch e feed Reels no, reel singolo sì") {
        try expectEqual(decide("https://m.facebook.com/watch/", .facebook), .redirect(url("https://m.facebook.com/")))
        try expectEqual(decide("https://www.facebook.com/reels/", .facebook), .redirect(url("https://m.facebook.com/")))
        try expectEqual(decide("https://www.facebook.com/reel/123", .facebook), .allow)
    }
    test("Snapchat: Spotlight torna alla chat web") {
        try expectEqual(decide("https://www.snapchat.com/spotlight/abc", .snapchat),
                        .redirect(url("https://web.snapchat.com/")))
    }
    test("Reddit: con Popolari permesso non si reindirizza; maiuscole ignorate") {
        try expectEqual(Rules.decide(url("https://www.reddit.com/r/popular/"), on: .reddit,
                                     options: RuleOptions(redditHidePopular: false)), .allow)
        try expectEqual(decide("https://www.reddit.com/r/Popular/", .reddit), .redirect(url("https://www.reddit.com/")))
    }
    test("Etichette dei blocchi per l'avviso") {
        try expectEqual(Rules.label(forRedirectOf: url("https://m.youtube.com/shorts/x"), on: .youtube), "Short")
        try expectEqual(Rules.label(forRedirectOf: url("https://www.instagram.com/reels/"), on: .instagram), "Reel")
        try expectEqual(Rules.label(forRedirectOf: url("https://www.instagram.com/explore/"), on: .instagram), "Esplora")
        try expectEqual(Rules.label(forRedirectOf: url("https://m.facebook.com/watch/"), on: .facebook), "Video")
    }
    test("Platform.from(url:) riconosce i link dei social") {
        try expectEqual(Platform.from(url: url("https://www.instagram.com/reel/abc/")), .instagram)
        try expectEqual(Platform.from(url: url("https://youtu.be/xyz")), .youtube)
        try expectEqual(Platform.from(url: url("https://twitter.com/user/status/1")), .x)
        try expectEqual(Platform.from(url: url("https://old.reddit.com/r/swift/")), .reddit)
        try expectEqual(Platform.from(url: url("https://fb.watch/abc")), .facebook)
        try expectEqual(Platform.from(url: url("https://accounts.google.com/")), nil)
    }
    test("t.co resta dentro X (poi il redirect decide)") {
        try expect(Platform.x.isInternal(host: "t.co"))
    }
}

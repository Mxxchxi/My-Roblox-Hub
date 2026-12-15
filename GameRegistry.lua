-- Register supported Roblox places here. Keys are numeric PlaceIds.
-- Multiple places may point to the same script when their UI is compatible.
return {
    [127888232241302] = {
        name = "Anime Pixel Legends",
        script = "Games/AnimePixelLegends.lua",
        uiName = "AnimePixelLegendsHub",
        supportsAutoStart = true,
    },
    [115068315659966] = {
        name = "Roll A Stickman",
        script = "Games/RollStickman_Combined_V1_2.lua",
        minRevision = 10,
        revisionPattern = "Combined Auto V1%.2 R(%d+)",
        uiName = "RollStickman_Combined_V1_2",
    },
    [107778070777162] = {
        name = "Steal An Egg (Diagnostics)",
        script = "Games/StealAnEgg_Diagnostics.lua",
        uiName = "EggDiagnostics",
    },
    [79389059854988] = {
        name = "My Anime Mine (V0.26)",
        script = "Games/MyAnimeMine.lua",
        minRevision = 26,
        revisionPattern = "^%-%- My Roblox Hub | My Anime Mine v0%.(%d+)",
        uiName = "MyAnimeMineHub",
    },
}

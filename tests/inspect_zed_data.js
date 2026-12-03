const fs = require("fs");
const text = fs.readFileSync("c:/Users/user/Downloads/day-x-apocalypse-source/sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js", "utf8");
const data = JSON.parse(text);
const objectTypes = data.project[3];

// Let's find zombie animations in data.js
for (const t of objectTypes) {
    const json = JSON.stringify(t);
    if (json.includes("zed_") || json.includes("bot_enemy") || json.includes("bandit")) {
        console.log("Found Object:", t[0]);
        const anims = t[7];
        if (anims) {
            for (const a of anims) {
                console.log("  Anim:", a[0], "frames:", a[7].length);
                for (let f = 0; f < Math.min(a[7].length, 5); f++) {
                    const frame = a[7][f];
                    console.log("    F", f, ":", frame[0], "size:", frame[4], "x", frame[5], "orig:", frame[6], frame[7]);
                }
            }
        }
    }
}
